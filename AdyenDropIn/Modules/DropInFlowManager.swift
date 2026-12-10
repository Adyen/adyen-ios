//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import Combine
import Foundation
import UIKit

// sourcery:AutoMockable
@MainActor
internal protocol DropInDismissing: AnyObject {
    func dismissDropIn(completion: (() -> Void)?)
}

/// The root router of the drop in, on which the flow manager presents actions and which it dismisses.
// sourcery:AutoMockable
@MainActor
internal protocol DropInFlowRouting: PaymentActionPresenting, DropInDismissing {}

@MainActor
internal protocol DropInFlowManaging: AnyObject {
    var dropInFlowRouter: DropInFlowRouting? { get set }
    /// Submits the payment, presenting the action returned by the payment session, if any, on the root router.
    func submit(_ data: PaymentComponentData, from component: PaymentComponent)
    /// Handles the action returned by the payment session for the pending submission.
    func receive(action: Action)
    func fail(with error: Error, from component: PaymentComponent)
    /// The shopper left the payment method before its submission completed, so a late action is ignored.
    func discardPendingSubmission()
    /// Ends the payment of a drop in that the shopper is closing, and notifies the merchant of the cancellation
    /// when `dismiss` completes, instead of while the drop in is still being dismissed.
    /// A stack of presented screens detaches its last screen one run loop turn after that completion.
    func cancelDropIn(dismissingWith dismiss: (_ completion: @escaping () -> Void) -> Void)
    func cancelAndDismissDropIn()
    var paymentInProgressPublisher: AnyPublisher<Bool, Never> { get }
    func endPaymentAttempt()
}

@MainActor
internal class DropInFlowManager: DropInFlowManaging {

    // MARK: - Properties

    internal weak var dropInFlowRouter: DropInFlowRouting?
    private weak var dropInComponent: DropInComponent?
    private let context: AdyenContext
    private let actionComponentConfiguration: CheckoutActionComponent.Configuration
    private let paymentActionAssembler: PaymentActionAssemblerProtocol

    /// Whether the payment session is expected to return an action to handle.
    private var isAwaitingAction = false
    private var didCloseDropIn = false
    @Published private var isPaymentInProgress = false

    private var dropInComponentDelegate: DropInComponentDelegate? {
        dropInComponent?.delegate
    }

    internal private(set) var actionComponent: CheckoutActionComponent?

    // MARK: - Initializers

    internal init(
        dropInComponent: DropInComponent,
        context: AdyenContext,
        actionComponentConfiguration: CheckoutActionComponent.Configuration,
        paymentActionAssembler: PaymentActionAssemblerProtocol
    ) {
        self.dropInComponent = dropInComponent
        self.context = context
        self.actionComponentConfiguration = actionComponentConfiguration
        self.paymentActionAssembler = paymentActionAssembler
    }

    // MARK: - DropInFlowManaging

    internal var paymentInProgressPublisher: AnyPublisher<Bool, Never> {
        $isPaymentInProgress.eraseToAnyPublisher()
    }

    internal func submit(
        _ data: PaymentComponentData,
        from component: PaymentComponent
    ) {
        isAwaitingAction = true
        isPaymentInProgress = true
        notifyDidSubmit(data, from: component)
    }

    internal func receive(action: Action) {
        // An action can arrive when none is expected,
        // for example when the drop in was closed while the payment was in flight.
        guard isAwaitingAction else { return }
        isAwaitingAction = false

        actionComponent = makeActionComponentIfNeeded()
        actionComponent?.handle(action)
    }

    internal func fail(with error: Error, from component: PaymentComponent) {
        guard let dropInComponent else { return }
        dropInComponentDelegate?.didFail(with: error, from: component, in: dropInComponent)
    }

    internal func discardPendingSubmission() {
        endSubmission()
    }

    internal func cancelDropIn(dismissingWith dismiss: (_ completion: @escaping () -> Void) -> Void) {
        let wasOpen = closeDropIn()
        dismiss { [weak self] in
            guard wasOpen else { return }
            self?.notifyCancellation()
        }
    }

    internal func cancelAndDismissDropIn() {
        cancelDropIn { completion in
            guard let dropInFlowRouter else { return completion() }
            dropInFlowRouter.dismissDropIn(completion: completion)
        }
    }

    internal func cancelDismissedDropIn() {
        guard closeDropIn() else { return }
        notifyCancellation()
    }

    internal func endPaymentAttempt() {
        endSubmission()
        isPaymentInProgress = false
    }

    // MARK: - Private

    private func notifyDidSubmit(_ data: PaymentComponentData, from component: PaymentComponent) {
        guard let dropInComponent else { return }
        dropInComponentDelegate?.didSubmit(data, from: component, in: dropInComponent)
    }

    private func endSubmission() {
        isAwaitingAction = false
    }

    private func closeDropIn() -> Bool {
        guard !didCloseDropIn else { return false }
        didCloseDropIn = true

        endSubmission()
        actionComponent?.cancel()
        sendExitEvent()

        if let dropInComponent {
            dropInComponentDelegate?.willCancel(dropInComponent)
        }
        return true
    }

    private func notifyCancellation() {
        guard let dropInComponent else { return }
        dropInComponentDelegate?.didFail(with: ComponentError.cancelled, from: dropInComponent)
    }

    private func didDismissAction(ofType actionType: ActionType) {
        if actionType == .voucher {
            completeDropIn()
        } else {
            cancelDismissedDropIn()
        }
    }

    private func completeDropIn() {
        guard !didCloseDropIn else { return }
        didCloseDropIn = true

        endSubmission()
        sendExitEvent()

        guard let dropInComponent, let actionComponent else { return }
        dropInComponentDelegate?.didComplete(from: actionComponent, in: dropInComponent)
    }

    private func makeActionComponentIfNeeded() -> CheckoutActionComponent {
        if let actionComponent {
            return actionComponent
        }

        let actionComponent = CheckoutActionComponent(
            context: context,
            configuration: actionComponentConfiguration
        )
        actionComponent.delegate = self
        actionComponent.actionPresentationDelegate = self
        return actionComponent
    }

    private func sendExitEvent() {
        let logEvent = AnalyticsEventLog(component: AnalyticsConstants.dropInComponentIdentifier, type: .closed)
        context.analyticsProvider?.add(log: logEvent)
    }
}

// MARK: - ActionComponentDelegate

extension DropInFlowManager: ActionComponentDelegate {

    internal func didProvide(_ data: ActionComponentData, from component: any ActionComponent) {
        guard !didCloseDropIn else { return }

        // The details are sent to the payment session, which can return a follow up action,
        // as happens between the fingerprint and the challenge of a 3DS2 authentication.
        isAwaitingAction = true

        guard let dropInComponent else { return }
        dropInComponentDelegate?.didProvide(data, from: component, in: dropInComponent)
    }

    internal func didFail(with error: any Error, from component: any ActionComponent) {
        guard !didCloseDropIn else { return }

        endSubmission()

        // Dismissing an action, for example by closing the web page of a redirect,
        // dismisses the drop in as there is no way back to the payment details.
        if case ComponentError.cancelled = error {
            return cancelAndDismissDropIn()
        }

        guard let dropInComponent else { return }
        dropInComponentDelegate?.didFail(with: error, from: component, in: dropInComponent)
    }
}

// MARK: - ActionPresentationDelegate

extension DropInFlowManager: ActionPresentationDelegate {

    internal func present(actionViewController: UIViewController, actionData: ActionData) {
        guard let dropInFlowRouter else { return }

        // The action module dismisses the drop in through its listener,
        // so only the merchant needs to be notified of the dismissal.
        let paymentActionRouter = paymentActionAssembler.resolvePaymentActionRouter(
            for: actionViewController,
            listener: dropInFlowRouter,
            onDismiss: { [weak self] in
                self?.didDismissAction(ofType: actionData.type)
            }
        )

        dropInFlowRouter.present(paymentActionRouter: paymentActionRouter)
    }
}
