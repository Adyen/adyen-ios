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
struct DropInSecondaryScreenRoutingTests {

    /// The shopper opens a secondary screen, like a picker, from the payment form:
    /// it slides in on the same stack with a back arrow, instead of covering the form with a sheet.
    @Test
    func present_shouldPushTheScreenOnTheRouterStack() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)

        // Then
        // The screen sits on top of the router's own screen, and its title stays inline because it did not ask for a large one.
        #expect(navigationController.topViewController === screen)
        #expect(screen.navigationItem.largeTitleDisplayMode == .never)
    }

    /// A screen that asks for a large title, like the address form, keeps it instead of being forced inline.
    @Test
    func present_givenScreenAskingForLargeTitle_shouldKeepTheLargeTitle() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let screen = UIViewController()
        screen.navigationItem.largeTitleDisplayMode = .always

        // When
        sut.presentViewController(screen, animated: false)

        // Then
        #expect(navigationController.topViewController === screen)
        #expect(screen.navigationItem.largeTitleDisplayMode == .always)
    }

    /// The shopper opens the address form from a payment form whose title is large:
    /// the address form's title shows large as well, and shrinks into the bar once the form is scrolled.
    @Test
    func present_givenAddressForm_shouldShowLargeTitleThatShrinksOnScroll() throws {
        // Given
        let (sut, navigationController, _) = makeSUT()
        navigationController.navigationBar.prefersLargeTitles = true
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = navigationController
        window.isHidden = false
        let inlineScreen = UIViewController()
        sut.presentViewController(inlineScreen, animated: false)
        window.layoutIfNeeded()
        let inlineBarHeight = navigationController.navigationBar.frame.height
        sut.dismissViewController(inlineScreen, animated: false)
        let addressForm = makeAddressForm(presenter: sut)

        // When
        sut.presentViewController(addressForm, animated: false)
        window.layoutIfNeeded()

        // Then
        let largeBarHeight = navigationController.navigationBar.frame.height
        #expect(largeBarHeight > inlineBarHeight)

        // When - the keyboard covers the lower half, so the form no longer fits and the shopper scrolls it
        let scrollView = try #require(scrollView(in: addressForm.view))
        scrollView.contentInset.bottom = window.bounds.height / 2
        scrollView.contentOffset.y += largeBarHeight
        window.layoutIfNeeded()

        // Then
        #expect(navigationController.navigationBar.frame.height == inlineBarHeight)
        window.isHidden = true
    }

    /// The shopper goes back from a secondary screen to the payment form it was opened from.
    @Test
    func dismissViewController_withTheTopSecondaryScreen_shouldReturnToTheRouterRoot() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let screen = UIViewController()
        sut.presentViewController(screen, animated: false)

        // When
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(navigationController.topViewController === sut.rootViewController)
        #expect(!navigationController.viewControllers.contains(screen))
    }

    /// The shopper drilled two levels deep, like a picker opening a search: going back
    /// from the top one lands on the first secondary screen, not on the form.
    @Test
    func dismissViewController_withTopOfTwoScreens_shouldReturnToFirstScreen() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let firstScreen = UIViewController()
        let secondScreen = UIViewController()
        sut.presentViewController(firstScreen, animated: false)
        sut.presentViewController(secondScreen, animated: false)

        // When
        sut.dismissViewController(secondScreen, animated: false)

        // Then
        #expect(navigationController.topViewController === firstScreen)
        #expect(!navigationController.viewControllers.contains(secondScreen))
    }

    /// A screen lower in the stack asks to be closed, like the first picker reporting a selection
    /// while a second screen sits on top: everything above the form is popped away.
    @Test
    func dismissViewController_withLowerOfTwoScreens_shouldReturnToRouterRoot() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let firstScreen = UIViewController()
        let secondScreen = UIViewController()
        sut.presentViewController(firstScreen, animated: false)
        sut.presentViewController(secondScreen, animated: false)

        // When
        sut.dismissViewController(firstScreen, animated: false)

        // Then
        #expect(navigationController.topViewController === sut.rootViewController)
        #expect(navigationController.viewControllers.count == 2)
    }

    /// A screen the router never showed, like an alert presented elsewhere, is not the router's to close.
    @Test
    func dismissViewController_withAScreenOutsideTheStack_shouldDoNothing() {
        // Given
        let (sut, navigationController, _) = makeSUT()
        let outsideScreen = UIViewController()

        // When
        sut.dismissViewController(outsideScreen, animated: false)

        // Then
        #expect(navigationController.topViewController === sut.rootViewController)
        #expect(navigationController.viewControllers.count == 2)
    }

    /// The form itself and anything below it, like the payment method list,
    /// are not secondary screens: closing them is not the router's job.
    @Test
    func dismissViewController_withTheRouterRootOrBelow_shouldDoNothing() {
        // Given
        let (sut, navigationController, previousScreen) = makeSUT()

        // When
        sut.dismissViewController(sut.rootViewController, animated: false)
        sut.dismissViewController(previousScreen, animated: false)

        // Then
        #expect(navigationController.topViewController === sut.rootViewController)
        #expect(navigationController.viewControllers.count == 2)
    }

    /// A router whose screen is not inside a navigation stack has nowhere to push or pop:
    /// nothing happens and nothing crashes.
    @Test
    func presentAndDismiss_withoutANavigationController_shouldDoNothing() {
        // Given
        let sut = SecondaryScreenRouterStub()
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(screen.navigationController == nil)
    }

    /// The router is created after the component, so it connects itself to the component's
    /// presenter: from then on the component's secondary screens are pushed on the router's stack.
    @Test
    func routeSecondaryScreens_shouldRouteTheComponentPresenterThroughTheRouter() {
        // Given
        // The modal presenter is the component's fallback for when nothing routes it.
        let modalPresenter = PresenterSpy()
        let component = SecondaryScreenComponentMock(defaultPresenter: modalPresenter)
        let (sut, navigationController, _) = makeSUT()

        // When
        sut.routeSecondaryScreens(of: component)
        let screen = UIViewController()
        component.presenter.presentViewController(screen, animated: false)

        // Then
        // The screen was pushed by the router; the modal fallback was never used.
        #expect(navigationController.topViewController === screen)
        #expect(modalPresenter.presentedViewController == nil)
    }

    // MARK: - Helper

    /// The router's screen sits on a navigation stack, one level above a previous screen,
    /// like the payment form above the payment method list.
    private func makeSUT() -> (
        sut: SecondaryScreenRouterStub,
        navigationController: UINavigationController,
        previousScreen: UIViewController
    ) {
        let previousScreen = UIViewController()
        let sut = SecondaryScreenRouterStub()
        let navigationController = UINavigationController()
        navigationController.setViewControllers([previousScreen, sut.rootViewController], animated: false)
        return (sut, navigationController, previousScreen)
    }

    /// The address form as a component shows it: wrapped in the screen that blurs it in the background.
    private func makeAddressForm(presenter: ViewControllerPresenter) -> UIViewController {
        let viewModel = AddressInputFormViewController.ViewModel(
            for: .billing,
            style: FormComponentStyle(),
            localizationParameters: nil,
            initialCountry: "NL",
            prefillAddress: nil,
            supportedCountryCodes: nil,
            secondaryScreenPresenter: presenter,
            completionHandler: { _ in }
        )
        return SecuredViewController(
            child: AddressInputFormViewController(viewModel: viewModel),
            style: FormComponentStyle()
        )
    }

    private func scrollView(in view: UIView) -> UIScrollView? {
        (view as? UIScrollView) ?? view.subviews.lazy.compactMap { scrollView(in: $0) }.first
    }

    private final class SecondaryScreenRouterStub: DropInSecondaryScreenRouting {
        var childRouter: Router? {
            nil
        }

        let rootViewController = UIViewController()
    }

    private final class SecondaryScreenComponentMock: PaymentComponentMock, SecondaryScreenPresentingComponent {
        let presenter: RoutablePresenter

        init(defaultPresenter: ViewControllerPresenter) {
            presenter = RoutablePresenter(default: defaultPresenter)
            super.init(paymentMethod: PaymentMethodMock(type: .payPal, name: "PayPal"))
        }
    }
}
