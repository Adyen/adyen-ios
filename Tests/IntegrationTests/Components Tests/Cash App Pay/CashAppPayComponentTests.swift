//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import XCTest

#if canImport(AdyenCashAppPay)
    @_spi(AdyenInternal) @testable import Adyen
    @testable import AdyenCashAppPay
    @_spi(AdyenInternal) @testable import AdyenUI
    import Foundation
    @testable import PayKit
    import UIKit

    @MainActor
    final class CashAppPayComponentTests: XCTestCase {
        
        private enum ErrorOption {
            case apiError(PayKit.APIError)
            case integrationError(PayKit.IntegrationError)
            case networkError(PayKit.NetworkError)
        }
    
        var paymentMethodString = """
            {
              "configuration" : {
                "scopeId" : "asd",
                "clientId" : "asd"
              },
              "name" : "Cash App Pay",
              "type" : "cashapp"
            }
        """
    
        lazy var paymentMethod: CashAppPayPaymentMethodModel = {
            try! JSONDecoder().decode(CashAppPayPaymentMethodModel.self, from: paymentMethodString.data(using: .utf8)!)
        }()
    
        private static var integrationError: PayKit.IntegrationError = .init(
            category: .MERCHANT_ERROR,
            code: .BRAND_NOT_FOUND,
            detail: "integrationError",
            field: "error"
        )
    
        private static var apiError: PayKit.APIError = .init(
            category: .API_ERROR,
            code: .GATEWAY_TIMEOUT,
            detail: "apiError",
            field: nil
        )
        
        var context: AdyenContext!
        
        var oneTimeAction: PaymentAction {
            let moneyAmount = Money(amount: UInt(5000), currency: .USD)
            return PaymentAction.oneTimePayment(
                scopeID: "test",
                money: moneyAmount
            )
        }
        
        var onFileAction: PaymentAction {
            PaymentAction.onFilePayment(
                scopeID: "test",
                accountReferenceID: nil
            )
        }
        
        var oneTimeGrant: CustomerRequest.Grant {
            .init(id: "grantId1", customerID: "testId", action: oneTimeAction, status: .ACTIVE, type: .ONE_TIME, channel: .IN_APP, createdAt: Date(), updatedAt: Date(), expiresAt: nil)
        }
        
        var onFileGrant: CustomerRequest.Grant {
            .init(id: "onFileGrantId1", customerID: "testId", action: onFileAction, status: .ACTIVE, type: .EXTENDED, channel: .IN_APP, createdAt: Date(), updatedAt: Date(), expiresAt: nil)
        }
        
        override func setUpWithError() throws {
            try super.setUpWithError()
            context = Dummy.context
        }

        override func tearDownWithError() throws {
            context = nil
            try super.tearDownWithError()
        }
        
        // TODO: Re-enable after theme injection is complete
        // This test uses deprecated `FormComponentStyle.toggle` which will be replaced with `CheckoutTheme`
        // The test requires `FormToggleItemView` to accept and use theme parameter instead of hardcoded default
        func DISABLED_testUIConfiguration() {
            var componentStyle = FormComponentStyle()
            
            componentStyle.backgroundColor = .green
            
            // switch
            componentStyle.toggle.title.backgroundColor = .green
            componentStyle.toggle.title.color = .yellow
            componentStyle.toggle.title.font = .systemFont(ofSize: 5)
            componentStyle.toggle.title.textAlignment = .left
            componentStyle.toggle.backgroundColor = .magenta
            
            let config = CashAppPayConfiguration(redirectURL: URL(string: "test")!, showsStorePaymentMethodField: true, style: componentStyle)
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            sut.viewController.loadViewIfNeeded()

            let storeDetailsItemView: FormToggleItemView? = sut.viewController.view.findView(with: "AdyenCashAppPay.CashAppPayComponent.storeDetailsItem")
            let storeDetailsItemTitleLabel: UILabel? = sut.viewController.view.findView(with: "AdyenCashAppPay.CashAppPayComponent.storeDetailsItem.titleLabel")
            
            // Test store card details switch
//            XCTAssertEqual(storeDetailsItemView?.backgroundColor, .magenta)
//            XCTAssertEqual(storeDetailsItemTitleLabel?.backgroundColor, .green)
//            XCTAssertEqual(storeDetailsItemTitleLabel?.textAlignment, .left)
//            XCTAssertEqual(storeDetailsItemTitleLabel?.textColor, .yellow)
//            XCTAssertEqual(storeDetailsItemTitleLabel?.font, .systemFont(ofSize: 5))

            //  XCTAssertEqual(sut.viewController.view.backgroundColor, .green)
        }

        func test_storeDetailsItem_withEnglishLocale_shouldShowGenericTitle() throws {
            let config = try CashAppPayConfiguration(
                redirectURL: XCTUnwrap(URL(string: "test")),
                showsStorePaymentMethodField: true,
                localizationParameters: LocalizationParameters(enforcedLocale: "en-US")
            )
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)

            XCTAssertEqual(sut.storeDetailsItem.title, "Remember for next time")
        }

        func test_storeDetailsItem_withStoreFieldEnabled_shouldBeVisible() throws {
            
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")), showsStorePaymentMethodField: true)
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            sut.viewController.loadViewIfNeeded()

            let storeDetailsToggleView: UIView? = sut.viewController.view.findView(with: "AdyenCashAppPay.CashAppPayComponent.storeDetailsItem")
            
            XCTAssertNotNil(storeDetailsToggleView)
        }
        
        func test_storeDetailsItem_withStoreFieldDisabled_shouldBeHidden() throws {
            
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")), showsStorePaymentMethodField: false)
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            sut.viewController.loadViewIfNeeded()

            let storeDetailsToggleView: UIView? = sut.viewController.view.findView(with: "AdyenCashAppPay.CashAppPayComponent.storeDetailsItem")
            
            XCTAssertNil(storeDetailsToggleView)
        }
        
        func test_requiresUserInteraction_withStoreFieldEnabled_shouldBeTrue() throws {
            let config = try CashAppPayConfiguration(
                redirectURL: XCTUnwrap(URL(string: "test")),
                showsStorePaymentMethodField: true
            )
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)

            XCTAssertTrue(sut.requiresUserInteraction)
        }

        func test_requiresUserInteraction_withStoreFieldDisabled_shouldBeFalse() throws {
            let config = try CashAppPayConfiguration(
                redirectURL: XCTUnwrap(URL(string: "test")),
                showsStorePaymentMethodField: false
            )
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)

            XCTAssertFalse(sut.requiresUserInteraction)
        }

        func test_stopLoading_shouldHideButtonActivityIndicator() throws {
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")), showsStorePaymentMethodField: true)
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            sut.viewController.loadViewIfNeeded()

            XCTAssertFalse(sut.cashAppPayButton.showsActivityIndicator)
            sut.cashAppPayButton.showsActivityIndicator = true
            sut.stopLoading()
            XCTAssertFalse(sut.cashAppPayButton.showsActivityIndicator)
        }
        
        func test_viewDidLoad_shouldSendInitialAndRenderedEvents() throws {
            
            // Given
            let analyticsProviderMock = AnalyticsProviderMock()
            let context = AdyenContext(
                apiContext: Dummy.apiContext,
                amount: Dummy.amount,
                publicKey: Dummy.publicKey,
                browserInfo: nil,
                analyticsProvider: analyticsProviderMock
            )
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)

            // When
            sut.viewDidLoad(viewController: sut.viewController)

            // Then
            XCTAssertEqual(analyticsProviderMock.initialEventCallsCount, 1)
            XCTAssertEqual(analyticsProviderMock.infos.count, 1)
            let infoType = analyticsProviderMock.infos.first?.type
            XCTAssertEqual(infoType, .rendered)
        }
        
        func test_paymentMethodType_shouldBeCashAppPay() throws {
            // Given
            let expectedPaymentMethodType: PaymentMethodType = .cashAppPay
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            // Action
            let paymentMethodType = sut.paymentMethod.type
            
            // Assert
            XCTAssertEqual(paymentMethodType, expectedPaymentMethodType)
        }
        
        func test_storeDetailsItem_withZeroAmount_shouldShowAndSubmitShopperChoice() throws {
            let configuration = try CashAppPayConfiguration(
                redirectURL: XCTUnwrap(URL(string: "test")),
                showsStorePaymentMethodField: true
            )
            let zeroAmountContext = AdyenContext(
                apiContext: Dummy.apiContext,
                amount: Amount(value: 0, currencyCode: "USD"),
                publicKey: Dummy.publicKey,
                browserInfo: nil,
                analyticsProvider: AnalyticsProviderMock()
            )
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: zeroAmountContext,
                configuration: configuration
            )
            let delegate = PaymentComponentDelegateMock()
            sut.delegate = delegate
            sut.viewController.loadViewIfNeeded()

            let storeDetailsToggleView: UIView? = sut.viewController.view.findView(
                with: "AdyenCashAppPay.CashAppPayComponent.storeDetailsItem"
            )
            XCTAssertNotNil(storeDetailsToggleView)

            sut.submitApprovedRequest(with: [onFileGrant], profile: .init(id: "testId", cashtag: "testtag"))

            let submittedData = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data)
            XCTAssertEqual(submittedData.storePaymentMethod, false)
        }

        func test_submit_withStoreFieldHiddenAndStorePaymentMethodEnabled_shouldSubmitTrue() throws {
            // Given
            let configuration = try CashAppPayConfiguration(
                redirectURL: XCTUnwrap(URL(string: "test")),
                showsStorePaymentMethodField: false,
                storePaymentMethod: true
            )
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: context,
                configuration: configuration
            )
            let delegate = PaymentComponentDelegateMock()
            sut.delegate = delegate

            // When
            sut.submitApprovedRequest(with: [onFileGrant], profile: .init(id: "testId", cashtag: "testtag"))

            // Then
            let submittedData = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data)
            XCTAssertEqual(submittedData.storePaymentMethod, true)
        }

        func test_submitApprovedRequest_withOneTimeGrant_shouldSubmitOneTimeDetails() throws {
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            let delegate = PaymentComponentDelegateMock()
            sut.delegate = delegate
            sut.viewController.loadViewIfNeeded()

            let finalizationExpectation = expectation(description: "Component should finalize.")

            sut.submitApprovedRequest(with: [oneTimeGrant], profile: .init(id: "testId", cashtag: "testtag"))

            let submitted = try XCTUnwrap(delegate.didSubmitReceivedArguments)
            XCTAssertTrue(submitted.component === sut)
            XCTAssertTrue(submitted.data.paymentMethod is CashAppPayDetails)
            let details = try XCTUnwrap(submitted.data.paymentMethod as? CashAppPayDetails)

            XCTAssertEqual(details.grantId, "grantId1")
            XCTAssertNil(details.cashtag)
            XCTAssertEqual(details.customerId, "testId")
            XCTAssertNil(details.onFileGrantId)

            Task {
                await sut.finalizeIfNeeded(success: true)
                finalizationExpectation.fulfill()
            }

            waitForExpectations(timeout: 10, handler: nil)
        }
        
        func test_submitApprovedRequest_withOneTimeAndOnFileGrants_shouldSubmitBothGrants() throws {
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(paymentMethod: paymentMethod, context: context, configuration: config)
            
            let delegate = PaymentComponentDelegateMock()
            sut.delegate = delegate
            sut.viewController.loadViewIfNeeded()

            let finalizationExpectation = expectation(description: "Component should finalize.")

            sut.submitApprovedRequest(with: [oneTimeGrant, onFileGrant], profile: .init(id: "testId", cashtag: "testtag"))

            let submitted = try XCTUnwrap(delegate.didSubmitReceivedArguments)
            XCTAssertTrue(submitted.component === sut)
            XCTAssertTrue(submitted.data.paymentMethod is CashAppPayDetails)
            let details = try XCTUnwrap(submitted.data.paymentMethod as? CashAppPayDetails)

            XCTAssertEqual(details.grantId, "grantId1")
            XCTAssertEqual(details.customerId, "testId")
            XCTAssertEqual(details.cashtag, "testtag")
            XCTAssertEqual(details.onFileGrantId, "onFileGrantId1")

            Task {
                await sut.finalizeIfNeeded(success: true)
                finalizationExpectation.fulfill()
            }

            waitForExpectations(timeout: 10, handler: nil)
        }

        func test_performSubmit_shouldCallDelegateDidSubmit() throws {
            // Given
            let configuration = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: context,
                configuration: configuration
            )
            sut.viewController.loadViewIfNeeded()

            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock

            let finalizationExpectation = expectation(description: "Component should finalize.")

            // When
            sut.performSubmit()
            sut.submitApprovedRequest(with: [oneTimeGrant, onFileGrant], profile: .init(id: "testId", cashtag: "testtag"))

            // Then
            Task {
                await sut.finalizeIfNeeded(success: true)
                finalizationExpectation.fulfill()
            }
            wait(for: [finalizationExpectation], timeout: 10)
            XCTAssertEqual(paymentDelegateMock.didSubmitCallsCount, 1)
        }
        
        func test_submitApprovedRequest_withoutGrants_shouldFailWithErrorEvent() throws {
            let analyticsProviderMock = AnalyticsProviderMock()
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: Dummy.context(analyticsProvider: analyticsProviderMock),
                configuration: config
            )
            
            sut.viewController.loadViewIfNeeded()
            
            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock
            
            let failureExpectation = expectation(description: "didFail must be called when submitting fails.")
            paymentDelegateMock.onDidFail = { _, _ in
                let errorEvent = analyticsProviderMock.errors[0]
                XCTAssertEqual(errorEvent.component, "cashapp")
                XCTAssertEqual(errorEvent.errorType, .thirdParty)
                XCTAssertEqual(
                    errorEvent.code,
                    AnalyticsConstants.ErrorCode.thirdPartyError.stringValue
                )
                XCTAssertEqual(errorEvent.message, "There was no grant object in the customer request.")
                failureExpectation.fulfill()
            }
            
            sut.submitApprovedRequest(with: [], profile: .init(id: "test", cashtag: "test"))
            wait(for: [failureExpectation], timeout: 5)
        }
        
        func test_stateDidChange_withIntegrationError_shouldFailWithErrorEvent() throws {
            let analyticsProviderMock = AnalyticsProviderMock()
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: Dummy.context(analyticsProvider: analyticsProviderMock),
                configuration: config
            )
            
            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock
            
            let errorExpectation = expectation(description: "should fail with integration error")
            
            paymentDelegateMock.onDidFail = { _, _ in
                let errorEvent = analyticsProviderMock.errors[0]
                XCTAssertEqual(errorEvent.component, "cashapp")
                XCTAssertEqual(errorEvent.errorType, .thirdParty)
                XCTAssertEqual(
                    errorEvent.code,
                    AnalyticsConstants.ErrorCode.thirdPartyError.stringValue
                )
                XCTAssertEqual(errorEvent.message, "CashApp integration error")
                errorExpectation.fulfill()
            }
            
            sut.stateDidChange(to: .integrationError(Self.integrationError))
            wait(for: [errorExpectation], timeout: 5)
        }
        
        func test_stateDidChange_withAPIError_shouldFailWithErrorEvent() throws {
            let analyticsProviderMock = AnalyticsProviderMock()
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: Dummy.context(analyticsProvider: analyticsProviderMock),
                configuration: config
            )
            
            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock
            
            let errorExpectation = expectation(description: "should fail with integration error")
            
            paymentDelegateMock.onDidFail = { _, _ in
                let errorEvent = analyticsProviderMock.errors[0]
                XCTAssertEqual(errorEvent.component, "cashapp")
                XCTAssertEqual(errorEvent.errorType, .thirdParty)
                XCTAssertEqual(
                    errorEvent.code,
                    AnalyticsConstants.ErrorCode.thirdPartyError.stringValue
                )
                XCTAssertEqual(errorEvent.message, "CashApp api error")
                errorExpectation.fulfill()
            }
            
            sut.stateDidChange(to: .apiError(Self.apiError))
            wait(for: [errorExpectation], timeout: 5)
        }
        
        func test_stateDidChange_withUnexpectedError_shouldFailWithErrorEvent() throws {
            let analyticsProviderMock = AnalyticsProviderMock()
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: Dummy.context(analyticsProvider: analyticsProviderMock),
                configuration: config
            )
            
            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock
            
            let errorExpectation = expectation(description: "should fail with integration error")
            
            paymentDelegateMock.onDidFail = { _, _ in
                let errorEvent = analyticsProviderMock.errors[0]
                XCTAssertEqual(errorEvent.component, "cashapp")
                XCTAssertEqual(errorEvent.errorType, .thirdParty)
                XCTAssertEqual(
                    errorEvent.code,
                    AnalyticsConstants.ErrorCode.thirdPartyError.stringValue
                )
                XCTAssertEqual(errorEvent.message, "CashApp unexpected error")
                errorExpectation.fulfill()
            }
            
            sut.stateDidChange(to: .unexpectedError(.emptyErrorArray))
            wait(for: [errorExpectation], timeout: 5)
        }
        
        func test_stateDidChange_withNetworkError_shouldFailWithErrorEvent() throws {
            let analyticsProviderMock = AnalyticsProviderMock()
            let config = try CashAppPayConfiguration(redirectURL: XCTUnwrap(URL(string: "test")))
            let sut = CashAppPayComponent(
                paymentMethod: paymentMethod,
                context: Dummy.context(analyticsProvider: analyticsProviderMock),
                configuration: config
            )
            
            let paymentDelegateMock = PaymentComponentDelegateMock()
            sut.delegate = paymentDelegateMock
            
            let errorExpectation = expectation(description: "should fail with integration error")
            
            paymentDelegateMock.onDidFail = { _, _ in
                let errorEvent = analyticsProviderMock.errors[0]
                XCTAssertEqual(errorEvent.component, "cashapp")
                XCTAssertEqual(errorEvent.errorType, .thirdParty)
                XCTAssertEqual(
                    errorEvent.code,
                    AnalyticsConstants.ErrorCode.thirdPartyError.stringValue
                )
                XCTAssertNotNil(errorEvent.message)
                errorExpectation.fulfill()
            }
            
            sut.stateDidChange(to: .networkError(.noResponse))
            wait(for: [errorExpectation], timeout: 5)
        }
    }
#endif
