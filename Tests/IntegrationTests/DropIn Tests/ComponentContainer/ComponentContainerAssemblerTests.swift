//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
import Testing
import UIKit

@MainActor
struct ComponentContainerAssemblerTests {

    /// The shopper opens a secondary screen, like a picker, from the payment form: the resolved router
    /// pushes it on the drop in stack with a back arrow, instead of covering the form with a sheet.
    @Test
    func componentWithSecondaryScreens_whenResolved_shouldRouteThemThroughTheRouter() {
        // Given
        // The modal presenter is the component's fallback for when nothing routes it.
        let modalPresenter = PresenterSpy()
        let component = SecondaryScreenComponentMock(defaultPresenter: modalPresenter)
        let sut = makeSUT()

        // When
        let router = sut.resolveComponentContainerRouter(
            for: component,
            isDropInRoot: false,
            listener: ComponentContainerRouterListenerSpy()
        )
        let navigationController = UINavigationController(rootViewController: router.rootViewController)
        let screen = UIViewController()
        component.presenter.presentViewController(screen, animated: false)

        // Then
        // The screen was pushed by the router; the modal fallback was never used.
        #expect(navigationController.topViewController === screen)
        #expect(modalPresenter.presentedViewController == nil)

        // The routing only keeps the router weakly, so the test must keep it alive until here.
        withExtendedLifetime(router) {}
    }

    // MARK: - Helper

    private func makeSUT() -> ComponentContainerAssembler {
        ComponentContainerAssembler(
            configuration: DropInConfiguration(),
            dropInFlowManager: DropInFlowManagingMock(),
            partialPaymentDelegate: nil
        )
    }

    private final class SecondaryScreenComponentMock: PresentablePaymentComponentMock, SecondaryScreenPresentingComponent {
        let presenter: RoutablePresenter

        init(defaultPresenter: ViewControllerPresenter) {
            presenter = RoutablePresenter(default: defaultPresenter)
            super.init(
                paymentMethod: PaymentMethodMock(type: .payPal, name: "PayPal"),
                viewController: UIViewController()
            )
        }
    }

    private final class ComponentContainerRouterListenerSpy: ComponentContainerRouterListener {
        func didDismissComponentContainer(completion: (() -> Void)?) {}
    }

    private final class PresenterSpy: ViewControllerPresenter {
        var presentedViewController: UIViewController?
        var dismissedViewController: UIViewController?

        func presentViewController(_ viewController: UIViewController, animated: Bool) {
            presentedViewController = viewController
        }

        func dismissViewController(_ viewController: UIViewController, animated: Bool) {
            dismissedViewController = viewController
        }
    }
}
