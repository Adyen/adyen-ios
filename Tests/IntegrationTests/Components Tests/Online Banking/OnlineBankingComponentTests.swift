//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenComponents
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class OnlineBankingComponentTests: XCTestCase {

    private var context: AdyenContext!
    private var paymentMethod: OnlineBankingPaymentMethodModel!
    private var style: FormComponentStyle!
    private var sut: OnlineBankingComponent!
    private var analyticsProviderMock: AnalyticsProviderMock!

    override func setUpWithError() throws {
        paymentMethod = try! AdyenCoder.decode(onlineBankingDictionary) as OnlineBankingPaymentMethodModel
        analyticsProviderMock = AnalyticsProviderMock()
        context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Dummy.amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: analyticsProviderMock
        )
        style = FormComponentStyle()
        sut = OnlineBankingComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: BasicComponentConfiguration(style: style)
        )
        getFormViewController().title = "Test title"
    }

    override func tearDownWithError() throws {
        analyticsProviderMock = nil
        context = nil
        paymentMethod = nil
        style = nil
        sut = nil
        try super.tearDownWithError()
    }

    func testComponent_ShouldPaymentMethodTypeBeOnlineBanking() {
        // Given
        let expectedPaymentMethodType: PaymentMethodType = .onlineBankingCZ

        // Action
        let paymentMethodType = sut.paymentMethod.type

        // Assert
        XCTAssertEqual(paymentMethodType, expectedPaymentMethodType)
    }

    func testRequiresKeyboardInput() {
        let childViewController = getFormViewController()

        XCTAssertTrue(childViewController.requiresKeyboardInput)
    }

    func testTitle() {
        // Assert
        XCTAssertEqual(getFormViewController().title, "Test title")
    }

    private func getFormViewController() -> FormViewController {
        (sut.viewController as! SecuredViewController<FormViewController>).childViewController
    }

    func testSubmit_shouldCallPaymentDelegateDidSubmit() {
        // Given
        let sut = OnlineBankingComponent(
            paymentMethod: paymentMethod,
            context: context
        )

        let paymentDelegateMock = PaymentComponentDelegateMock()
        sut.delegate = paymentDelegateMock

        // When
        sut.performSubmit()

        // Then
        XCTAssertEqual(paymentDelegateMock.didSubmitCallsCount, 1)
    }
}
