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

    /// A standalone component opens a secondary screen, like a picker: it shows modally
    /// in its own navigation bar with a close button, since the component knows nothing else.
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

    /// The shopper taps the close button: the whole sheet goes away.
    @Test
    func closeButton_whenTapped_shouldDismissTheSheet() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        sut.presentViewController(screen, animated: false)
        await waitUntil { source.presentedViewController != nil }
        let closeButton = try #require(screen.navigationItem.leftBarButtonItem)

        // When
        // Simulate the tap on the close button through the responder chain.
        try UIApplication.shared.sendAction(#require(closeButton.action), to: closeButton.target, from: nil, for: nil)

        // Then
        await waitUntil { source.presentedViewController == nil }
    }

    /// The screen inside the sheet asks to be closed, like a picker reporting a selection:
    /// the whole sheet is dismissed.
    @Test
    func dismissViewController_withTheSheetsFirstScreen_shouldDismissTheSheet() async {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        sut.presentViewController(screen, animated: false)
        await waitUntil { source.presentedViewController != nil }

        // When
        sut.dismissViewController(screen, animated: false)

        // Then
        await waitUntil { source.presentedViewController == nil }
    }

    /// The shopper drilled one level deeper inside the sheet, like into a search result:
    /// closing that inner screen must not tear down the sheet it lives in.
    @Test
    func dismissViewController_withAScreenPushedInsideTheSheet_shouldKeepTheSheet() async throws {
        // Given
        let (sut, source, window) = makeSUT()
        defer { close(window) }
        let screen = UIViewController()
        sut.presentViewController(screen, animated: false)
        await waitUntil { source.presentedViewController != nil }
        let sheet = try #require(source.presentedViewController as? UINavigationController)
        let pushedScreen = UIViewController()
        sheet.pushViewController(pushedScreen, animated: false)

        // When
        sut.dismissViewController(pushedScreen, animated: false)

        // Then
        // The sheet is still up with its two screens.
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
        await waitUntil { source.presentedViewController === plainSheet }

        // When
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(source.presentedViewController === plainSheet)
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
        source: UIViewController,
        window: UIWindow
    ) {
        let source = UIViewController()
        let window = show(source)
        let sut = ModalSecondaryScreenPresenter(source: source)
        return (sut, source, window)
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
}
