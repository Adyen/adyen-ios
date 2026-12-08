//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenComponents
import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class OnlineBankingComponentUITests: XCTestCase {

    private var paymentMethod: OnlineBankingPaymentMethodModel!
    private var context: AdyenContext!
    private var style: FormComponentStyle!

    override func setUpWithError() throws {
        try super.setUpWithError()
        paymentMethod = try! AdyenCoder.decode(onlineBankingDictionary) as OnlineBankingPaymentMethodModel
        context = AdyenContext(apiContext: Dummy.apiContext, amount: Dummy.amount, publicKey: Dummy.publicKey, browserInfo: nil, analyticsProvider: AnalyticsProviderMock())
        style = FormComponentStyle()
    }

    override func tearDownWithError() throws {
        paymentMethod = nil
        context = nil
        style = nil
        try super.tearDownWithError()
    }

    func testUIElements() {
        style.backgroundColor = .green

        // Footer
        style.mainButtonItem.button.title.color = .white
        style.mainButtonItem.button.title.backgroundColor = .red
        style.mainButtonItem.button.title.textAlignment = .center
        style.mainButtonItem.button.title.font = .systemFont(ofSize: 22)
        style.mainButtonItem.button.backgroundColor = .red
        style.mainButtonItem.backgroundColor = .brown

        // Text field
        style.textField.text.color = .yellow
        style.textField.text.font = .systemFont(ofSize: 5)
        style.textField.text.textAlignment = .center
        style.textField.placeholderText = TextStyle(
            font: .preferredFont(forTextStyle: .headline),
            color: .systemOrange,
            textAlignment: .center
        )

        style.textField.title.backgroundColor = .blue
        style.textField.title.color = .green
        style.textField.title.font = .systemFont(ofSize: 18)
        style.textField.title.textAlignment = .left
        style.textField.backgroundColor = .blue

        let config = BasicComponentConfiguration(style: style)
        let sut = OnlineBankingComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: config
        )
        
        assertViewControllerImage(matching: sut.viewController, named: "UI_configuration")
    }

    func testPressContinueButton() throws {
        // Given
        let config = BasicComponentConfiguration(style: style)
        let sut = OnlineBankingComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: config
        )
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate

        // Then
        let button: FormButton! = sut.viewController.view.findView(with: "AdyenComponents.OnlineBankingComponent.continueButton.button")

        button.sendActions(for: .touchUpInside)
        
        let submitted = try XCTUnwrap(delegate.didSubmitReceivedArguments)
        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        XCTAssertTrue(submitted.component === sut)
        let details = try XCTUnwrap(submitted.data.paymentMethod as? OnlineBankingDetails)
        XCTAssertEqual(details.type, .onlineBankingCZ)
        XCTAssertEqual(details.issuer, "jp")
        sut.stopLoading()

        verifyViewControllerImage(matching: sut.viewController, named: "online_banking_flow")
    }

    func testContinueButtonLoading() throws {
        // Given
        let config = BasicComponentConfiguration(style: style)
        let sut = OnlineBankingComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: config
        )

        UIApplication.shared.adyen.mainKeyWindow?.rootViewController = sut.viewController
       
        let button: FormButton = try XCTUnwrap(
            sut.viewController.view.findView(with: "AdyenComponents.OnlineBankingComponent.continueButton.button")
        )

        try withoutAnimation {
            // start loading
            button.showsActivityIndicator = true
            wait(until: button, at: \.showsActivityIndicator, is: true)
            assertViewControllerImage(matching: sut.viewController, named: "initial_state")

            // stop loading
            sut.stopLoading()
            button.showsActivityIndicator = false
            wait(until: button, at: \.showsActivityIndicator, is: false)
            assertViewControllerImage(matching: sut.viewController, named: "stopped_loading")
        }
    }

}
