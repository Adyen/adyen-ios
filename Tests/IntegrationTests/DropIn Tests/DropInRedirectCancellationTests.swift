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

/// Covers closing the web page of a redirect through the whole drop in, from the in app browser up to the merchant.
@MainActor
final class DropInRedirectCancellationTests: XCTestCase {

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

    // MARK: - Tests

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

    // MARK: - Helpers

    /// The drop in holds its delegate weakly, so it is kept alive by the environment.
    private struct Environment {
        let dropInComponent: DropInComponent
        let dropInComponentDelegate: DropInComponentDelegateMock
    }

    private func makeSUT() -> Environment {
        let paymentMethods = [
            PaymentMethodMock(type: PaymentMethodType(rawValue: "firstPaymentMethod"), name: "First"),
            PaymentMethodMock(type: PaymentMethodType(rawValue: "secondPaymentMethod"), name: "Second")
        ]

        let dropInComponent = DropInComponent(
            paymentMethods: PaymentMethodsModel(regular: paymentMethods, stored: []),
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
