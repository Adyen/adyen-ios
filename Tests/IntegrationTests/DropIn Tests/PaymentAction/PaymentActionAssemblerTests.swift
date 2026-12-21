//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import SafariServices
import Testing
import UIKit

@MainActor
struct PaymentActionAssemblerTests {

    // MARK: - Tests

    @Test("Action components that do not manage their own navigation are hosted in a container that adds a done button.")
    func resolvePaymentActionRouter_givenAPlainViewController_shouldHostItInAPaymentActionViewController() throws {
        // Given
        let sut = PaymentActionAssembler(theme: CheckoutTheme())
        let actionViewController = UIViewController()

        // When
        let router = sut.resolvePaymentActionRouter(
            for: actionViewController,
            listener: PaymentActionRouterListenerMock(),
            onDismiss: {}
        )

        // Then
        let hostViewController = try #require(router.rootViewController as? PaymentActionViewController)
        #expect(hostViewController.actionViewController === actionViewController)
    }

    @Test("A web view is used as is, to avoid embedding it inside another view.")
    func resolvePaymentActionRouter_givenASafariViewController_shouldUseItAsTheRoot() throws {
        // Given
        let sut = PaymentActionAssembler(theme: CheckoutTheme())
        let actionViewController = try SFSafariViewController(url: #require(URL(string: "https://adyen.com")))

        // When
        let router = sut.resolvePaymentActionRouter(
            for: actionViewController,
            listener: PaymentActionRouterListenerMock(),
            onDismiss: {}
        )

        // Then
        #expect(router.rootViewController === actionViewController)
    }

    @Test("Action components that manage their own navigation are used as is.")
    func resolvePaymentActionRouter_givenANavigationController_shouldUseItAsTheRoot() {
        // Given
        let sut = PaymentActionAssembler(theme: CheckoutTheme())
        let actionViewController = UINavigationController(rootViewController: UIViewController())

        // When
        let router = sut.resolvePaymentActionRouter(
            for: actionViewController,
            listener: PaymentActionRouterListenerMock(),
            onDismiss: {}
        )

        // Then
        #expect(router.rootViewController === actionViewController)
    }

    @Test("Dismissing the hosted action routes through the view model to the router, and notifies the listener.")
    func resolvePaymentActionRouter_whenTheHostedActionIsDismissed_shouldNotifyTheListenerAndCallOnDismiss() throws {
        // Given
        let sut = PaymentActionAssembler(theme: CheckoutTheme())
        let listenerMock = PaymentActionRouterListenerMock()
        var onDismissCallsCount = 0

        var receivedCompletion: (() -> Void)?
        listenerMock.didDismissPaymentActionCompletionClosure = { receivedCompletion = $0 }

        let router = sut.resolvePaymentActionRouter(
            for: UIViewController(),
            listener: listenerMock,
            onDismiss: { onDismissCallsCount += 1 }
        )

        let hostViewController = try #require(router.rootViewController as? PaymentActionViewController)
        hostViewController.loadViewIfNeeded()

        // When
        let cancelButton = try #require(hostViewController.navigationItem.leftBarButtonItem)
        _ = try hostViewController.perform(#require(cancelButton.action), with: cancelButton)

        // Then
        // The merchant is only informed once the drop in has been dismissed.
        #expect(listenerMock.didDismissPaymentActionCompletionCallsCount == 1)
        #expect(onDismissCallsCount == 0)

        receivedCompletion?()
        #expect(onDismissCallsCount == 1)
    }
}
