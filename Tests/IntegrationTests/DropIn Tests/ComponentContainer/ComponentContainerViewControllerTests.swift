//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
import Combine
@_spi(AdyenInternal) @testable import AdyenUI
import Testing
import UIKit

@MainActor
struct ComponentContainerViewControllerTests {

    // MARK: - Tests

    /// The container forwards disappearance to its view model, distinguishing it from permanently leaving the screen.
    @Test
    func viewDidDisappear_shouldForwardToViewModel() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()

        // When
        // Trigger disappearance without a pop or dismissal; the argument only indicates whether the transition is animated.
        sut.viewDidDisappear(true)

        // Then
        // Forward the lifecycle event once with isLeavingScreen false so the view model can avoid cancelling the payment.
        #expect(viewModelMock.viewDidDisappearCallsCount == 1)
        #expect(viewModelMock.viewDidDisappearReceivedIsLeavingScreen == false)
    }

    @Test("Pushing an action on top hides the container without leaving it, so the view model must not be notified.")
    func viewDidDisappear_whenCoveredByAPushedViewController_shouldNotForwardToViewModel() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = UINavigationController(rootViewController: sut)
        let window = show(navigationController)
        defer { close(window) }
        await waitUntil { sut.view.window != nil }
        let pushedViewController = UIViewController()

        // When
        navigationController.pushViewController(pushedViewController, animated: true)

        // Then
        await waitUntil { pushedViewController.viewIfLoaded?.window != nil && sut.view.window == nil }
        #expect(viewModelMock.viewDidDisappearCallsCount == 0)
    }

    @Test
    func viewDidDisappear_whenPoppedFromTheNavigationStack_shouldReportLeavingScreen() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = UINavigationController()
        navigationController.setViewControllers([UIViewController(), sut], animated: false)
        let window = show(navigationController)
        defer { close(window) }
        await waitUntil { sut.view.window != nil }

        // When
        navigationController.popViewController(animated: false)

        // Then
        await waitUntil { viewModelMock.viewDidDisappearCallsCount > 0 }
        #expect(viewModelMock.viewDidDisappearReceivedIsLeavingScreen == true)
    }

    @Test("Dismissing the sheet the container is shown in, for example by swiping it down, reports leaving the screen.")
    func viewDidDisappear_whenItsNavigationControllerIsDismissed_shouldReportLeavingScreen() async throws {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = UINavigationController(rootViewController: sut)
        let window = show(UIViewController())
        defer { close(window) }
        let presenter = try #require(window.rootViewController)
        await withCheckedContinuation { continuation in
            presenter.present(navigationController, animated: false) {
                continuation.resume()
            }
        }

        // When
        await withCheckedContinuation { continuation in
            presenter.dismiss(animated: false) {
                continuation.resume()
            }
        }

        // Then
        await waitUntil { viewModelMock.viewDidDisappearCallsCount > 0 }
        #expect(viewModelMock.viewDidDisappearReceivedIsLeavingScreen == true)
    }

    @Test
    func componentView_shouldMatchViewModelComponentViewController() async {
        // Given
        let (sut, _, expectedComponentViewController) = await makeSUT()

        // When
        let receivedComponentViewController = sut.componentViewController

        // Then
        #expect(expectedComponentViewController === receivedComponentViewController)
    }

    @Test("Verify component is added to the container")
    func viewDidLoad_shouldSetComponentViewControllerAsChild() async throws {
        // Given
        let (sut, _, componentViewControllerMock) = await makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.children.count == 1)

        let childViewController = try #require(sut.children.first)
        #expect(childViewController === componentViewControllerMock)
    }

    @Test
    func navigationItem() async {
        // Given
        let (sut, _, componentViewControllerMock) = await makeSUT()
        let expectedNavigationItemTitle = componentViewControllerMock.title

        // When
        sut.loadViewIfNeeded()
        let receivedNavigationItemTitle = sut.navigationItem.title

        // Then
        #expect(expectedNavigationItemTitle == receivedNavigationItemTitle)
        #expect(sut.navigationItem.largeTitleDisplayMode == .always)
    }

    @Test("A component showing its title inline keeps it inline in the container.")
    func navigationItem_givenComponentWithInlineTitle_shouldKeepTheTitleInline() async {
        // Given
        let (sut, _, componentViewControllerMock) = await makeSUT()
        componentViewControllerMock.navigationItem.largeTitleDisplayMode = .never

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.largeTitleDisplayMode == .never)
    }

    @Test("The navigation bar shows the container's item, so the container adopts the component's search controller.")
    func navigationItem_givenComponentWithSearchController_shouldAdoptIt() async {
        // Given
        let (sut, _, componentViewControllerMock) = await makeSUT()
        let searchController = UISearchController(searchResultsController: nil)
        let componentNavigationItem = componentViewControllerMock.navigationItem
        componentNavigationItem.searchController = searchController
        componentNavigationItem.preferredSearchBarPlacement = .stacked
        componentNavigationItem.hidesSearchBarWhenScrolling = false
        #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                componentNavigationItem.searchBarPlacementAllowsToolbarIntegration = false
            }
        #endif

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.searchController === searchController)
        #expect(sut.navigationItem.preferredSearchBarPlacement == .stacked)
        #expect(!sut.navigationItem.hidesSearchBarWhenScrolling)
        #expect(sut.definesPresentationContext)
        #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                #expect(!sut.navigationItem.searchBarPlacementAllowsToolbarIntegration)
            }
        #endif
    }

    @Test
    func navigationItem_givenComponentWithoutSearchController_shouldNotShowASearchBar() async {
        // Given
        let (sut, _, _) = await makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.searchController == nil)
        #expect(!sut.definesPresentationContext)
    }

    @Test("The component's bar appearance is adopted too, for example a solid background behind its search bar.")
    func navigationItem_shouldAdoptTheBarAppearanceOfTheComponent() async {
        // Given
        let (sut, _, componentViewControllerMock) = await makeSUT()
        let standardAppearance = UINavigationBarAppearance()
        standardAppearance.backgroundColor = .magenta
        let scrollEdgeAppearance = UINavigationBarAppearance()
        scrollEdgeAppearance.backgroundColor = .cyan
        componentViewControllerMock.navigationItem.standardAppearance = standardAppearance
        componentViewControllerMock.navigationItem.scrollEdgeAppearance = scrollEdgeAppearance

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.standardAppearance?.backgroundColor == .magenta)
        #expect(sut.navigationItem.scrollEdgeAppearance?.backgroundColor == .cyan)
    }

    @Test("The injected theme is applied to the container.")
    func viewDidLoad_shouldApplyTheTheme() async {
        // Given
        let theme = CheckoutTheme(colors: CheckoutColors(background: .magenta))
        let (sut, _, _) = await makeSUT(theme: theme)

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.view.backgroundColor == theme.colors.background)
    }

    @Test("A sheet with the container as its root cannot be swiped away, so a submitted payment is never dismissed.")
    func init_shouldPreventTheInteractiveDismissal() async {
        // When
        let (sut, _, _) = await makeSUT()

        // Then
        #expect(sut.isModalInPresentation)
    }

    @Test("The container keeps the system back button, so swiping back works while no payment is in progress.")
    func navigationItem_shouldKeepTheSystemBackButton() async {
        // Given
        let (sut, _, _) = await makeSUT()

        // When
        let navigationController = makeNavigationController(pushing: sut)

        // Then
        #expect(sut.navigationItem.leftBarButtonItem == nil)
        #expect(!sut.navigationItem.hidesBackButton)
        #expect(navigationController.navigationBar.isUserInteractionEnabled)
        #expect(navigationController.interactivePopGestureRecognizer?.isEnabled == true)
    }

    @Test("As the root of the drop in, the container has no back button, so it gets the system Cancel button.")
    func navigationItem_givenDropInRoot_shouldShowTheCancelButton() async {
        // Given
        let (sut, _, _) = await makeSUT(isDropInRoot: true)

        // When
        let navigationController = UINavigationController(rootViewController: sut)
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.leftBarButtonItem === sut.cancelButtonItem)
        #expect(sut.cancelButtonItem.isEnabled)
        #expect(navigationController.navigationBar.isUserInteractionEnabled)
    }

    @Test("A submitted payment cannot be cancelled, so the Cancel button is disabled until it ends.")
    func paymentInProgress_givenDropInRoot_shouldDisableTheCancelButton() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT(isDropInRoot: true)
        _ = UINavigationController(rootViewController: sut)
        sut.loadViewIfNeeded()

        // When
        viewModelMock.paymentInProgressSubject.send(true)

        // Then
        #expect(!sut.cancelButtonItem.isEnabled)

        // When
        viewModelMock.paymentInProgressSubject.send(false)

        // Then
        #expect(sut.cancelButtonItem.isEnabled)
    }

    @Test("A submitted payment cannot be cancelled, so the shopper cannot navigate away from it.")
    func paymentInProgress_shouldLockTheNavigation() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = makeNavigationController(pushing: sut)

        // When
        viewModelMock.paymentInProgressSubject.send(true)

        // Then
        #expect(!navigationController.navigationBar.isUserInteractionEnabled)
        #expect(navigationController.interactivePopGestureRecognizer?.isEnabled == false)
    }

    @Test
    func paymentInProgress_whenEnded_shouldUnlockTheNavigation() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = makeNavigationController(pushing: sut)
        viewModelMock.paymentInProgressSubject.send(true)

        // When
        viewModelMock.paymentInProgressSubject.send(false)

        // Then
        #expect(navigationController.navigationBar.isUserInteractionEnabled)
        #expect(navigationController.interactivePopGestureRecognizer?.isEnabled == true)
    }

    #if compiler(>=6.2)
        @Test("From iOS 26 swiping anywhere in the content pops too, so that gesture is locked as well.")
        func paymentInProgress_shouldLockTheContentPopGesture() async throws {
            guard #available(iOS 26.0, *) else { return }

            // Given
            let (sut, viewModelMock, _) = await makeSUT()
            let navigationController = makeNavigationController(pushing: sut)
            let contentPopGestureRecognizer = try #require(navigationController.interactiveContentPopGestureRecognizer)

            // When
            viewModelMock.paymentInProgressSubject.send(true)

            // Then
            #expect(!contentPopGestureRecognizer.isEnabled)

            // When
            viewModelMock.paymentInProgressSubject.send(false)

            // Then
            #expect(contentPopGestureRecognizer.isEnabled)
        }
    #endif

    @Test("A screen pushed during the payment, such as an action, gets an interactive bar and keeps its own pop gesture state.")
    func pushingAScreen_whilePaymentInProgress_shouldHandOverTheNavigation() async {
        // Given
        let (sut, viewModelMock, _) = await makeSUT()
        let navigationController = makeNavigationController(pushing: sut)
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = navigationController
        window.isHidden = false
        window.layoutIfNeeded()
        viewModelMock.paymentInProgressSubject.send(true)

        // When
        navigationController.pushViewController(PopGestureLockingViewController(), animated: false)
        navigationController.view.layoutIfNeeded()

        // Then
        #expect(navigationController.navigationBar.isUserInteractionEnabled)
        #expect(navigationController.interactivePopGestureRecognizer?.isEnabled == false)

        // When
        viewModelMock.paymentInProgressSubject.send(false)

        // Then
        #expect(navigationController.interactivePopGestureRecognizer?.isEnabled == false)
        window.isHidden = true
    }

    // MARK: - Mocks

    private class ComponentContainerViewModelProtocolMock: ComponentContainerViewModelProtocol {
        var componentViewController: UIViewController = .init()
        var theme: CheckoutTheme = .init()
        var isDropInRoot = false
        let paymentInProgressSubject = CurrentValueSubject<Bool, Never>(false)
        var paymentInProgressPublisher: AnyPublisher<Bool, Never> {
            paymentInProgressSubject.eraseToAnyPublisher()
        }

        var viewDidDisappearCallsCount = 0
        var viewDidDisappearReceivedIsLeavingScreen: Bool?

        func viewDidDisappear(isLeavingScreen: Bool) {
            viewDidDisappearCallsCount += 1
            viewDidDisappearReceivedIsLeavingScreen = isLeavingScreen
        }

        var cancelDropInCallsCount = 0

        func cancelDropIn() {
            cancelDropInCallsCount += 1
        }
    }

    private final class PopGestureLockingViewController: UIViewController {
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        }
    }

    // MARK: - Helper

    private func makeSUT(theme: CheckoutTheme = CheckoutTheme(), isDropInRoot: Bool = false) async -> (
        sut: ComponentContainerViewController,
        viewModelMock: ComponentContainerViewModelProtocolMock,
        componentViewControllerMock: UIViewController
    ) {
        let viewModelMock = ComponentContainerViewModelProtocolMock()
        viewModelMock.theme = theme
        viewModelMock.isDropInRoot = isDropInRoot
        let componentViewControllerMock = UIViewController()
        componentViewControllerMock.title = "Payment Component"
        viewModelMock.componentViewController = componentViewControllerMock

        let sut = ComponentContainerViewController(viewModel: viewModelMock)

        return (sut, viewModelMock, componentViewControllerMock)
    }

    /// Removes the test's window so the next test starts with a clean screen.
    private func close(_ window: UIWindow) {
        window.rootViewController?.dismiss(animated: false)
        window.isHidden = true
        window.rootViewController = nil
    }

    private func show(_ viewController: UIViewController) -> UIWindow {
        let windowScene = UIApplication.shared.connectedScenes.first { $0 is UIWindowScene } as? UIWindowScene
        let window = windowScene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        return window
    }

    private func waitUntil(timeout: TimeInterval = 3, _ condition: () -> Bool) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline {
            try? await Task.sleep(nanoseconds: 10000000)
        }
        #expect(condition())
    }

    private func makeNavigationController(pushing sut: ComponentContainerViewController) -> UINavigationController {
        let navigationController = UINavigationController(rootViewController: UIViewController())
        navigationController.loadViewIfNeeded()
        navigationController.pushViewController(sut, animated: false)
        sut.loadViewIfNeeded()
        return navigationController
    }
}
