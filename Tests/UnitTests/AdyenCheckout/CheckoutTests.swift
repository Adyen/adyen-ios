//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenDropIn
@testable import AdyenSession
@testable import AdyenUI
import UIKit
import XCTest

@MainActor
final class CheckoutTests: XCTestCase {
    var mockProvider: CheckoutProviderMock!
    var configuration: CheckoutConfiguration!
    var paymentMethods: PaymentMethodsModel!
    
    private let paymentMethodsDictionary = [
        "storedPaymentMethods": [
            storedCreditCardDictionary,
            storedCreditCardDictionary,
            storedBcmcDictionary
        ],
        "paymentMethods": [
            creditCardDictionary,
            blik
        ]
    ]

    override func setUp() {
        super.setUp()
        mockProvider = CheckoutProviderMock()
        configuration = CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
        paymentMethods = try! AdyenCoder.decode(paymentMethodsDictionary) as PaymentMethodsModel
    }

    func test_actionHandlingComponent_withCheckoutLocalizationProvider_shouldResolveLocalizationParametersForActionAndAuthenticationConfigurations() throws {
        // Given
        let provider = CheckoutLocalizationProviderMock(values: [
            .awaitTitle: "Await title custom",
            .awaitDescription: "Await description custom",
            .awaitStatus: "Await status custom",
            .cardNumber: "Card number"
        ])
        configuration = configuration.localizationProvider(provider)
        let sut = makeActionOnlyCheckoutCore()

        // When
        let actionComponent = try XCTUnwrap(sut.actionHandlingComponent as? CheckoutActionComponent)

        // Then
        let actionLocalizationParameters = try XCTUnwrap(actionComponent.configuration.localizationParameters)
        let authenticationLocalizationParameters = try XCTUnwrap(actionComponent.configuration.authentication.localizationParameters)
        XCTAssertEqual(localizedString(.awaitTitle, actionLocalizationParameters), "Await title custom")
        XCTAssertEqual(localizedString(.awaitDescription, actionLocalizationParameters), "Await description custom")
        XCTAssertEqual(localizedString(.awaitStatus, actionLocalizationParameters), "Await status custom")
        XCTAssertEqual(localizedString(.cardNumberItemTitle, authenticationLocalizationParameters), "Card number")
    }

    func testSetupWithSession_Success() async throws {
        let expectedSession = AdyenSessionMock(state: .init(
            data: "test_session_data",
            identifier: "test_session_id",
            countryCode: "US",
            shopperLocale: "en_US",
            amount: Amount(value: 1000, currencyCode: "USD"),
            paymentMethods: paymentMethods,
            responseConfiguration: .init(installmentOptions: nil, enableStoreDetails: true)
        ))
        
        let expectedCheckout = makeSessionCheckoutCore(session: expectedSession)
        mockProvider.setupWithSessionResult = .success(expectedCheckout)

        let checkout = try await Checkout.setup(
            with: .init(
                id: "sessionId",
                sessionData: "sessionData"
            ),
            configuration: configuration,
            callbacks: CheckoutCallbacks.test(),
            provider: mockProvider
        )
        
        let expectedUniqueStored = uniqueFirstStoredModels(from: paymentMethods.stored)
        XCTAssertEqual(checkout.paymentMethods.regular.map(\.name), paymentMethods.regular.map(\.name))
        XCTAssertEqual(checkout.paymentMethods.stored.map(\.id), expectedUniqueStored.map(\.identifier))
        XCTAssertEqual(checkout.paymentMethods.regular.map(\.type), paymentMethods.regular.map(\.type))
        XCTAssertEqual(checkout.paymentMethods.stored.map(\.name), expectedUniqueStored.map(\.name))
        XCTAssertNotNil(checkout.core.session)
        XCTAssertTrue(checkout.core.session === expectedSession)
        XCTAssertEqual(checkout.core.session?.state.identifier, "test_session_id")
        XCTAssertEqual(checkout.core.session?.state.data, "test_session_data")
        XCTAssertTrue(mockProvider.setupSessionCalled)
    }

    func testSetupWithSession_Failure() async {
        mockProvider.setupWithSessionResult = .failure(TestError())
        
        do {
            _ = try await Checkout.setup(
                with: .init(
                    id: "sessionId",
                    sessionData: "sessionData"
                ),
                configuration: configuration,
                callbacks: CheckoutCallbacks.test(),
                provider: mockProvider
            )
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is TestError)
        }
    }

    func testSetupWithPaymentMethods_Success() async throws {
        let expectedCheckout = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        
        mockProvider.setupWithPaymentMethodsResult = .success(expectedCheckout)
        
        let checkout = try await Checkout.setup(
            with: paymentMethods,
            configuration: configuration,
            callbacks: AdvancedCheckoutCallbacks.test(),
            provider: mockProvider
        )

        XCTAssertNil(checkout.core.session)
        let expectedUniqueStored = uniqueFirstStoredModels(from: paymentMethods.stored)
        XCTAssertEqual(checkout.paymentMethods.regular.map(\.name), paymentMethods.regular.map(\.name))
        XCTAssertEqual(checkout.paymentMethods.stored.map(\.id), expectedUniqueStored.map(\.identifier))
        XCTAssertEqual(checkout.paymentMethods.regular.map(\.type), paymentMethods.regular.map(\.type))
        XCTAssertEqual(checkout.paymentMethods.stored.map(\.name), expectedUniqueStored.map(\.name))
        XCTAssertTrue(mockProvider.setupPaymentMethodsCalled)
    }

    func test_paymentMethods_withDuplicateStoredIdsFixture_publishesUniqueIdsAndPreservesInternalModel() async throws {
        // The shared fixture contains two stored cards with the same backend id followed by a stored BCMC card.
        XCTAssertEqual(paymentMethods.stored.count, 3)

        let expectedCheckout = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        mockProvider.setupWithPaymentMethodsResult = .success(expectedCheckout)

        let checkout = try await Checkout.setup(
            with: paymentMethods,
            configuration: configuration,
            callbacks: AdvancedCheckoutCallbacks.test(),
            provider: mockProvider
        )

        let storedIds = checkout.paymentMethods.stored.map(\.id)
        let allIds = checkout.paymentMethods.regular.map(\.id) + storedIds
        XCTAssertEqual(Set(allIds).count, allIds.count)
        XCTAssertEqual(storedIds.count, 2)
        XCTAssertEqual(storedIds, uniqueFirstStoredModels(from: paymentMethods.stored).map(\.identifier))
        XCTAssertEqual(checkout.core.paymentMethods?.stored.count, 3)
    }

    func testSetupWithPaymentMethods_whenCoreHasNoPaymentMethods_returnsEmptyLists() async throws {
        let expectedCheckout = makeAdvancedCheckoutCore()
        mockProvider.setupWithPaymentMethodsResult = .success(expectedCheckout)

        let checkout = try await Checkout.setup(
            with: paymentMethods,
            configuration: configuration,
            callbacks: AdvancedCheckoutCallbacks.test(),
            provider: mockProvider
        )

        XCTAssertTrue(checkout.paymentMethods.regular.isEmpty)
        XCTAssertTrue(checkout.paymentMethods.stored.isEmpty)
    }

    func testSetupWithPaymentMethods_Failure() async {
        mockProvider.setupWithPaymentMethodsResult = .failure(TestError())
        
        do {
            _ = try await Checkout.setup(
                with: paymentMethods,
                configuration: configuration,
                callbacks: AdvancedCheckoutCallbacks.test(),
                provider: mockProvider
            )
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is TestError)
        }
    }
    
    func testSetupSessionProtocolCall() async {
        let sessionMock = AdyenSessionMock(state: .init(
            data: "test_data",
            identifier: "test_id",
            countryCode: "NL",
            shopperLocale: "en_NL",
            amount: Amount(value: 100, currencyCode: "EUR"),
            paymentMethods: paymentMethods,
            responseConfiguration: .init(installmentOptions: nil, enableStoreDetails: true)
        ))
        
        mockProvider.mockedSessionResult = .success(sessionMock)
        
        let response = SessionResponse(id: "test_id", sessionData: "test_data")
        let apiClient = APIClientMock()
        
        do {
            let result = try await mockProvider.setupSession(
                with: response,
                adyenContext: Dummy.context,
                apiClient: apiClient
            )
            XCTAssertTrue(result === sessionMock)
        } catch {
            XCTFail("Should not throw an error")
        }
    }
    
    func test_setupSession_shouldForwardRequiredAndOptionalCallbacksToProvider() async throws {
        var completed = false
        var failed = false
        let callbacks = CheckoutCallbacks(
            onComplete: { _ in completed = true },
            onFailure: { _ in failed = true }
        )
        .onBeforeSubmit { _ in .abort }
        .onAction { _, _ in }
        mockProvider.setupWithSessionResult = .success(makeSessionCheckoutCore(session: makeSessionMock()))

        let checkout: Checkout = try await Checkout.setup(
            with: SessionResponse(id: "session-id", sessionData: "session-data"),
            configuration: configuration,
            callbacks: callbacks,
            provider: mockProvider
        )

        let received = try XCTUnwrap(mockProvider.sessionCallbacks)
        received.handleCompletion(resultCode: .authorised, sessionId: "id", sessionResult: "result")
        received.onFailure(CheckoutError(code: .cancelled, message: "Cancelled"))
        let result = await received.onBeforeSubmit?(BeforeSubmitData())
        guard case .abort = result else { return XCTFail("Expected the supplied before-submit callback") }
        XCTAssertTrue(completed)
        XCTAssertTrue(failed)
        XCTAssertNotNil(received.onAction)
        XCTAssertNotNil(checkout.core.session)
    }

    func test_setupAdvanced_shouldForwardRequiredSubmissionCallbacksToProvider() async throws {
        var completed = false
        var failed = false
        let callbacks = AdvancedCheckoutCallbacks(
            onSubmit: { _ in .retry() },
            onAdditionalDetails: { _ in .completion(resultCode: "Authorised") },
            onComplete: { _ in completed = true },
            onFailure: { _ in failed = true }
        )
        mockProvider.setupWithPaymentMethodsResult = .success(makeAdvancedCheckoutCore(paymentMethods: paymentMethods))

        let checkout: Checkout = try await Checkout.setup(
            with: paymentMethods,
            configuration: configuration,
            callbacks: callbacks,
            provider: mockProvider
        )

        let received = try XCTUnwrap(mockProvider.advancedCallbacks)
        let paymentMethod = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let data = PaymentComponentData(paymentMethodDetails: BLIKDetails(paymentMethod: paymentMethod, blikCode: "code"), order: nil)
        guard case .retry = await received.onSubmit(data) else { return XCTFail("Expected retry") }
        let details = ActionComponentData(details: AwaitActionDetails(payload: "payload"), paymentData: "data")
        guard case let .completion(resultCode) = await received.onAdditionalDetails(details) else {
            return XCTFail("Expected completion")
        }
        XCTAssertEqual(resultCode, "Authorised")
        received.handleCompletion(resultCode: .authorised, sessionId: nil, sessionResult: nil)
        received.onFailure(CheckoutError(code: .cancelled, message: "Cancelled"))
        XCTAssertTrue(completed)
        XCTAssertTrue(failed)
        XCTAssertFalse(checkout.paymentMethods.regular.isEmpty)
    }

    func test_setupActionOnly_shouldForwardRequiredAndOptionalCallbacksToProvider() async throws {
        var completed = false
        var failed = false
        let callbacks = ActionOnlyCheckoutCallbacks(
            onAdditionalDetails: { _ in .completion(resultCode: "Authorised") },
            onFailure: { _ in failed = true }
        )
        .onComplete { _ in completed = true }
        .onAction { _, _ in }
        mockProvider.setupActionOnlyResult = .success(makeActionOnlyCheckoutCore())

        let checkout: ActionOnlyCheckout = try await Checkout.setup(
            configuration: configuration,
            callbacks: callbacks,
            provider: mockProvider
        )

        let received = try XCTUnwrap(mockProvider.actionOnlyCallbacks)
        let details = ActionComponentData(details: AwaitActionDetails(payload: "payload"), paymentData: "data")
        guard case let .completion(resultCode) = await received.onAdditionalDetails(details) else {
            return XCTFail("Expected completion")
        }
        XCTAssertEqual(resultCode, "Authorised")
        received.handleCompletion(resultCode: .authorised, sessionId: nil, sessionResult: nil)
        received.onFailure(CheckoutError(code: .cancelled, message: "Cancelled"))
        XCTAssertTrue(completed)
        XCTAssertTrue(failed)
        XCTAssertNotNil(received.onAction)
        XCTAssertNil(checkout.core.session)
    }

    // MARK: - payment component delegate
    
    func test_didSubmit_withSessionAndMissingOnSubmit_shouldPerformSubmit() async throws {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        session.performSubmitResult = .success(.completion(resultCode: CheckoutResultCode.authorised.rawValue))
        session.state.sessionResult = "test-session-result"
        let onComplete: CheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .authorised)
            XCTAssertEqual(result.sessionId, "test_session_id")
            XCTAssertEqual(result.sessionResult, "test-session-result")
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete))
        
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onCompleteExpectation], timeout: 1)
        
        XCTAssertTrue(session.performSubmitCalled)
        XCTAssertFalse(session.didSubmitCalled)
    }
    
    func test_didSubmit_withSessionPerformSubmitError_shouldCallOnFailure() async throws {
        let onFailureExpectation = expectation(description: "onFailure called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        session.performSubmitResult = .failure(TestError())
        let onFailure: CheckoutFailureHandler = { _ in
            onFailureExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onFailure: onFailure))
        
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onFailureExpectation], timeout: 1)
        
        XCTAssertTrue(session.performSubmitCalled)
        XCTAssertFalse(session.didSubmitCalled)
    }
    
    // MARK: - onBeforeSubmit
    
    func test_didSubmit_withNoOnBeforeSubmit_shouldPerformSubmitDirectly() async throws {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        session.performSubmitResult = .success(.completion(resultCode: CheckoutResultCode.authorised.rawValue))
        session.state.sessionResult = "test-session-result"
        let onComplete: CheckoutCompletionHandler = { _ in
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete))
        
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onCompleteExpectation], timeout: 1)
        
        XCTAssertTrue(session.performSubmitCalled)
        XCTAssertFalse(session.refreshSessionStateCalled)
    }
    
    func test_didSubmit_withOnBeforeSubmitProceed_shouldApplyModifiedData() async throws {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        session.performSubmitResult = .success(.completion(resultCode: CheckoutResultCode.authorised.rawValue))
        session.state.sessionResult = "test-session-result"
        
        let modifiedName = ShopperName(firstName: "Modified", lastName: "Name")
        let onBeforeSubmit: CheckoutBeforeSubmitHandler = { data in
            var modified = data
            modified.shopperName = modifiedName
            modified.shopperEmail = "modified@test.com"
            return .proceed(data: modified, sessionData: nil)
        }
        let onComplete: CheckoutCompletionHandler = { _ in
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete).onBeforeSubmit(onBeforeSubmit))
        
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onCompleteExpectation], timeout: 1)
        
        XCTAssertTrue(session.performSubmitCalled)
        XCTAssertFalse(session.refreshSessionStateCalled)
    }
    
    func test_didSubmit_withOnBeforeSubmitProceedAndSessionData_shouldRefreshSession() async throws {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        session.performSubmitResult = .success(.completion(resultCode: CheckoutResultCode.authorised.rawValue))
        session.state.sessionResult = "test-session-result"
        
        let onBeforeSubmit: CheckoutBeforeSubmitHandler = { data in
            .proceed(data: data, sessionData: "patched_session_data")
        }
        let onComplete: CheckoutCompletionHandler = { _ in
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete).onBeforeSubmit(onBeforeSubmit))
        
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onCompleteExpectation], timeout: 1)
        
        XCTAssertTrue(session.refreshSessionStateCalled)
        XCTAssertEqual(session.refreshSessionStateData, "patched_session_data")
        XCTAssertTrue(session.performSubmitCalled)
    }
    
    func test_didSubmit_withOnBeforeSubmitAbort_shouldStopLoadingAndNotCallOnFailure() async throws {
        let onFailureExpectation = expectation(description: "onFailure should NOT be called")
        onFailureExpectation.isInverted = true
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        let session = makeSessionMock()
        
        let onBeforeSubmit: CheckoutBeforeSubmitHandler = { _ in
            .abort
        }
        let onFailure: CheckoutFailureHandler = { _ in
            onFailureExpectation.fulfill()
        }
        let component = PresentablePaymentComponentMock(paymentMethod: blik, viewController: UIViewController())
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onFailure: onFailure).onBeforeSubmit(onBeforeSubmit))
        
        sut.didSubmit(paymentData, from: component)
        await fulfillment(of: [onFailureExpectation], timeout: 0.5)
        
        XCTAssertTrue(component.stopLoadingCalled)
        XCTAssertFalse(session.performSubmitCalled)
    }
    
    func test_paymentComponentData_replacingBeforeSubmitData_shouldOverrideShopperFields() throws {
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let original = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        
        XCTAssertNil(original.shopperName)
        XCTAssertNil(original.emailAddress)
        XCTAssertNil(original.billingAddress)
        XCTAssertNil(original.deliveryAddress)
        
        let overrides = BeforeSubmitData(
            billingAddress: PostalAddress(city: "Amsterdam", country: "NL"),
            deliveryAddress: PostalAddress(city: "Berlin", country: "DE"),
            shopperName: ShopperName(firstName: "John", lastName: "Doe"),
            shopperEmail: "john@example.com"
        )
        
        let updated = original.replacing(beforeSubmitData: overrides)
        
        XCTAssertEqual(updated.shopperName, ShopperName(firstName: "John", lastName: "Doe"))
        XCTAssertEqual(updated.emailAddress, "john@example.com")
        XCTAssertEqual(updated.billingAddress?.city, "Amsterdam")
        XCTAssertEqual(updated.deliveryAddress?.city, "Berlin")
    }
    
    func test_didSubmit_callsOnSubmit_whenSet() async throws {
        let expectation = expectation(description: "onSubmit called")
        var didCallSubmit = false
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let blikDetails = BLIKDetails(
            paymentMethod: blik,
            blikCode: "code"
        )
        let paymentData = PaymentComponentData(
            paymentMethodDetails: blikDetails,
            order: nil
        )
        
        let onSubmit: CheckoutSubmitHandler = { data in
            didCallSubmit = true
            XCTAssertEqual(data.paymentMethod.sdkData, paymentData.paymentMethod.sdkData)
            let details = data.paymentMethod as! BLIKDetails
            XCTAssertEqual(details.type, blikDetails.type)
            XCTAssertEqual(details.blikCode, blikDetails.blikCode)
            expectation.fulfill()
            
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }
        
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onSubmit: onSubmit))
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [expectation], timeout: 1)
        
        XCTAssertTrue(didCallSubmit)
    }
    
    // MARK: - isPaymentMethodAvailable(for:) Tests

    func test_isPaymentMethodAvailable_withPaymentMethodWithoutRequirements_shouldReturnTrue() throws {
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let blik = try XCTUnwrap(sut.publicPaymentMethods.regular.first { $0.type == .blik })

        XCTAssertTrue(sut.isPaymentMethodAvailable(for: blik))
    }

    func test_isPaymentMethodAvailable_withMethodNotInPaymentMethods_shouldReturnFalse() {
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        XCTAssertFalse(sut.isPaymentMethodAvailable(for: PaymentMethodStub(id: "missing-ideal", type: .ideal, name: "iDEAL")))
    }

    func test_isPaymentMethodAvailable_withoutPaymentMethods_shouldReturnFalse() {
        let sut = makeAdvancedCheckoutCore()

        XCTAssertFalse(sut.isPaymentMethodAvailable(for: PaymentMethodStub(id: "missing-scheme", type: .scheme, name: "Card")))
    }

    func test_isPaymentMethodAvailable_withStoredPaymentMethod_shouldReturnTrue() throws {
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let storedMethod = try XCTUnwrap(sut.publicPaymentMethods.stored.first)

        XCTAssertTrue(sut.isPaymentMethodAvailable(for: storedMethod))
        XCTAssertFalse(sut.isPaymentMethodAvailable(for: PaymentMethodStub(id: "unknown-bcmc", type: .bcmc, name: "Bancontact")))
    }

    func test_isPaymentMethodAvailable_withApplePayWithoutConfiguration_shouldReturnFalseAndCreationShouldFail() throws {
        let sut = try makeAdvancedCheckoutCore(paymentMethods: makePaymentMethodsIncludingApplePay())
        let applePay = try XCTUnwrap(sut.publicPaymentMethods.regular.first { $0.type == .applePay })

        XCTAssertFalse(sut.isPaymentMethodAvailable(for: applePay))
        XCTAssertThrowsError(try sut.createPaymentComponent(for: applePay))
    }

    func test_isPaymentMethodAvailable_shouldMatchPaymentComponentCreation() throws {
        configuration.configurations[.payment(.applePay)] = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        let paymentMethods = try makePaymentMethodsIncludingApplePay()
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        for paymentMethod in sut.publicPaymentMethods.regular {
            let canCreateComponent = (try? sut.createPaymentComponent(for: paymentMethod)) != nil
            XCTAssertEqual(
                sut.isPaymentMethodAvailable(for: paymentMethod),
                canCreateComponent,
                "Availability and component creation disagree for \(paymentMethod.type.rawValue)"
            )
        }
    }

    func test_isPaymentMethodAvailable_onCheckout_shouldForwardToCore() async throws {
        mockProvider.setupWithPaymentMethodsResult = .success(makeAdvancedCheckoutCore(paymentMethods: paymentMethods))

        let checkout = try await Checkout.setup(
            with: paymentMethods,
            configuration: configuration,
            callbacks: AdvancedCheckoutCallbacks.test(),
            provider: mockProvider
        )
        let blik = try XCTUnwrap(checkout.paymentMethods.regular.first { $0.type == .blik })

        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: blik))
        XCTAssertFalse(checkout.isPaymentMethodAvailable(for: PaymentMethodStub(id: "missing-ideal", type: .ideal, name: "iDEAL")))
    }

    // MARK: - createPaymentComponent(for:) Regular Tests

    func test_createPaymentComponent_forRegularMethod_returnsComponent_whenPaymentMethodExists() throws {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let blik = try XCTUnwrap(sut.publicPaymentMethods.regular.first { $0.type == .blik })

        // When
        let component = try sut.createPaymentComponent(for: blik)

        // Then
        XCTAssertNotNil(component.viewController)
    }

    func test_createPaymentComponent_forRegularMethod_throws_whenPaymentMethodDoesNotExist() {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        // When / Then
        XCTAssertThrowsError(try sut.createPaymentComponent(for: PaymentMethodStub(id: "missing-ideal", type: .ideal, name: "iDEAL")))
    }

    func test_createPaymentComponent_forRegularMethod_throws_whenPaymentMethodsIsNil() {
        // Given
        let sut = makeAdvancedCheckoutCore()

        // When / Then
        XCTAssertThrowsError(try sut.createPaymentComponent(for: PaymentMethodStub(id: "missing-scheme", type: .scheme, name: "Card")))
    }

    func test_createPaymentComponent_forScheme_returnsCardComponent() throws {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let scheme = try XCTUnwrap(sut.publicPaymentMethods.regular.first { $0.type == .scheme })

        // When
        let component = try sut.createPaymentComponent(for: scheme)

        // Then
        XCTAssertNotNil(component.viewController)
    }

    func test_createPaymentComponent_forIdeal_isAvailableAndReturnsGenericPaymentComponent() throws {
        // Given
        let paymentMethodsWithIdeal = try AdyenCoder.decode([
            "paymentMethods": [
                ["type": "ideal", "name": "iDEAL"]
            ]
        ]) as PaymentMethodsModel
        let checkout = Checkout(core: makeAdvancedCheckoutCore(paymentMethods: paymentMethodsWithIdeal))
        let ideal = try XCTUnwrap(checkout.paymentMethods.regular.first { $0.type == .ideal })

        // When
        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: ideal))
        let component = try checkout.createPaymentComponent(for: ideal)

        // Then
        XCTAssertNotNil(component.viewController)
        XCTAssertTrue(component.paymentComponent is GenericPaymentComponent)
        let model = try XCTUnwrap(component.paymentComponent.paymentMethod as? GenericPaymentMethodModel)
        XCTAssertEqual(model.type, .ideal)
        XCTAssertEqual(model.name, "iDEAL")
    }

    func test_createPaymentComponent_forIssuerList_isAvailableAndReturnsIssuerListComponent() throws {
        // Given
        let paymentMethodsWithIssuerList = try AdyenCoder.decode([
            "paymentMethods": [
                [
                    "type": "eps",
                    "name": "EPS",
                    "issuers": [
                        ["id": "issuer_1", "name": "Issuer 1"]
                    ]
                ]
            ]
        ] as [String: Any]) as PaymentMethodsModel
        let checkout = Checkout(core: makeAdvancedCheckoutCore(paymentMethods: paymentMethodsWithIssuerList))
        let eps = try XCTUnwrap(checkout.paymentMethods.regular.first { $0.type == .eps })

        // When
        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: eps))
        let component = try checkout.createPaymentComponent(for: eps)

        // Then
        XCTAssertNotNil(component.viewController)
        let issuerListComponent = try XCTUnwrap(component.paymentComponent as? IssuerListComponent)
        let model = try XCTUnwrap(issuerListComponent.paymentMethod as? IssuerListPaymentMethodModel)
        XCTAssertEqual(model.type, .eps)
        XCTAssertEqual(model.name, "EPS")
        XCTAssertEqual(model.issuers.map(\.identifier), ["issuer_1"])
    }

    // MARK: - createPaymentComponent(for:) Stored Tests

    func test_createPaymentComponent_forStoredMethod_returnsComponent_whenStoredMethodExists() throws {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let storedMethod = try XCTUnwrap(sut.publicPaymentMethods.stored.first)

        // When
        _ = try sut.createPaymentComponent(for: storedMethod)
    }

    func test_createPaymentComponent_forStoredMethod_throws_whenStoredMethodDoesNotExist() {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        // When / Then
        let missingMethod = PaymentMethodStub(id: "non-existent-identifier", type: .scheme, name: "Card")
        XCTAssertThrowsError(try sut.createPaymentComponent(for: missingMethod))
    }

    func test_createPaymentComponent_forStoredMethod_throws_whenPaymentMethodsIsNil() {
        // Given
        let sut = makeAdvancedCheckoutCore()

        // When / Then
        XCTAssertThrowsError(try sut.createPaymentComponent(for: PaymentMethodStub(id: "any-identifier", type: .scheme, name: "Card")))
    }

    func test_createPaymentComponent_forStoredCard_returnsCorrectStoredMethod() throws {
        // Given
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        guard let storedCard = sut.publicPaymentMethods.stored.first(where: { $0 is StoredCardPaymentMethod }) else {
            XCTFail("Expected stored card payment method in test data")
            return
        }

        // When
        let component = try sut.createPaymentComponent(for: storedCard)
        let storedModel = try XCTUnwrap(component.paymentComponent.paymentMethod as? StoredCardPaymentMethodModel)
        XCTAssertEqual(storedModel.identifier, storedCard.id)
    }
    
    // MARK: - Action-Only Setup Tests
    
    func testSetupActionOnly_Success() async throws {
        // Given
        let expectedCheckout = makeActionOnlyCheckoutCore()
        mockProvider.setupActionOnlyResult = .success(expectedCheckout)
        
        // When
        let checkout = try await Checkout.setup(
            configuration: configuration,
            callbacks: ActionOnlyCheckoutCallbacks.test(),
            provider: mockProvider
        )
        
        // Then
        XCTAssertNil(checkout.core.session)
        XCTAssertTrue(mockProvider.setupActionOnlyCalled)
    }
    
    func testSetupActionOnly_Failure() async {
        // Given
        mockProvider.setupActionOnlyResult = .failure(TestError())
        
        // When/Then
        do {
            _ = try await Checkout.setup(
                configuration: configuration,
                callbacks: ActionOnlyCheckoutCallbacks.test(),
                provider: mockProvider
            )
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is TestError)
        }
    }
    
    func testSetupActionOnly_returnsActionOnlyCheckout() async throws {
        // Given
        let expectedCheckout = makeActionOnlyCheckoutCore()
        mockProvider.setupActionOnlyResult = .success(expectedCheckout)
        
        // When
        let checkout = try await Checkout.setup(
            configuration: configuration,
            callbacks: ActionOnlyCheckoutCallbacks.test(),
            provider: mockProvider
        )
        
        // Then
        _ = checkout
        XCTAssertTrue(mockProvider.setupActionOnlyCalled)
    }
    
    func test_didSubmit_responseWithoutAction_callsOnComplete() async throws {
        let onSubmitExpectation = expectation(description: "onSubmit called")
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )
        
        let onSubmit: CheckoutSubmitHandler = { _ in
            onSubmitExpectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }
        let onComplete: AdvancedCheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .authorised)
            onCompleteExpectation.fulfill()
        }
        
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onSubmit: onSubmit, onComplete: onComplete))
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onSubmitExpectation, onCompleteExpectation], timeout: 1)
    }
    
    // MARK: - action component delegate
    
    func test_didProvide_withSessionAndMissingOnAdditionalDetails_shouldPerformAdditionalDetails() async throws {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentComponent = PaymentComponentMock(paymentMethod: blik)
        let actionData = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "data"
        )
        let session = makeSessionMock()
        session.performAdditionalDetailsResult = .success(.completion(resultCode: CheckoutResultCode.authorised.rawValue))
        session.state.sessionResult = "test-session-result"
        let onComplete: CheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .authorised)
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete))
        sut.pendingPaymentComponent = paymentComponent
        
        sut.didProvide(actionData, from: ActionComponentMock())
        await fulfillment(of: [onCompleteExpectation], timeout: 1)
        
        XCTAssertTrue(session.performAdditionalDetailsCalled)
        XCTAssertFalse(session.didProvideCalled)
    }
    
    func test_didProvide_callsOnAdditionalDetails_whenSet() async {
        let expectation = expectation(description: "onAdditionalDetails called")
        let actionData = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "data"
        )
        
        let onAdditionalDetails: CheckoutAdditionalDetailsHandler = { data in
            XCTAssertEqual(data.paymentData, "data")
            XCTAssertNotNil(data.details as? AwaitActionDetails)
            expectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }
        
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onAdditionalDetails: onAdditionalDetails))
        sut.didProvide(actionData, from: ActionComponentMock())
        await fulfillment(of: [expectation], timeout: 1)
    }
    
    func test_didProvide_actionOnlyCallsOnAdditionalDetails_whenSet() async {
        let expectation = expectation(description: "onAdditionalDetails called")
        let actionData = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "data"
        )

        let onAdditionalDetails: CheckoutAdditionalDetailsHandler = { data in
            XCTAssertEqual(data.paymentData, "data")
            XCTAssertNotNil(data.details as? AwaitActionDetails)
            expectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }

        let sut = makeActionOnlyCheckoutCore(callbacks: .test(onAdditionalDetails: onAdditionalDetails))
        sut.didProvide(actionData, from: ActionComponentMock())
        await fulfillment(of: [expectation], timeout: 1)
    }
    
    func test_didProvide_returnsFinished_callsOnComplete() async {
        let onAdditionalDetailsExpectation = expectation(description: "onAdditionalDetails called")
        let onCompleteExpectation = expectation(description: "onComplete called")
        let actionData = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "data"
        )
        
        let onAdditionalDetails: CheckoutAdditionalDetailsHandler = { _ in
            onAdditionalDetailsExpectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }
        let onComplete: AdvancedCheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .authorised)
            onCompleteExpectation.fulfill()
        }
        
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onAdditionalDetails: onAdditionalDetails, onComplete: onComplete))
        sut.didProvide(actionData, from: ActionComponentMock())
        await fulfillment(of: [onAdditionalDetailsExpectation, onCompleteExpectation], timeout: 1)
    }
    
    func test_didSubmit_withErrorResultCode_callsOnComplete() async throws {
        let onSubmitExpectation = expectation(description: "onSubmit called")
        let onCompleteExpectation = expectation(description: "onComplete called")
        var onFailureCalled = false
        let blik = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethodModel.self))
        let paymentData = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: blik, blikCode: "code"),
            order: nil
        )

        let onSubmit: CheckoutSubmitHandler = { _ in
            onSubmitExpectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.refused.rawValue)
        }
        let onComplete: AdvancedCheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .refused)
            onCompleteExpectation.fulfill()
        }
        let onFailure: CheckoutFailureHandler = { _ in onFailureCalled = true }

        let sut = makeAdvancedCheckoutCore(callbacks: .test(onSubmit: onSubmit, onComplete: onComplete, onFailure: onFailure))
        sut.didSubmit(paymentData, from: PaymentComponentMock(paymentMethod: blik))
        await fulfillment(of: [onSubmitExpectation, onCompleteExpectation], timeout: 1)
        XCTAssertFalse(onFailureCalled)
    }

    func test_didProvide_withErrorResultCode_callsOnComplete() async {
        let onAdditionalDetailsExpectation = expectation(description: "onAdditionalDetails called")
        let onCompleteExpectation = expectation(description: "onComplete called")
        var onFailureCalled = false
        let actionData = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "data"
        )

        let onAdditionalDetails: CheckoutAdditionalDetailsHandler = { _ in
            onAdditionalDetailsExpectation.fulfill()
            return .completion(resultCode: CheckoutResultCode.refused.rawValue)
        }
        let onComplete: AdvancedCheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .refused)
            onCompleteExpectation.fulfill()
        }
        let onFailure: CheckoutFailureHandler = { _ in onFailureCalled = true }

        let sut = makeAdvancedCheckoutCore(callbacks: .test(onAdditionalDetails: onAdditionalDetails, onComplete: onComplete, onFailure: onFailure))
        sut.didProvide(actionData, from: ActionComponentMock())
        await fulfillment(of: [onAdditionalDetailsExpectation, onCompleteExpectation], timeout: 1)
        XCTAssertFalse(onFailureCalled)
    }

    // MARK: - handleReturn

    func test_handleReturn_withRegisteredHandler_returnsTrue() throws {
        // Given
        let url = try XCTUnwrap(URL(string: "adyen://redirect?payload=test"))
        let handlerExpectation = expectation(description: "URL handler called")
        RedirectListener.registerForURL { receivedURL in
            XCTAssertEqual(receivedURL, url)
            handlerExpectation.fulfill()
        }

        // When
        let result = Checkout.handleReturn(url: url)

        // Then
        XCTAssertTrue(result)
        waitForExpectations(timeout: 1)
    }

    func test_handleReturn_withNoRegisteredHandler_returnsFalse() throws {
        // Given
        let url = try XCTUnwrap(URL(string: "adyen://redirect?payload=test"))

        // When
        let result = Checkout.handleReturn(url: url)

        // Then
        XCTAssertFalse(result)
    }

    private func uniqueFirstStoredModels(from models: [any StoredPaymentMethodModel]) -> [any StoredPaymentMethodModel] {
        var seenIds = Set<String>()
        return models.filter { seenIds.insert($0.identifier).inserted }
    }

    private func makePaymentMethodsIncludingApplePay() throws -> PaymentMethodsModel {
        var dictionary = paymentMethodsDictionary
        dictionary["paymentMethods"]?.append(applePayDictionary)
        return try AdyenCoder.decode(dictionary) as PaymentMethodsModel
    }

    private func makeSessionCheckoutCore(
        session: SessionProtocol,
        callbacks: CheckoutCallbacks = CheckoutCallbacks.test()
    ) -> CheckoutCore {
        CheckoutCore(
            configuration: configuration,
            session: session,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: BeforeSubmitCallbackHandler(
                handler: SessionCallbackHandler(session: session),
                session: session,
                callbacks: callbacks
            )
        )
    }

    private func makeAdvancedCheckoutCore(
        callbacks: AdvancedCheckoutCallbacks = AdvancedCheckoutCallbacks.test(),
        paymentMethods: PaymentMethodsModel? = nil
    ) -> CheckoutCore {
        CheckoutCore(
            configuration: configuration,
            paymentMethods: paymentMethods,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: AdvancedCallbackHandler(callbacks: callbacks)
        )
    }

    private func makeActionOnlyCheckoutCore(
        callbacks: ActionOnlyCheckoutCallbacks = ActionOnlyCheckoutCallbacks.test()
    ) -> CheckoutCore {
        CheckoutCore(
            configuration: configuration,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: ActionOnlyCallbackHandler(callbacks: callbacks)
        )
    }

    private func makeSessionMock() -> AdyenSessionMock {
        AdyenSessionMock(state: .init(
            data: "test_session_data",
            identifier: "test_session_id",
            countryCode: "US",
            shopperLocale: "en_US",
            amount: Amount(value: 1000, currencyCode: "USD"),
            paymentMethods: paymentMethods,
            responseConfiguration: .init(installmentOptions: nil, enableStoreDetails: true)
        ))
    }
}

struct TestError: Error {}

@MainActor
private final class ActionComponentMock: ActionComponent {
    var context: AdyenContext = Dummy.context
    var delegate: ActionComponentDelegate?
}

private final class CheckoutLocalizationProviderMock: CheckoutLocalizationProvider {

    private let values: [CheckoutLocalizationKey: String]

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        values[key]
    }
}

private struct PaymentMethodStub: PaymentMethod {
    let id: String
    let type: PaymentMethodType
    let name: String
}
