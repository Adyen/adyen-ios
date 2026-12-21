//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
@testable import AdyenUI
import SafariServices
import XCTest

/// Covers the shopper closing the drop in through the whole drop in, from the screen it is closed on up to the merchant.
@MainActor
final class DropInCancellationTests: XCTestCase {

    override func setUp(completion: @escaping (Error?) -> Void) {
        UIApplication.shared.adyen.mainKeyWindow?.rootViewController?.dismiss(animated: false) {
            super.setUp(completion: completion)
        }
    }

    override func tearDown(completion: @escaping (Error?) -> Void) {
        UIApplication.shared.adyen.mainKeyWindow?.rootViewController?.dismiss(animated: false) {
            super.tearDown(completion: completion)
        }
    }

    // MARK: - Redirect Tests

    func test_redirect_whenTheWebPageIsClosedWithItsCancelButton_shouldDismissTheDropInAndThenReportTheCancellation() throws {
        // Given
        let environment = makeSUT()
        let safariViewController = try presentWebPage(in: environment)

        // When
        dismiss(safariViewController)
        tapCancel(on: safariViewController)

        // Then
        assertCancellationIsReportedOnceTheDropInIsDismissed(environment)
    }

    func test_redirect_whenTheWebPageIsSwipedDown_shouldDismissTheDropInAndThenReportTheCancellation() throws {
        // Given
        let environment = makeSUT()
        let safariViewController = try presentWebPage(in: environment)
        let presentationController = try XCTUnwrap(safariViewController.presentationController)

        // When
        dismiss(safariViewController)
        presentationController.delegate?.presentationControllerDidDismiss?(presentationController)

        // Then
        assertCancellationIsReportedOnceTheDropInIsDismissed(environment)
    }

    func test_redirect_whenTheWebPageReportsItsDismissalTwice_shouldOnlyNotifyTheMerchantOnce() throws {
        // Given
        let environment = makeSUT()
        let safariViewController = try presentWebPage(in: environment)
        let presentationController = try XCTUnwrap(safariViewController.presentationController)

        // When
        dismiss(safariViewController)
        tapCancel(on: safariViewController)
        presentationController.delegate?.presentationControllerDidDismiss?(presentationController)

        // Then
        assertCancellationIsReportedOnceTheDropInIsDismissed(environment)
    }

    // MARK: - Preselected Payment Method Tests

    func test_preselectedPaymentMethod_whenCancelled_shouldDismissTheDropInAndThenReportTheCancellation() throws {
        // Given
        let environment = makeSUT(storedPaymentMethods: [makeStoredPaymentMethod()])
        let preselectedPaymentMethod = try presentPreselectedPaymentMethod(in: environment)

        // When
        try cancelButtonItem(of: preselectedPaymentMethod).tap()

        // Then
        assertCancellationIsReportedOnceTheDropInIsDismissed(environment)
    }

    // MARK: - Payment Method List Tests

    func test_paymentMethodList_whenCancelledOnTopOfThePreselectedPaymentMethod_shouldDismissTheDropInAndThenReportTheCancellation() throws {
        // Given
        let environment = makeSUT(storedPaymentMethods: [makeStoredPaymentMethod()])
        let paymentMethodList = try presentPaymentMethodList(in: environment)

        // When
        try XCTUnwrap(paymentMethodList.navigationItem.leftBarButtonItem).tap()

        // Then
        assertCancellationIsReportedOnceTheDropInIsDismissed(environment)
    }

    func test_paymentMethodList_whenCancelledOnTopOfThePreselectedPaymentMethod_shouldShowAScreenPresentedFromTheCancellation() throws {
        // Given
        let environment = makeSUT(storedPaymentMethods: [makeStoredPaymentMethod()])
        let paymentMethodList = try presentPaymentMethodList(in: environment)
        let presenter = try XCTUnwrap(environment.dropInComponent.viewController.presentingViewController)
        let alertController = UIAlertController(title: "Error", message: nil, preferredStyle: .alert)
        environment.dropInComponentDelegate.didFailWithFromClosure = { _, _ in
            presenter.present(alertController, animated: false)
        }

        // When
        try XCTUnwrap(paymentMethodList.navigationItem.leftBarButtonItem).tap()

        // Then
        wait(
            until: { presenter.presentedViewController === alertController },
            timeout: 10,
            retryInterval: .milliseconds(100),
            message: "The screen presented from the cancellation should be shown"
        )
    }

    // MARK: - Helpers

    /// The drop in holds its delegate weakly, so it is kept alive by the environment.
    private struct Environment {
        let dropInComponent: DropInComponent
        let dropInComponentDelegate: DropInComponentDelegateMock
    }

    private func makeSUT(storedPaymentMethods: [StoredPaymentMethodMock] = []) -> Environment {
        let paymentMethods = [
            PaymentMethodMock(type: PaymentMethodType(rawValue: "firstPaymentMethod"), name: "First"),
            PaymentMethodMock(type: PaymentMethodType(rawValue: "secondPaymentMethod"), name: "Second")
        ]

        let dropInComponent = DropInComponent(
            paymentMethods: PaymentMethodsModel(regular: paymentMethods, stored: storedPaymentMethods),
            context: Dummy.context,
            paymentComponentProvider: DropInPaymentComponentProvider(
                isAvailable: { _ in true },
                build: { PaymentComponentMock(paymentMethod: $0) }
            )
        )

        let dropInComponentDelegate = DropInComponentDelegateMock()
        dropInComponent.delegate = dropInComponentDelegate

        return Environment(dropInComponent: dropInComponent, dropInComponentDelegate: dropInComponentDelegate)
    }

    private func makeStoredPaymentMethod() -> StoredPaymentMethodMock {
        StoredPaymentMethodMock(
            identifier: "storedPaymentMethod",
            supportedShopperInteractions: [.shopperPresent],
            type: PaymentMethodType(rawValue: "storedPaymentMethod"),
            name: "Stored"
        )
    }

    /// Presents a drop in that starts on its preselected payment method.
    private func presentPreselectedPaymentMethod(in environment: Environment) throws -> PreselectedPaymentMethodViewController {
        let dropInViewController = environment.dropInComponent.viewController
        presentOnRoot(dropInViewController)

        let navigationController = try XCTUnwrap(dropInViewController as? UINavigationController)
        return try XCTUnwrap(navigationController.topViewController as? PreselectedPaymentMethodViewController)
    }

    /// The preselected payment method is a hosting controller, whose bar button items are only found in item groups once it is on screen.
    private func cancelButtonItem(of viewController: UIViewController) throws -> UIBarButtonItem {
        let navigationItem = viewController.navigationItem
        return try XCTUnwrap(navigationItem.leftBarButtonItem ?? navigationItem.leadingItemGroups.first?.barButtonItems.first)
    }

    /// Presents a drop in that starts on its preselected payment method, and opens the payment method list on top of it.
    private func presentPaymentMethodList(in environment: Environment) throws -> PaymentMethodListViewController {
        let preselectedPaymentMethod = try presentPreselectedPaymentMethod(in: environment)
        preselectedPaymentMethod.viewModel.showAllPaymentMethods()

        wait(
            until: { preselectedPaymentMethod.presentedViewController?.isBeingPresented == false },
            timeout: 10,
            retryInterval: .milliseconds(100),
            message: "The payment method list should be presented"
        )

        let listNavigationController = try XCTUnwrap(preselectedPaymentMethod.presentedViewController as? UINavigationController)
        return try XCTUnwrap(listNavigationController.topViewController as? PaymentMethodListViewController)
    }

    /// Presents the drop in, submits a payment and handles the redirect action it results in.
    private func presentWebPage(in environment: Environment) throws -> SFSafariViewController {
        let dropInComponent = environment.dropInComponent
        presentOnRoot(dropInComponent.viewController)

        let paymentMethod = PaymentMethodMock(type: PaymentMethodType(rawValue: "firstPaymentMethod"), name: "First")
        let data = PaymentComponentData(paymentMethodDetails: GenericPaymentDetails(type: paymentMethod.type), order: nil)
        dropInComponent.dropInFlowManager.submit(data, from: PaymentComponentMock(paymentMethod: paymentMethod))

        let url = try XCTUnwrap(URL(string: "https://www.adyen.com"))
        dropInComponent.handle(.redirect(RedirectAction(url: url, paymentData: "payment_data")))

        return try waitUntilTopPresenter(isOfType: SFSafariViewController.self)
    }

    /// The web page is already gone by the time it reports that the shopper closed it.
    private func dismiss(_ safariViewController: SFSafariViewController) {
        let dismissExpectation = expectation(description: "Expect the web page to be dismissed")
        safariViewController.dismiss(animated: false) {
            dismissExpectation.fulfill()
        }
        wait(for: [dismissExpectation], timeout: 10)
    }

    /// The in app browser reports its Cancel button through `safariViewControllerDidFinish`,
    /// and only treats it as a cancellation when no external app was opened.
    private func tapCancel(on safariViewController: SFSafariViewController) {
        AdyenDependencyValues.runTestWithValues {
            $0.openAppDetector = MockOpenExternalAppDetector(didOpenExternalApp: false)
        } perform: {
            safariViewController.delegate?.safariViewControllerDidFinish?(safariViewController)
        }
    }

    /// The merchant reacts to the cancellation, for example by presenting a screen,
    /// so it must not be notified while the drop in is still being dismissed.
    private func assertCancellationIsReportedOnceTheDropInIsDismissed(
        _ environment: Environment,
        file: StaticString = #file,
        line: UInt = #line
    ) {
        let delegate = environment.dropInComponentDelegate
        XCTAssertEqual(delegate.didFailWithFromCallsCount, 0, "The dismissal is still in progress", file: file, line: line)

        wait(
            until: { environment.dropInComponent.viewController.presentingViewController == nil },
            timeout: 10,
            retryInterval: .milliseconds(100),
            message: "The drop in should be dismissed"
        )

        XCTAssertEqual(delegate.didFailWithFromCallsCount, 1, file: file, line: line)
        XCTAssertEqual(delegate.didFailWithFromReceivedArguments?.error as? ComponentError, .cancelled, file: file, line: line)
        // A cancellation is reported for the drop in as a whole, never as a failure of the action.
        XCTAssertEqual(delegate.didFailActionWithFromInCallsCount, 0, file: file, line: line)
    }
}
