//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import Testing
import UIKit

@MainActor
struct RoutablePresenterTests {

    /// Before anyone routes the component, its presenter opens and closes secondary screens itself,
    /// the way a standalone component presents them modally.
    @Test
    func presenter_whenNotRouted_shouldUseDefaultPresenter() {
        // Given
        let (sut, defaultPresenter, _) = makeSUT()
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(defaultPresenter.presentedViewController === screen)
        #expect(defaultPresenter.dismissedViewController === screen)
    }

    /// Once Drop-in's router takes over, every later open and close goes to the router
    /// and the modal fallback presenter is never used.
    @Test
    func presenter_whenRouted_shouldForwardOnlyToTheNewPresenter() {
        // Given
        let (sut, defaultPresenter, routerPresenter) = makeSUT()
        sut.route(through: routerPresenter)
        let screen = UIViewController()

        // When
        sut.presentViewController(screen, animated: false)
        sut.dismissViewController(screen, animated: false)

        // Then
        #expect(routerPresenter.presentedViewController === screen)
        #expect(routerPresenter.dismissedViewController === screen)
        #expect(defaultPresenter.presentedViewController == nil)
        #expect(defaultPresenter.dismissedViewController == nil)
    }

    // MARK: - Helper

    private func makeSUT() -> (
        sut: RoutablePresenter,
        defaultPresenter: PresenterSpy,
        routerPresenter: PresenterSpy
    ) {
        let defaultPresenter = PresenterSpy()
        let routerPresenter = PresenterSpy()
        let sut = RoutablePresenter(default: defaultPresenter)
        return (sut, defaultPresenter, routerPresenter)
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
