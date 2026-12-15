//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
@testable import AdyenUI
import Combine
import Testing
import UIKit

@MainActor
struct DropInFlowManagerTests {

    // MARK: - Submission Tests

    @Test
    func submit_shouldNotifyTheMerchantOfTheSubmittedData() {
        // Given
        let environment = makeSUT()
        let component = makePaymentComponent()
        let data = makePaymentComponentData()

        // When
        environment.sut.submit(data, from: component)

        // Then
        #expect(environment.dropInComponentDelegate.didSubmitFromInCallsCount == 1)
        let receivedArguments = environment.dropInComponentDelegate.didSubmitFromInReceivedArguments
        #expect(receivedArguments?.component === component)
        #expect(receivedArguments?.dropInComponent === environment.dropInComponent)
    }

    @Test("The component prepares the data when it submits, so the data is passed through without being prepared again.")
    func submit_shouldSubmitTheDataProvidedByTheComponent() {
        // Given
        let environment = makeSUT()
        let component = makePaymentComponent()
        let data = makePaymentComponentData()

        // When
        environment.sut.submit(data, from: component)

        // Then
        let submittedData = environment.dropInComponentDelegate.didSubmitFromInReceivedArguments?.data
        #expect((submittedData?.paymentMethod as? GenericPaymentDetails)?.type == component.paymentMethod.type)
        #expect(submittedData?.browserInfo == nil)
    }

    // MARK: - Action Receipt Tests

    @Test("An action can arrive when none is expected, for example when the drop in was closed while the payment was in flight.")
    func receive_whenNoPaymentWasSubmitted_shouldNotHandleTheAction() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.receive(action: makeAction())

        // Then
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterCallsCount == 0)
        #expect(environment.paymentActionAssembler.resolvePaymentActionRouterCallsCount == 0)
    }

    @Test
    func receive_afterThePendingSubmissionWasDiscarded_shouldNotHandleTheAction() {
        // Given
        let environment = makeSUT()
        let component = makePaymentComponent()
        environment.sut.submit(makePaymentComponentData(), from: component)
        environment.sut.discardPendingSubmission()

        // When
        environment.sut.receive(action: makeAction())

        // Then
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterCallsCount == 0)
    }

    // MARK: - Failure Tests

    @Test
    func fail_shouldNotifyTheMerchantOfTheComponentFailure() {
        // Given
        let environment = makeSUT()
        let component = makePaymentComponent()
        let error = ErrorMock(errorDescription: "Payment component's error")

        // When
        environment.sut.fail(with: error, from: component)

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromInCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didFailWithFromInReceivedArguments?.component === component)
    }

    @Test("The merchant is looked up on the drop in, so a delegate set after initialisation is notified too.")
    func fail_withADelegateSetAfterInitialisation_shouldNotifyTheNewDelegate() {
        // Given
        let environment = makeSUT()
        let newDelegate = DropInComponentDelegateMock()
        environment.dropInComponent.delegate = newDelegate

        // When
        environment.sut.fail(with: ErrorMock(errorDescription: "Payment component's error"), from: makePaymentComponent())

        // Then
        #expect(newDelegate.didFailWithFromInCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didFailWithFromInCallsCount == 0)
    }

    // MARK: - Cancellation Tests

    @Test
    func cancelDismissedDropIn_shouldNotifyTheMerchantWithACancellationError() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
        #expect(isCancellation(environment.dropInComponentDelegate.didFailWithFromReceivedArguments?.error))
    }

    @Test
    func cancelDismissedDropIn_shouldSendAClosedAnalyticsEvent() throws {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        let log = try #require(environment.analyticsProvider.logs.first)
        #expect(log.component == "dropin")
        #expect(log.type == .closed)
    }

    @Test("The drop in can be cancelled from several places at once, for example by a swipe that also dismisses an action.")
    func cancelDismissedDropIn_whenCalledRepeatedly_shouldOnlyNotifyTheMerchantOnce() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelDismissedDropIn()
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
        #expect(environment.analyticsProvider.logs.count == 1)
    }

    @Test("The drop in was already dismissed by the action module, so cancelling it only notifies the merchant.")
    func cancelDismissedDropIn_shouldNotDismissTheDropIn() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 0)
    }

    @Test("Cancelling the drop in stops the action in progress, for example the polling of an await action.")
    func cancelDismissedDropIn_shouldCancelTheActionInProgress() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())
        environment.sut.receive(action: makeAction())
        let actionComponent = CancellableActionComponentMock()
        environment.sut.actionComponent?.currentActionComponent = actionComponent

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(actionComponent.didCancelCallsCount == 1)
    }

    @Test
    func cancelDismissedDropIn_beforeAnyAction_shouldNotCreateTheActionComponent() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(environment.sut.actionComponent == nil)
    }

    @Test
    func cancelAndDismissDropIn_shouldDismissThroughTheRouter() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelAndDismissDropIn()

        // Then
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 1)
    }

    @Test("The merchant reacts to the cancellation, for example by presenting a screen, so it is only notified once the drop in is gone.")
    func cancelAndDismissDropIn_shouldOnlyNotifyTheMerchantOnceTheDismissalCompletes() {
        // Given
        let environment = makeSUT()
        var completeDismissal: (() -> Void)?
        environment.dropInFlowRouter.dismissDropInCompletionClosure = { completeDismissal = $0 }

        // When
        environment.sut.cancelAndDismissDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
        completeDismissal?()
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
        #expect(isCancellation(environment.dropInComponentDelegate.didFailWithFromReceivedArguments?.error))
    }

    @Test("The payment ends as soon as the shopper closes the drop in, so an action that arrives during the dismissal is ignored.")
    func cancelAndDismissDropIn_shouldEndTheSubmissionBeforeTheDismissalCompletes() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())

        // When
        environment.sut.cancelAndDismissDropIn()
        environment.sut.receive(action: makeAction())

        // Then
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterCallsCount == 0)
    }

    @Test("The payment session stops waiting for results as soon as the shopper closes the drop in, so it is told before the dismissal completes.")
    func cancelAndDismissDropIn_shouldAnnounceTheCancellationBeforeTheDismissalCompletes() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.cancelAndDismissDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.willCancelCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
    }

    @Test("Without a router there is no dismissal to wait for, and the cancellation must still be reported.")
    func cancelAndDismissDropIn_withoutARouter_shouldNotifyTheMerchantRightAway() {
        // Given
        let environment = makeSUT()
        environment.sut.dropInFlowRouter = nil

        // When
        environment.sut.cancelAndDismissDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
    }

    @Test("A drop in that was already cancelled is still dismissed, without notifying the merchant again.")
    func cancelAndDismissDropIn_afterTheDropInWasCancelled_shouldDismissWithoutNotifyingTheMerchantAgain() {
        // Given
        let environment = makeSUT()
        environment.sut.cancelDismissedDropIn()
        environment.dropInFlowRouter.dismissDropInCompletionClosure = { $0?() }

        // When
        environment.sut.cancelAndDismissDropIn()

        // Then
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
    }

    // MARK: - ActionComponentDelegate Tests

    @Test
    func didProvide_shouldNotifyTheMerchantOfTheActionDetails() throws {
        // Given
        let environment = makeSUT()
        let actionComponent = ActionComponentMock()
        let data = try ActionComponentData(details: makeActionDetails(), paymentData: "payment_data")

        // When
        environment.sut.didProvide(data, from: actionComponent)

        // Then
        #expect(environment.dropInComponentDelegate.didProvideFromInCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didProvideFromInReceivedArguments?.component === actionComponent)
    }

    @Test("Details provided after the shopper closed the drop in would start a payment call for a cancelled payment.")
    func didProvide_afterTheDropInWasCancelled_shouldNotNotifyTheMerchantOfTheActionDetails() throws {
        // Given
        let environment = makeSUT()
        let data = try ActionComponentData(details: makeActionDetails(), paymentData: "payment_data")
        environment.sut.cancelAndDismissDropIn()

        // When
        environment.sut.didProvide(data, from: ActionComponentMock())

        // Then
        #expect(environment.dropInComponentDelegate.didProvideFromInCallsCount == 0)
    }

    @Test
    func didFailAction_givenAnError_shouldNotifyTheMerchantWithoutDismissingTheDropIn() {
        // Given
        let environment = makeSUT()
        let actionComponent = ActionComponentMock()
        let error = ErrorMock(errorDescription: "Action component's error")

        // When
        environment.sut.didFail(with: error, from: actionComponent)

        // Then
        #expect(environment.dropInComponentDelegate.didFailActionWithFromInCallsCount == 1)
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 0)
    }

    @Test("A failure that an action reports after the shopper closed the drop in is not reported on top of the cancellation.")
    func didFailAction_givenAnErrorAfterTheDropInWasCancelled_shouldNotNotifyTheMerchantOfTheFailure() {
        // Given
        let environment = makeSUT()
        environment.sut.cancelAndDismissDropIn()

        // When
        environment.sut.didFail(with: ErrorMock(errorDescription: "Action component's error"), from: ActionComponentMock())

        // Then
        #expect(environment.dropInComponentDelegate.didFailActionWithFromInCallsCount == 0)
    }

    @Test("Dismissing an action, for example by closing the web page of a redirect, dismisses the drop in.")
    func didFailAction_givenACancellation_shouldCancelAndDismissTheDropIn() {
        // Given
        let environment = makeSUT()
        environment.dropInFlowRouter.dismissDropInCompletionClosure = { $0?() }

        // When
        environment.sut.didFail(with: ComponentError.cancelled, from: ActionComponentMock())

        // Then
        #expect(environment.dropInComponentDelegate.didFailActionWithFromInCallsCount == 0)
        #expect(isCancellation(environment.dropInComponentDelegate.didFailWithFromReceivedArguments?.error))
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 1)
    }

    @Test("The merchant reacts to the cancellation, for example by presenting a screen, so it is only notified once the drop in is gone.")
    func didFailAction_givenACancellation_shouldOnlyNotifyTheMerchantOnceTheDismissalCompletes() {
        // Given
        let environment = makeSUT()
        var completeDismissal: (() -> Void)?
        environment.dropInFlowRouter.dismissDropInCompletionClosure = { completeDismissal = $0 }

        // When
        environment.sut.didFail(with: ComponentError.cancelled, from: ActionComponentMock())

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
        completeDismissal?()
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
    }

    @Test("A cancelled action reports its cancellation after the drop in was already cancelled and dismissed, which must not dismiss it again.")
    func didFailAction_givenACancellationAfterTheDropInWasCancelled_shouldNotDismissTheDropInAgain() {
        // Given
        let environment = makeSUT()
        environment.sut.cancelDismissedDropIn()

        // When
        environment.sut.didFail(with: ComponentError.cancelled, from: ActionComponentMock())

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 1)
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 0)
    }

    // MARK: - ActionPresentationDelegate Tests

    @Test
    func present_shouldResolveThePaymentActionRouterForTheActionViewController() throws {
        // Given
        let environment = makeSUT()
        let actionViewController = UIViewController()

        // When
        environment.sut.present(actionViewController: actionViewController, actionData: makeActionData())

        // Then
        #expect(environment.paymentActionAssembler.resolvePaymentActionRouterCallsCount == 1)
        let receivedArguments = try #require(environment.paymentActionAssembler.resolvePaymentActionRouterReceivedArguments)
        #expect(receivedArguments.actionViewController === actionViewController)
        #expect(receivedArguments.listener === environment.dropInFlowRouter)
    }

    @Test
    func present_shouldPresentTheResolvedRouterOnTheDropInRouter() {
        // Given
        let environment = makeSUT()
        let paymentActionRouter = RouterMock()
        environment.paymentActionAssembler.resolvePaymentActionRouterReturnValue = paymentActionRouter

        // When
        environment.sut.present(actionViewController: UIViewController(), actionData: makeActionData())

        // Then
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterCallsCount == 1)
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterReceivedPaymentActionRouter === paymentActionRouter)
    }

    @Test("The action module dismisses the drop in through its listener, so only the merchant needs to be notified on cancellation.")
    func present_whenTheResolvedActionIsCancelled_shouldOnlyCancelTheDropIn() throws {
        // Given
        let environment = makeSUT()
        environment.sut.present(actionViewController: UIViewController(), actionData: makeActionData())
        let onDismiss = try #require(environment.paymentActionAssembler.resolvePaymentActionRouterReceivedArguments?.onDismiss)

        // When
        onDismiss()

        // Then
        #expect(isCancellation(environment.dropInComponentDelegate.didFailWithFromReceivedArguments?.error))
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 0)
    }

    @Test("A voucher has no further step once it is presented, so closing it completes the payment instead of cancelling it.")
    func present_whenAVoucherActionIsDismissed_shouldNotifyTheMerchantOfTheCompletion() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .voucher, in: environment)

        // When
        onDismiss()

        // Then
        #expect(environment.dropInComponentDelegate.didCompleteFromInCallsCount == 1)
        let receivedArguments = environment.dropInComponentDelegate.didCompleteFromInReceivedArguments
        #expect(receivedArguments?.component === environment.sut.actionComponent)
        #expect(receivedArguments?.dropInComponent === environment.dropInComponent)
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
        #expect(environment.dropInFlowRouter.dismissDropInCompletionCallsCount == 0)
    }

    @Test
    func present_whenAVoucherActionIsDismissed_shouldSendAClosedAnalyticsEvent() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .voucher, in: environment)

        // When
        onDismiss()

        // Then
        let closedLogs = environment.analyticsProvider.logs.filter { $0.type == .closed }
        #expect(closedLogs.map(\.component) == ["dropin"])
    }

    @Test("A voucher can be dismissed more than once, for example by a second tap on the cancel button before the drop in is gone.")
    func present_whenAVoucherActionIsDismissedRepeatedly_shouldOnlyNotifyTheMerchantOnce() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .voucher, in: environment)

        // When
        onDismiss()
        onDismiss()

        // Then
        #expect(environment.dropInComponentDelegate.didCompleteFromInCallsCount == 1)
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
    }

    @Test("Cancelling the drop in after its voucher was closed must not turn the completed payment into a cancellation.")
    func cancelDismissedDropIn_afterAVoucherActionWasDismissed_shouldNotNotifyTheMerchantOfACancellation() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .voucher, in: environment)
        onDismiss()

        // When
        environment.sut.cancelDismissedDropIn()

        // Then
        #expect(environment.dropInComponentDelegate.didFailWithFromCallsCount == 0)
    }

    @Test("Completing the payment ends its submission, so an action that arrives afterwards is ignored.")
    func receive_afterAVoucherActionWasDismissed_shouldNotHandleTheAction() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .voucher, in: environment)
        try environment.sut.didProvide(ActionComponentData(details: makeActionDetails(), paymentData: nil), from: ActionComponentMock())
        onDismiss()
        let currentActionComponent = ActionComponentMock()
        environment.sut.actionComponent?.currentActionComponent = currentActionComponent

        // When
        environment.sut.receive(action: makeAction())

        // Then
        #expect(environment.sut.actionComponent?.currentActionComponent === currentActionComponent)
    }

    @Test("Only a voucher is finished once it is presented, so closing any other action still cancels the payment.")
    func present_whenAnotherActionIsDismissed_shouldNotifyTheMerchantOfTheCancellation() throws {
        // Given
        let environment = makeSUT()
        let onDismiss = try presentAction(ofType: .qrCode, in: environment)

        // When
        onDismiss()

        // Then
        #expect(environment.dropInComponentDelegate.didCompleteFromInCallsCount == 0)
        #expect(isCancellation(environment.dropInComponentDelegate.didFailWithFromReceivedArguments?.error))
    }

    @Test
    func present_withoutARouter_shouldNotResolveAPaymentActionRouter() {
        // Given
        let environment = makeSUT()
        environment.sut.dropInFlowRouter = nil

        // When
        environment.sut.present(actionViewController: UIViewController(), actionData: makeActionData())

        // Then
        #expect(environment.paymentActionAssembler.resolvePaymentActionRouterCallsCount == 0)
    }

    // MARK: - Payment In Progress Tests

    @Test
    func submit_shouldPutThePaymentInProgress() {
        // Given
        let environment = makeSUT()

        // When
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())

        // Then
        #expect(isPaymentInProgress(environment.sut))
    }

    @Test
    func endPaymentAttempt_shouldEndThePaymentInProgress() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())

        // When
        environment.sut.endPaymentAttempt()

        // Then
        #expect(!isPaymentInProgress(environment.sut))
    }

    @Test("The payment keeps going while its action is handled, so it stays in progress.")
    func receive_shouldKeepThePaymentInProgress() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())

        // When
        environment.sut.receive(action: makeAction())

        // Then
        #expect(isPaymentInProgress(environment.sut))
    }

    @Test("A submitted payment cannot be cancelled, so discarding its pending submission does not end it.")
    func discardPendingSubmission_shouldKeepThePaymentInProgress() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())

        // When
        environment.sut.discardPendingSubmission()

        // Then
        #expect(isPaymentInProgress(environment.sut))
    }

    @Test
    func receive_afterThePaymentAttemptEnded_shouldNotHandleTheAction() {
        // Given
        let environment = makeSUT()
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())
        environment.sut.endPaymentAttempt()

        // When
        environment.sut.receive(action: makeAction())

        // Then
        #expect(environment.dropInFlowRouter.presentPaymentActionRouterCallsCount == 0)
    }

    // MARK: - Mocks

    @MainActor
    private final class ActionComponentMock: ActionComponent {
        let context = Dummy.context
        weak var delegate: ActionComponentDelegate?
    }

    @MainActor
    private final class CancellableActionComponentMock: ActionComponent, Adyen.Cancellable {
        let context = Dummy.context
        weak var delegate: ActionComponentDelegate?

        var didCancelCallsCount = 0

        func didCancel() {
            didCancelCallsCount += 1
        }
    }

    // MARK: - Helpers

    /// The flow manager holds the drop in, its delegate and its router weakly, so they are kept alive by the environment.
    @MainActor
    private struct Environment {
        let sut: DropInFlowManager
        let dropInComponent: DropInComponent
        let dropInComponentDelegate: DropInComponentDelegateMock
        let dropInFlowRouter: DropInFlowRoutingMock
        let paymentActionAssembler: PaymentActionAssemblerProtocolMock
        let analyticsProvider: AnalyticsProviderMock
    }

    private func makeSUT() -> Environment {
        let analyticsProvider = AnalyticsProviderMock()
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Amount(value: 100, currencyCode: "EUR"),
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: analyticsProvider
        )

        let dropInComponent = DropInComponent(
            paymentMethods: PaymentMethodsModel(regular: [], stored: []),
            context: context,
            paymentComponentProvider: DropInPaymentComponentProvider(
                isAvailable: { _ in true },
                build: { PaymentComponentMock(paymentMethod: $0) }
            )
        )

        let dropInComponentDelegate = DropInComponentDelegateMock()
        dropInComponent.delegate = dropInComponentDelegate

        let paymentActionAssembler = PaymentActionAssemblerProtocolMock()

        let sut = DropInFlowManager(
            dropInComponent: dropInComponent,
            context: context,
            actionComponentConfiguration: .init(),
            paymentActionAssembler: paymentActionAssembler
        )

        let dropInFlowRouter = DropInFlowRoutingMock()
        sut.dropInFlowRouter = dropInFlowRouter

        return Environment(
            sut: sut,
            dropInComponent: dropInComponent,
            dropInComponentDelegate: dropInComponentDelegate,
            dropInFlowRouter: dropInFlowRouter,
            paymentActionAssembler: paymentActionAssembler,
            analyticsProvider: analyticsProvider
        )
    }

    private func makePaymentComponent() -> PaymentComponentMock {
        PaymentComponentMock(paymentMethod: PaymentMethodMock(type: PaymentMethodType(rawValue: "genericPaymentMethod"), name: "Generic"))
    }

    private func makePaymentComponentData() -> PaymentComponentData {
        PaymentComponentData(
            paymentMethodDetails: GenericPaymentDetails(type: PaymentMethodType(rawValue: "genericPaymentMethod")),
            order: nil
        )
    }

    private func makeAction() -> Action {
        .redirect(RedirectAction(url: URL(string: "https://adyen.com")!, paymentData: "payment_data"))
    }

    private func makeActionData() -> ActionData {
        ActionData(type: .redirect)
    }

    private func makeActionDetails() throws -> AdditionalDetails {
        try RedirectDetails(returnURL: URL(string: "https://adyen.com?redirectResult=result")!)
    }

    private func presentAction(ofType actionType: ActionType, in environment: Environment) throws -> () -> Void {
        environment.sut.submit(makePaymentComponentData(), from: makePaymentComponent())
        environment.sut.receive(action: makeAction())
        environment.sut.present(actionViewController: UIViewController(), actionData: ActionData(type: actionType))
        return try #require(environment.paymentActionAssembler.resolvePaymentActionRouterReceivedArguments?.onDismiss)
    }

    private func isCancellation(_ error: Error?) -> Bool {
        guard let error = error as? ComponentError, case .cancelled = error else { return false }
        return true
    }

    private func isPaymentInProgress(_ sut: DropInFlowManager) -> Bool {
        var isPaymentInProgress = false
        _ = sut.paymentInProgressPublisher.sink { isPaymentInProgress = $0 }
        return isPaymentInProgress
    }
}
