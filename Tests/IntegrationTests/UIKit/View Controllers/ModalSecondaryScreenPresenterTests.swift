//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import Testing
import UIKit

@MainActor
struct ModalSecondaryScreenPresenterTests {

    /// A component used on its own, outside Drop-in, opens a secondary screen like a picker.
    /// The screen opens in a sheet with its own navigation bar and a close button, so the shopper can close it.
    @Test
    func present_shouldShowTheScreenInASheetWithACloseButton() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)

        // Then
        await waitUntil { source.presentedViewController != nil }
        let sheet = try #require(source.presentedViewController as? UINavigationController)
        #expect(sheet.viewControllers.first === screen)
        #expect(screen.navigationItem.leftBarButtonItem != nil)
    }

    /// The shopper taps the close button, and the whole sheet starts closing.
    @Test
    func closeButton_whenTapped_shouldDismissTheSheet() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        let sheet = try await presentSheet(screen, with: sut, from: source)
        let closeButton = try #require(screen.navigationItem.leftBarButtonItem)

        // When
        // Simulate the tap on the close button through the responder chain.
        try UIApplication.shared.sendAction(#require(closeButton.action), to: closeButton.target, from: nil, for: nil)

        // Then
        // The sheet starts closing.
        #expect(sheet.isBeingDismissed)
    }

    /// The screen inside the sheet asks to be closed, like a picker reporting a selection:
    /// the whole sheet is dismissed.
    @Test
    func dismissViewController_withTheSheetsFirstScreen_shouldDismissTheSheet() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        let sheet = try await presentSheet(screen, with: sut, from: source)

        // When
        sut.dismissViewController(screen, animated: false)

        // Then
        // The payment form below is asked once to close the sheet, and the sheet starts closing.
        #expect(source.dismissCallsCount == 1)
        #expect(sheet.isBeingDismissed)
    }

    /// The shopper drilled one level deeper inside the sheet, like into a search result:
    /// closing that inner screen must not tear down the sheet it lives in.
    @Test
    func dismissViewController_withAScreenPushedInsideTheSheet_shouldKeepTheSheet() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        let sheet = try #require(await presentSheet(screen, with: sut, from: source) as? UINavigationController)
        let pushedScreen = UIViewController()
        sheet.pushViewController(pushedScreen, animated: false)

        // When
        sut.dismissViewController(pushedScreen, animated: false)

        // Then
        // The sheet is still up with its two screens.
        #expect(source.dismissCallsCount == 0)
        #expect(source.presentedViewController === sheet)
        #expect(sheet.viewControllers.count == 2)
    }

    /// A screen that was presented some other way, without the presenter's closable wrapper,
    /// is not the presenter's to close.
    @Test
    func dismissViewController_withAScreenInAPlainSheet_shouldDoNothing() async {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        let plainSheet = UINavigationController(rootViewController: screen)
        source.present(plainSheet, animated: false)
        await waitForTransitionToEnd(of: plainSheet)

        // When
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(source.presentedViewController === plainSheet)
        #expect(source.dismissCallsCount == 0)
    }

    /// The shopper closes the sheet, and while it is still sliding away the screen inside asks to close too,
    /// like a picker reporting a selection at the same moment. The sheet is asked to close only once.
    @Test
    func dismissViewController_whileTheSheetIsAlreadyClosing_shouldNotCloseItAgain() async throws {
        // Given
        // The payment form counts how often it is asked to close the sheet it shows.
        let (sut, paymentForm, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        let sheet = try await presentSheet(screen, with: sut, from: paymentForm)

        // When
        // The shopper closes the sheet, and the screen inside asks to close while the sheet is still sliding away.
        paymentForm.dismiss(animated: true)
        #expect(sheet.isBeingDismissed)
        sut.dismissViewController(screen, animated: false)

        // Then
        // Only the shopper's close reached the payment form; the presenter did not ask again.
        #expect(paymentForm.dismissCallsCount == 1)
    }

    /// The component builds its presenter before its own screen exists, so the source can
    /// still be gone when a screen is opened: nothing is shown and nothing crashes.
    @Test
    func present_whenTheSourceIsGone_shouldShowNothing() {
        // Given
        // A window only so a stray presentation would have somewhere to go.
        let window = show(UIViewController())
        defer { close(window) }
        let sut = ModalSecondaryScreenPresenter(source: { nil })
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)

        // Then
        #expect(window.rootViewController?.presentedViewController == nil)
    }

    // MARK: - Helper

    private func makeSUT() -> (
        sut: ModalSecondaryScreenPresenter,
        source: DismissCountingViewController,
        window: UIWindow
    ) {
        let source = DismissCountingViewController()
        let window = show(source)
        let sut = ModalSecondaryScreenPresenter(source: source)
        return (sut, source, window)
    }

    /// Opens the screen through the presenter and waits until its sheet has finished sliding in,
    /// so the test acts on a sheet the shopper can actually see.
    private func presentSheet(
        _ screen: UIViewController,
        with sut: ModalSecondaryScreenPresenter,
        from source: UIViewController
    ) async throws -> UIViewController {
        sut.presentViewController(screen, animated: false)
        let sheet = try #require(source.presentedViewController)
        await waitForTransitionToEnd(of: sheet)
        return sheet
    }

    /// UIKit opens a sheet in a transition even when it isn't animated.
    /// Closing a sheet before that transition ends is unreliable, so tests wait for it to finish.
    private func waitForTransitionToEnd(of viewController: UIViewController) async {
        guard let coordinator = viewController.transitionCoordinator else { return }
        await withCheckedContinuation { continuation in
            let isQueued = coordinator.animate(alongsideTransition: nil) { _ in continuation.resume() }
            if !isQueued { continuation.resume() }
        }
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

    /// Counts the requests to close the screen it presents.
    private final class DismissCountingViewController: UIViewController {
        private(set) var dismissCallsCount = 0

        override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
            dismissCallsCount += 1
            super.dismiss(animated: flag, completion: completion)
        }
    }
}
