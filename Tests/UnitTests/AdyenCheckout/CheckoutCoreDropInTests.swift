//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenDropIn
@testable import AdyenSession
@_spi(AdyenInternal) @testable import AdyenUI
import UIKit
import XCTest

@MainActor
final class CheckoutCoreDropInTests: XCTestCase {

    private var configuration: CheckoutConfiguration!
    private var paymentMethods: PaymentMethods!

    override func setUp() {
        super.setUp()
        configuration = CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
        paymentMethods = try! AdyenCoder.decode([
            "storedPaymentMethods": [storedCreditCardDictionary],
            "paymentMethods": [creditCardDictionary, blik]
        ]) as PaymentMethods
    }

    func test_createDropIn_withoutPaymentMethods_shouldThrowPaymentMethodFailure() {
        let sut = makeAdvancedCheckoutCore(paymentMethods: nil)

        XCTAssertThrowsError(try sut.createDropIn()) { error in
            XCTAssertEqual((error as? CheckoutError)?.code, .paymentMethodFailure)
        }
    }

    func test_createDropIn_withAdvancedCheckout_shouldAssembleDropInAndSetDelegate() throws {
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        let dropIn = try sut.createDropIn().dropInComponent

        XCTAssertTrue(dropIn.delegate === sut)
        XCTAssertNil(dropIn.storedPaymentMethodManagementCapability)
        XCTAssertTrue(dropIn.viewController is UINavigationController)
    }

    func test_createDropIn_withSessionCheckout_shouldAssembleDropInViewController() throws {
        let sut = makeSessionCheckoutCore(session: makeSessionMock())

        let dropIn = try sut.createDropIn().dropInComponent

        XCTAssertTrue(dropIn.delegate === sut)
        XCTAssertTrue(dropIn.viewController is UINavigationController)
    }

    func test_createDropIn_shouldResolveCheckoutThemeAndLocalizationProvider() throws {
        let provider = DropInLocalizationProviderMock()
        let theme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))
        configuration = configuration
            .localizationProvider(provider)
            .theme(theme)
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        let dropIn = try sut.createDropIn().dropInComponent

        XCTAssertEqual(dropIn.configuration.theme.colors.primary, .yellow)
        XCTAssertTrue(dropIn.configuration.localizationProvider as AnyObject === provider)
    }

    func test_actionComponentConfiguration_shouldResolveCheckoutTheme() {
        configuration = configuration.theme(CheckoutTheme(colors: CheckoutColors(primary: .yellow)))
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)

        XCTAssertEqual(sut.actionComponentConfiguration.theme.colors.primary, .yellow)
    }

    func test_createDropIn_withSessionRemovalDisabled_shouldKeepManagementUnavailable() throws {
        let session = makeSessionMock()
        session.showRemovePaymentMethodButton = false
        let sut = makeSessionCheckoutCore(session: session)

        let dropIn = try sut.createDropIn().dropInComponent

        XCTAssertNil(dropIn.storedPaymentMethodManagementCapability)
    }

    func test_createDropIn_withSessionRemovalEnabled_shouldProvideManagementCapability() throws {
        let session = makeSessionMock()
        session.showRemovePaymentMethodButton = true
        let sut = makeSessionCheckoutCore(session: session)

        let dropIn = try sut.createDropIn().dropInComponent

        XCTAssertNotNil(dropIn.storedPaymentMethodManagementCapability)
    }

    func test_sessionManagementCapability_whenRemovingStoredMethod_shouldCallSession() async throws {
        let session = makeSessionMock()
        session.showRemovePaymentMethodButton = true
        let sut = makeSessionCheckoutCore(session: session)
        let dropIn = try sut.createDropIn().dropInComponent
        let capability = try XCTUnwrap(dropIn.storedPaymentMethodManagementCapability)
        let storedPaymentMethod = try XCTUnwrap(paymentMethods.stored.first)

        try await capability.remove(storedPaymentMethod)

        XCTAssertTrue(session.disableStoredPaymentMethodCalled)
        XCTAssertEqual(session.disabledStoredPaymentMethod?.identifier, storedPaymentMethod.identifier)
    }

    func test_sessionManagementCapability_whenSessionFails_shouldPropagateError() async throws {
        let session = makeSessionMock()
        session.showRemovePaymentMethodButton = true
        session.disableStoredPaymentMethodResult = .failure(DropInTestError())
        let sut = makeSessionCheckoutCore(session: session)
        let dropIn = try sut.createDropIn().dropInComponent
        let capability = try XCTUnwrap(dropIn.storedPaymentMethodManagementCapability)
        let storedPaymentMethod = try XCTUnwrap(paymentMethods.stored.first)

        do {
            try await capability.remove(storedPaymentMethod)
            XCTFail("Expected Session removal to fail.")
        } catch is DropInTestError {
            XCTAssertTrue(session.disableStoredPaymentMethodCalled)
        }
    }

    func test_sessionManagementCapability_whenSessionIsDeallocated_shouldThrowUnavailableError() async throws {
        var session: AdyenSessionMock? = makeSessionMock()
        session?.showRemovePaymentMethodButton = true
        var sut: CheckoutCore? = try makeSessionCheckoutCore(session: XCTUnwrap(session))
        let dropIn = try XCTUnwrap(sut).createDropIn().dropInComponent
        let capability = try XCTUnwrap(dropIn.storedPaymentMethodManagementCapability)
        let storedPaymentMethod = try XCTUnwrap(paymentMethods.stored.first)
        sut = nil
        session = nil

        do {
            try await capability.remove(storedPaymentMethod)
            XCTFail("Expected Session removal to be unavailable.")
        } catch let error as StoredPaymentMethodRemovalError {
            XCTAssertEqual(error, .unavailable)
        }
    }

    func test_dropInSubmit_whenAdvancedHandlerReturnsAction_shouldRouteActionBackToDropIn() async throws {
        let awaitAction = AwaitAction(paymentData: "payment-data", paymentMethodType: .blik)
        let action = Action.await(awaitAction)
        let onSubmit: CheckoutSubmitHandler = { _ in .action(action) }
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onSubmit: onSubmit), paymentMethods: paymentMethods)
        let dropIn = ActionHandlingDropInMock()
        let handledAction = expectation(description: "Drop-in handled action")
        dropIn.onHandle = { receivedAction in
            guard case let .await(receivedAwaitAction) = receivedAction else {
                return XCTFail("Expected an await action.")
            }
            XCTAssertEqual(receivedAwaitAction.paymentData, awaitAction.paymentData)
            handledAction.fulfill()
        }
        let paymentMethod = try XCTUnwrap(paymentMethods.paymentMethod(ofType: BLIKPaymentMethod.self))
        let component = PaymentComponentMock(paymentMethod: paymentMethod)
        let data = PaymentComponentData(
            paymentMethodDetails: BLIKDetails(paymentMethod: paymentMethod, blikCode: "code"),
            order: nil
        )

        sut.didSubmit(data, from: component, in: dropIn)

        await fulfillment(of: [handledAction], timeout: 1)
        XCTAssertTrue(sut.pendingPaymentComponent === component)
    }

    func test_dropInAdditionalDetails_shouldReachAdvancedHandlerAndCompleteOnce() async {
        let detailsHandled = expectation(description: "Additional details handled")
        let completed = expectation(description: "Checkout completed")
        var completionCount = 0
        let onAdditionalDetails: CheckoutAdditionalDetailsHandler = { data in
            XCTAssertEqual(data.paymentData, "payment-data")
            detailsHandled.fulfill()
            return .completion(resultCode: CheckoutResultCode.authorised.rawValue)
        }
        let onComplete: AdvancedCheckoutCompletionHandler = { _ in
            completionCount += 1
            completed.fulfill()
        }
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onAdditionalDetails: onAdditionalDetails, onComplete: onComplete), paymentMethods: paymentMethods)
        let data = ActionComponentData(
            details: AwaitActionDetails(payload: "payload"),
            paymentData: "payment-data"
        )

        sut.didProvide(data, from: ActionComponentMock(), in: ActionHandlingDropInMock())

        await fulfillment(of: [detailsHandled, completed], timeout: 1)
        XCTAssertEqual(completionCount, 1)
    }

    func test_dropInPaymentFailure_shouldReachFailureHandlerOnce() async {
        let failed = expectation(description: "onFailure called")
        var failureCount = 0
        let onFailure: CheckoutFailureHandler = { _ in
            failureCount += 1
            failed.fulfill()
        }
        let sut = makeAdvancedCheckoutCore(callbacks: .test(onFailure: onFailure), paymentMethods: paymentMethods)
        let paymentMethod = paymentMethods.regular[0]

        sut.didFail(
            with: DropInTestError(),
            from: PaymentComponentMock(paymentMethod: paymentMethod),
            in: ActionHandlingDropInMock()
        )

        await fulfillment(of: [failed], timeout: 1)
        XCTAssertEqual(failureCount, 1)
    }

    func test_dropInActionCompletion_withSessionCurrentResult_shouldCallOnComplete() async {
        let onCompleteExpectation = expectation(description: "onComplete called")
        let session = makeSessionMock()
        session.state.resultCode = .authorised
        session.state.sessionResult = "test-session-result"
        let onComplete: CheckoutCompletionHandler = { result in
            XCTAssertEqual(result.resultCode, .authorised)
            onCompleteExpectation.fulfill()
        }
        let sut = makeSessionCheckoutCore(session: session, callbacks: .test(onComplete: onComplete))
        let component = PaymentComponentMock(paymentMethod: paymentMethods.regular[0])
        sut.pendingPaymentComponent = component

        sut.didComplete(from: ActionComponentMock(), in: ActionHandlingDropInMock())

        await fulfillment(of: [onCompleteExpectation], timeout: 1)
    }

    func test_dropInVoucherCompletion_shouldReportTheLatestSessionResultAndEndThePaymentAttempt() async {
        let completed = expectation(description: "onComplete called")
        var receivedResult: CheckoutResult?
        var failureCount = 0
        let session = makeSessionMock()
        session.state.resultCode = .presentToShopper
        session.state.sessionResult = "test-session-result"
        let callbacks = CheckoutCallbacks.test(
            onComplete: { result in
                receivedResult = result
                completed.fulfill()
            },
            onFailure: { _ in failureCount += 1 }
        )
        let sut = makeSessionCheckoutCore(session: session, callbacks: callbacks)
        let component = PaymentComponentMock(paymentMethod: paymentMethods.regular[0])
        let dropIn = ActionHandlingDropInMock()
        sut.pendingPaymentComponent = component
        sut.pendingDropInComponent = dropIn

        sut.didComplete(from: ActionComponentMock(), in: dropIn)

        await fulfillment(of: [completed], timeout: 1)
        XCTAssertEqual(receivedResult?.resultCode, .presentToShopper)
        XCTAssertEqual(receivedResult?.sessionId, "session-id")
        XCTAssertEqual(receivedResult?.sessionResult, "test-session-result")
        XCTAssertEqual(failureCount, 0)
        XCTAssertEqual(dropIn.endPaymentAttemptCallsCount, 1)
    }

    func test_dropInPaymentComponentProvider_whenGlobalSettingHidesSubmitButton_shouldStillShowSubmitButton() throws {
        configuration = configuration.showsSubmitButton(false)
        let sut = makeAdvancedCheckoutCore(paymentMethods: paymentMethods)
        let blikPaymentMethod = try XCTUnwrap(paymentMethods.regular.first { $0.type == .blik })

        let component = try sut.makeDropInPaymentComponentProvider().buildComponent(for: blikPaymentMethod)

        let blikComponent = try XCTUnwrap(component as? BLIKComponent)
        XCTAssertTrue(blikComponent.configuration.showsSubmitButton)
    }

    private func makeAdvancedCheckoutCore(
        callbacks: AdvancedCheckoutCallbacks = AdvancedCheckoutCallbacks.test(),
        paymentMethods: PaymentMethods?
    ) -> CheckoutCore {
        CheckoutCore(
            configuration: configuration,
            paymentMethods: paymentMethods,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: AdvancedCallbackHandler(callbacks: callbacks)
        )
    }

    private func makeSessionCheckoutCore(session: AdyenSessionMock, callbacks: CheckoutCallbacks = .test()) -> CheckoutCore {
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

    private func makeSessionMock() -> AdyenSessionMock {
        AdyenSessionMock(state: .init(
            data: "session-data",
            identifier: "session-id",
            countryCode: "US",
            shopperLocale: "en_US",
            amount: Dummy.amount,
            paymentMethods: paymentMethods,
            responseConfiguration: .init(installmentOptions: nil, enableStoreDetails: true)
        ))
    }
}

@MainActor
private final class ActionHandlingDropInMock: @preconcurrency AnyDropInComponent, ActionHandlingComponent {

    let context = Dummy.context
    let viewController = UIViewController()
    weak var delegate: DropInComponentDelegate?
    var onHandle: ((Action) -> Void)?

    func handle(_ action: Action) {
        onHandle?(action)
    }

    func reload(with order: PartialPaymentOrder, _ paymentMethods: PaymentMethods) throws {}

    var endPaymentAttemptCallsCount = 0

    func endPaymentAttempt() {
        endPaymentAttemptCallsCount += 1
    }
}

@MainActor
private final class ActionComponentMock: ActionComponent {
    let context = Dummy.context
    weak var delegate: ActionComponentDelegate?
}

private final class DropInLocalizationProviderMock: CheckoutLocalizationProvider {
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        nil
    }
}

private struct DropInTestError: Error {}
