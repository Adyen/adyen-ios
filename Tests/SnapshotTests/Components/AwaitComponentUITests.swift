//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class AwaitComponentUITests: XCTestCase {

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

    func testUIForBlik() {
        verifyAwaitScreen(for: .blik, theme: .default, named: "blik")
    }

    func testUIWithCustomTheme() {
        let theme = CheckoutTheme(
            colors: CheckoutColors(
                background: .lightGray,
                primary: .brown,
                disabled: .cyan,
                text: .red,
                textSecondary: .blue
            )
        )
        verifyAwaitScreen(for: .mbWay, theme: theme, named: "mbway_customTheme")
    }

    // MARK: - Private

    private func verifyAwaitScreen(for paymentMethodType: PaymentMethodType, theme: CheckoutTheme, named name: String) {
        let presentationExpectation = expectation(description: "Await screen presented")

        let actionPresentationDelegate = ActionPresentationDelegateMock()
        let sut = AwaitComponent(
            context: Dummy.context,
            flow: .standard(AwaitAction(paymentData: "data", paymentMethodType: paymentMethodType)),
            actionPresentationDelegate: actionPresentationDelegate,
            configuration: .init(theme: theme),
            pollingHandlerProvider: PollingHandlerProvider(context: Dummy.context)
        )

        actionPresentationDelegate.doPresent = { viewController in
            self.setupRootViewController(viewController)
            self.verifyViewControllerImage(matching: viewController, named: name)
            presentationExpectation.fulfill()
        }

        sut.handle()

        waitForExpectations(timeout: 10, handler: nil)
    }
}
