//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import Testing
import UIKit

@MainActor
struct PreselectedPaymentMethodRouterTests {

    // MARK: - Payment Method List Tests

    @Test("The list is the root of its own module, so the preselected module embeds it in a navigation controller.")
    func presentPaymentMethodList_shouldPresentTheListInANavigationController() throws {
        // Given
        let listRouter = RouterMock()
        let viewController = ViewControllerSpy()
        let sut = makeSUT(viewController: viewController, paymentMethodListRouter: listRouter)

        // When
        sut.presentPaymentMethodList()

        // Then
        let navigationController = try #require(viewController.capturedPresentedViewController as? UINavigationController)
        #expect(navigationController.viewControllers == [listRouter.rootViewController])
        #expect(sut.childRouter === listRouter)
    }

    // MARK: - Helpers

    private func makeSUT(
        viewController: UIViewController = UIViewController(),
        listener: PreselectedPaymentMethodRouterListenerMock? = nil,
        paymentMethodListRouter: RouterMock? = nil,
        theme: CheckoutTheme = CheckoutTheme()
    ) -> PreselectedPaymentMethodRouter {
        let paymentMethodListAssembler = PaymentMethodListAssemblerProtocolMock()
        paymentMethodListAssembler.resolvePaymentMethodListRouterReturnValue = paymentMethodListRouter ?? RouterMock()

        return PreselectedPaymentMethodRouter(
            viewController: viewController,
            listener: listener ?? PreselectedPaymentMethodRouterListenerMock(),
            paymentMethodListAssembler: paymentMethodListAssembler,
            componentContainerAssembler: ComponentContainerAssemblerProtocolMock(),
            storedPaymentMethodContentAssembler: StoredPaymentMethodContentAssemblerStub(),
            theme: theme
        )
    }
}

@MainActor
private final class StoredPaymentMethodContentAssemblerStub: StoredPaymentMethodContentAssembling {

    func resolveStoredPaymentMethodContentRouter(
        for component: PaymentComponent,
        isPresentedModally: Bool,
        listener: StoredPaymentMethodContentRouterListener
    ) -> Router? {
        RouterMock()
    }
}
