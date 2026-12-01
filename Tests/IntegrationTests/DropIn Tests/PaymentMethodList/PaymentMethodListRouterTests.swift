//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
import Testing
import UIKit

@MainActor
struct PaymentMethodListRouterTests {

    // MARK: - Root ViewController Tests

    @Test("The list is the root of its own module, and the drop in embeds it in a navigation controller.")
    func rootViewController_shouldBe_listViewController() {
        // Given
        let expectedViewController = ViewControllerSpy()
        let sut = makeSUT(viewController: expectedViewController)

        // When
        let rootViewController = sut.rootViewController

        // Then
        #expect(rootViewController === expectedViewController)
    }

    // MARK: - Dismiss Tests

    @Test
    func dismiss_shouldCall_listener_didDismissPaymentMethodList() {
        // Given
        let listenerMock = PaymentMethodListRouterListenerMock()
        let sut = makeSUT(listener: listenerMock)

        // When
        sut.dismiss(completion: nil)

        // Then
        #expect(listenerMock.didDismissPaymentMethodListCompletionCallsCount == 1)
    }

    @Test
    func dismiss_shouldDeallocate_childRouter() throws {
        // Given
        let sut = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()
        sut.present(component: paymentComponentMock)
        try #require(sut.childRouter != nil)

        // When
        sut.dismiss(completion: nil)

        // Then
        #expect(sut.childRouter == nil)
    }

    // MARK: - Present Component Tests

    @Test
    func presentComponent_should_pushComponentContainerViewController() {
        // Given
        let navigationControllerSpy = NavigationControllerSpy()
        let componentContainerRouter = RouterMock()
        let componentContainerAssemblerMock = makeComponentContainerAssembler(router: componentContainerRouter)
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            componentContainerAssembler: componentContainerAssemblerMock
        )
        let paymentComponent = makePaymentComponentMock()
        let expectedComponentContainerViewController = componentContainerRouter.rootViewController

        // When
        sut.present(component: paymentComponent)

        // Then
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 1)
        #expect(sut.childRouter === componentContainerRouter)
        let receivedComponentContainerViewController = navigationControllerSpy.capturedPushedViewController
        #expect(expectedComponentContainerViewController === receivedComponentContainerViewController)
    }

    // MARK: - StoredPaymentMethodManagement Tests

    @Test
    func presentStoredPaymentMethodManagement_shouldPushAndRetainManagementRouter() {
        // Given
        let managementRouter = RouterMock()
        let managementAssembler = StoredPaymentMethodManagementAssemblerSpy(router: managementRouter)
        let navigationControllerSpy = NavigationControllerSpy()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodManagementAssembler: managementAssembler
        )

        // When
        sut.presentStoredPaymentMethodManagement()

        // Then
        #expect(managementAssembler.resolveCallsCount == 1)
        #expect(sut.childRouter === managementRouter)
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 1)
        #expect(navigationControllerSpy.capturedPushedViewController === managementRouter.rootViewController)
    }

    @Test
    func presentStoredPaymentMethodManagement_whenAlreadyPresented_shouldNotPushAgain() {
        // Given
        let managementRouter = RouterMock()
        let managementAssembler = StoredPaymentMethodManagementAssemblerSpy(router: managementRouter)
        let navigationControllerSpy = NavigationControllerSpy()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodManagementAssembler: managementAssembler
        )
        sut.presentStoredPaymentMethodManagement()

        // When
        sut.presentStoredPaymentMethodManagement()

        // Then
        #expect(managementAssembler.resolveCallsCount == 1)
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 1)
        #expect(sut.childRouter === managementRouter)
    }

    @Test
    func presentStoredPaymentMethodManagement_withoutCapability_shouldNotRoute() {
        // Given
        let managementAssembler = StoredPaymentMethodManagementAssemblerSpy(router: RouterMock())
        let navigationControllerSpy = NavigationControllerSpy()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodManagementAssembler: managementAssembler,
            supportsStoredPaymentMethodManagement: false
        )

        // When
        sut.presentStoredPaymentMethodManagement()

        // Then
        #expect(managementAssembler.resolveCallsCount == 0)
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 0)
        #expect(sut.childRouter == nil)
    }

    @Test
    func didRemoveStoredPaymentMethod_shouldForwardToParentList() {
        // Given
        var removedIdentifier: String?
        let sut = makeSUT(
            onStoredPaymentMethodRemoved: { removedIdentifier = $0.identifier }
        )
        let paymentMethod = StoredPaymentMethodMock(
            identifier: "stored-payment-method-id",
            supportedShopperInteractions: [.shopperPresent],
            type: .scheme,
            name: "Stored Card"
        )

        // When
        sut.didRemoveStoredPaymentMethod(paymentMethod)

        // Then
        #expect(removedIdentifier == paymentMethod.identifier)
    }

    @Test
    func didRequestPaymentOptions_shouldPopAndReleaseChildRouter() throws {
        // Given
        let managementRouter = RouterMock()
        let managementAssembler = StoredPaymentMethodManagementAssemblerSpy(router: managementRouter)
        let navigationControllerSpy = NavigationControllerSpy()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodManagementAssembler: managementAssembler
        )
        sut.presentStoredPaymentMethodManagement()
        try #require(sut.childRouter != nil)

        // When
        sut.didRequestPaymentOptions()

        // Then
        #expect(navigationControllerSpy.popViewControllerCallsCount == 1)
        #expect(sut.childRouter == nil)
    }

    @Test
    func didDismissStoredPaymentMethodManagement_shouldReleaseChildRouter() throws {
        // Given
        let managementAssembler = StoredPaymentMethodManagementAssemblerSpy(router: RouterMock())
        let sut = makeSUT(
            storedPaymentMethodManagementAssembler: managementAssembler
        )
        sut.presentStoredPaymentMethodManagement()
        try #require(sut.childRouter != nil)

        // When
        sut.didDismissStoredPaymentMethodManagement()

        // Then
        #expect(sut.childRouter == nil)
    }

    // MARK: - ComponentContainerRouterListener Tests

    @Test
    func didDismissComponentContainer_should_deallocatedChildRouter() throws {
        // Given
        let sut = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()
        sut.present(component: paymentComponentMock)
        try #require(sut.childRouter != nil)

        // When
        sut.didDismissComponentContainer(completion: nil)

        // Then
        #expect(sut.childRouter == nil)
    }

    @Test
    func didDismissComponentContainer_shouldCallCompletion() {
        // Given
        let sut = makeSUT()
        var completionCalled = false

        // When
        sut.didDismissComponentContainer {
            completionCalled = true
        }

        // Then
        #expect(completionCalled == true)
    }

    /// Tapping a stored payment method in the list opens the dedicated stored payment screen,
    /// pushed onto the list's navigation stack, instead of the generic component screen.
    @Test
    func presentComponent_givenStoredComponentWithContent_shouldPushStoredPaymentMethodContent() {
        let navigationControllerSpy = NavigationControllerSpy()
        let contentRouter = RouterMock()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: contentRouter)
        let componentContainerAssembler = makeComponentContainerAssembler()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            componentContainerAssembler: componentContainerAssembler,
            storedPaymentMethodContentAssembler: contentAssembler
        )
        let storedPaymentComponent = makeStoredPaymentComponentMock()

        sut.present(component: storedPaymentComponent)

        #expect(contentAssembler.resolveCallsCount == 1)
        #expect(contentAssembler.receivedIsPresentedModally == false)
        #expect(navigationControllerSpy.capturedPushedViewController === contentRouter.rootViewController)
        #expect(componentContainerAssembler.resolveComponentContainerRouterCallsCount == 0)
        #expect(sut.childRouter === contentRouter)
    }

    /// When the shopper goes back from the stored payment screen, that screen does not close itself.
    /// It calls `dismissStoredPaymentMethodContent()` on the list that pushed it, and the list pops it
    /// off its own navigation stack and drops its reference so the screen is released.
    @Test
    func dismissStoredPaymentMethodContent_shouldPopAndReleaseChildRouter() throws {
        // Given
        let navigationControllerSpy = NavigationControllerSpy()
        let contentRouter = RouterMock()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: contentRouter)
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodContentAssembler: contentAssembler
        )
        sut.present(component: makeStoredPaymentComponentMock())
        try #require(sut.childRouter != nil)
        navigationControllerSpy.viewControllers = [UIViewController(), contentRouter.rootViewController]

        // When
        sut.dismissStoredPaymentMethodContent()

        // Then
        #expect(navigationControllerSpy.popViewControllerCallsCount == 1)
        #expect(sut.childRouter == nil)
    }

    /// When the shopper swipes or taps back from the stored payment screen, the navigation stack already popped it,
    /// so the list only drops its reference and does not pop the screen now on top.
    @Test
    func dismissStoredPaymentMethodContent_whenAlreadyPopped_shouldReleaseChildRouterWithoutPopping() throws {
        // Given
        let navigationControllerSpy = NavigationControllerSpy()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: RouterMock())
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            storedPaymentMethodContentAssembler: contentAssembler
        )
        sut.present(component: makeStoredPaymentComponentMock())
        try #require(sut.childRouter != nil)
        navigationControllerSpy.viewControllers = [UIViewController()]

        // When
        sut.dismissStoredPaymentMethodContent()

        // Then
        #expect(navigationControllerSpy.popViewControllerCallsCount == 0)
        #expect(sut.childRouter == nil)
    }

    /// When there is no stored payment screen for the component, the list still shows something:
    /// it falls back to the generic component screen rather than showing nothing.
    @Test
    func presentComponent_givenStoredComponentWithoutContent_shouldFallBackToComponentContainer() {
        // Given
        let navigationControllerSpy = NavigationControllerSpy()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: nil)
        let componentContainerAssembler = makeComponentContainerAssembler()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            componentContainerAssembler: componentContainerAssembler,
            storedPaymentMethodContentAssembler: contentAssembler
        )

        // When
        sut.present(component: makeStoredPaymentComponentMock())

        // Then
        #expect(contentAssembler.resolveCallsCount == 1)
        #expect(componentContainerAssembler.resolveComponentContainerRouterCallsCount == 1)
        #expect(componentContainerAssembler.resolveComponentContainerRouterReceivedArguments?.isDropInRoot == false)
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 1)
    }

    @Test
    func presentComponent_givenGenericComponent_shouldPushGenericPaymentMethod() {
        // Given
        let navigationControllerSpy = NavigationControllerSpy()
        let genericPaymentMethodRouter = RouterMock()
        let genericPaymentMethodAssemblerSpy = GenericPaymentMethodAssemblerSpy(router: genericPaymentMethodRouter)
        let componentContainerAssemblerMock = makeComponentContainerAssembler()
        let sut = makeSUT(
            navigationController: navigationControllerSpy,
            componentContainerAssembler: componentContainerAssemblerMock,
            genericPaymentMethodAssembler: genericPaymentMethodAssemblerSpy
        )
        let genericPaymentComponent = makeGenericPaymentComponentMock()

        // When
        sut.present(component: genericPaymentComponent)

        // Then - generic components are pushed via the generic payment method flow
        #expect(genericPaymentMethodAssemblerSpy.resolveCallsCount == 1)
        #expect(navigationControllerSpy.pushViewControllerCallsCount == 1)
        #expect(navigationControllerSpy.capturedPushedViewController === genericPaymentMethodRouter.rootViewController)
        #expect(componentContainerAssemblerMock.resolveComponentContainerRouterCallsCount == 0)
        #expect(sut.childRouter === genericPaymentMethodRouter)
    }

    // MARK: - Helpers

    private func makeSUT(
        viewController: ViewControllerSpy = ViewControllerSpy(),
        navigationController: NavigationControllerSpy = NavigationControllerSpy(),
        listener: PaymentMethodListRouterListenerMock? = nil,
        componentContainerAssembler: ComponentContainerAssemblerProtocolMock? = nil,
        storedPaymentMethodContentAssembler: StoredPaymentMethodContentAssembling? = nil,
        genericPaymentMethodAssembler: GenericPaymentMethodAssemblerProtocol? = nil,
        storedPaymentMethodManagementAssembler: StoredPaymentMethodManagementAssemblerProtocol? = nil,
        supportsStoredPaymentMethodManagement: Bool = true,
        onStoredPaymentMethodRemoved: @escaping @MainActor @Sendable (any StoredPaymentMethod) -> Void = { _ in }
    ) -> PaymentMethodListRouter {
        viewController.setNavigationController(navigationController)
        let componentContainerAssembler = componentContainerAssembler ?? makeComponentContainerAssembler()
        let storedPaymentMethodContentAssembler = storedPaymentMethodContentAssembler
            ?? StoredPaymentMethodContentAssemblerSpy(router: RouterMock())
        let genericPaymentMethodAssembler = genericPaymentMethodAssembler
            ?? GenericPaymentMethodAssemblerSpy(router: RouterMock())
        let storedPaymentMethodManagementAssembler = storedPaymentMethodManagementAssembler
            ?? StoredPaymentMethodManagementAssemblerSpy(router: RouterMock())
        let storedPaymentMethodManagementCapability = supportsStoredPaymentMethodManagement
            ? StoredPaymentMethodManagementCapability(remove: { _ in })
            : nil

        return PaymentMethodListRouter(
            viewController: viewController,
            listener: listener,
            componentContainerAssembler: componentContainerAssembler,
            storedPaymentMethodContentAssembler: storedPaymentMethodContentAssembler,
            genericPaymentMethodAssembler: genericPaymentMethodAssembler,
            storedPaymentMethodManagementAssembler: storedPaymentMethodManagementAssembler,
            storedPaymentMethodManagementCapability: storedPaymentMethodManagementCapability,
            storedPaymentMethodsProvider: { [] },
            onStoredPaymentMethodRemoved: onStoredPaymentMethodRemoved
        )
    }

    private func makeComponentContainerAssembler(
        router: RouterMock? = nil
    ) -> ComponentContainerAssemblerProtocolMock {
        let assembler = ComponentContainerAssemblerProtocolMock()
        assembler.resolveComponentContainerRouterReturnValue = router ?? RouterMock()
        return assembler
    }

    private func makePaymentComponentMock() -> PresentablePaymentComponentMock {
        let paymentMethodMock = PaymentMethodMock(type: .scheme, name: "Visa")
        let viewControllerMock = UIViewController()
        return PresentablePaymentComponentMock(
            paymentMethod: paymentMethodMock,
            viewController: viewControllerMock
        )
    }

    private func makeAction() -> Action {
        .redirect(RedirectAction(url: URL(string: "https://adyen.com")!, paymentData: "payment_data"))
    }

    private func makeStoredPaymentComponentMock() -> StoredComponentMock {
        let paymentMethodMock = PaymentMethodMock(type: .scheme, name: "Stored Card")
        let viewControllerMock = UIViewController()
        return StoredComponentMock(
            paymentMethod: paymentMethodMock,
            viewController: viewControllerMock
        )
    }

    private func makeGenericPaymentComponentMock() -> PaymentComponentMock {
        let paymentMethodMock = PaymentMethodMock(type: .applePay, name: "Apple Pay")
        return PaymentComponentMock(paymentMethod: paymentMethodMock)
    }
}

@MainActor
private final class StoredPaymentMethodManagementAssemblerSpy: StoredPaymentMethodManagementAssemblerProtocol {

    private let router: Router
    private(set) var resolveCallsCount = 0

    init(router: Router) {
        self.router = router
    }

    func resolveStoredPaymentMethodManagementRouter(
        paymentMethods: [any StoredPaymentMethod],
        capability: StoredPaymentMethodManagementCapability,
        listener: StoredPaymentMethodManagementListener
    ) -> Router {
        resolveCallsCount += 1
        return router
    }
}

@MainActor
private final class GenericPaymentMethodAssemblerSpy: GenericPaymentMethodAssemblerProtocol {

    private let router: Router
    private(set) var resolveCallsCount = 0

    init(router: Router) {
        self.router = router
    }

    func resolveGenericPaymentMethodRouter(
        for component: PaymentComponent,
        listener: GenericPaymentMethodRouterListener
    ) -> Router {
        resolveCallsCount += 1
        return router
    }
}

@MainActor
private final class StoredPaymentMethodContentAssemblerSpy: StoredPaymentMethodContentAssembling {

    private let router: Router?
    private(set) var resolveCallsCount = 0
    private(set) var receivedIsPresentedModally: Bool?

    init(router: Router?) {
        self.router = router
    }

    func resolveStoredPaymentMethodContentRouter(
        for component: PaymentComponent,
        isPresentedModally: Bool,
        listener: StoredPaymentMethodContentRouterListener
    ) -> Router? {
        resolveCallsCount += 1
        receivedIsPresentedModally = isPresentedModally
        return router
    }
}
