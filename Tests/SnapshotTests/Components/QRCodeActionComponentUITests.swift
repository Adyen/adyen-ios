//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class QRCodeActionComponentUITests: XCTestCase {

    override func setUp() async throws {
        try await super.setUp()
        AdyenDependencyValues.overrideTestValues {
            $0.imageLoader = ImageLoaderMock()
        }
    }
    
    override func tearDown() async throws {
        AdyenDependencyValues.resetTestValues()
        try await super.tearDown()
    }

    func testUIConfigurationForPromptPay() {
        lazy var method = GenericPaymentMethod(type: .promptPay, name: "promptpay")
        let action = QRCodeAction(qrCodePaymentMethodType: .promptPay, qrCodeData: "DummyData", paymentData: "DummyData")

        let dummyExpectation = expectation(description: "Dummy Expectation")

        let sut = QRCodeActionComponent(context: Dummy.context)
        sut.configuration.theme = customTheme()
        let actionPresentationDelegate = ActionPresentationDelegateMock()
        sut.actionPresentationDelegate = actionPresentationDelegate

        actionPresentationDelegate.doPresent = { viewController in
            let qrCodeViewController = try XCTUnwrap(viewController as? QRCodeViewController)

            self.setupRootViewController(qrCodeViewController)
            self.wait(for: qrCodeViewController)
            self.assertViewControllerImage(matching: qrCodeViewController, named: "promptPay")

            dummyExpectation.fulfill()
        }

        sut.handle(action)

        waitForExpectations(timeout: 5, handler: nil)
    }

    func testUIConfigurationForPix() {
        lazy var method = GenericPaymentMethod(type: .pix, name: "pix")
        let action = QRCodeAction(qrCodePaymentMethodType: .pix, qrCodeData: "DummyData", paymentData: "DummyData")

        let dummyExpectation = expectation(description: "Dummy Expectation")

        let sut = QRCodeActionComponent(context: Dummy.context)
        sut.configuration.theme = customTheme()
        let actionPresentationDelegate = ActionPresentationDelegateMock()
        sut.actionPresentationDelegate = actionPresentationDelegate

        actionPresentationDelegate.doPresent = { viewController in
            let qrCodeViewController = try XCTUnwrap(viewController as? QRCodeViewController)

            self.setupRootViewController(qrCodeViewController)
            self.wait(for: qrCodeViewController)
            self.verifyViewControllerImage(matching: qrCodeViewController, named: "pix")

            dummyExpectation.fulfill()
        }

        sut.handle(action)

        waitForExpectations(timeout: 5, handler: nil)
    }

    func testUIConfigurationForUPIQRCode() {
        lazy var method = GenericPaymentMethod(type: .upiQR, name: "upi")
        let action = QRCodeAction(qrCodePaymentMethodType: .upiQR, qrCodeData: "DummyData", paymentData: "DummyData")

        let dummyExpectation = expectation(description: "Dummy Expectation")

        let sut = QRCodeActionComponent(context: Dummy.context)
        sut.configuration.theme = customTheme()
        let actionPresentationDelegate = ActionPresentationDelegateMock()
        sut.actionPresentationDelegate = actionPresentationDelegate

        actionPresentationDelegate.doPresent = { viewController in
            let qrCodeViewController = try XCTUnwrap(viewController as? QRCodeViewController)

            self.setupRootViewController(qrCodeViewController)
            self.wait(for: qrCodeViewController)
            self.verifyViewControllerImage(matching: qrCodeViewController, named: "upi")

            dummyExpectation.fulfill()
        }

        sut.handle(action)

        waitForExpectations(timeout: 5, handler: nil)
    }
}

// MARK: - Convenience

private extension QRCodeActionComponentUITests {

    func wait(for qrCodeViewController: QRCodeViewController) {
        self.wait { qrCodeViewController.logoImageView.image != nil }
        // Allow the ui to reflect all changes
        self.wait(for: .aMoment)
    }

    func customTheme() -> CheckoutTheme {
        CheckoutTheme(
            colors: CheckoutColors(
                background: .lightGray,
                container: .cyan,
                primary: .brown,
                textOnPrimary: .yellow,
                text: .red,
                textSecondary: .blue
            )
        )
    }
}
