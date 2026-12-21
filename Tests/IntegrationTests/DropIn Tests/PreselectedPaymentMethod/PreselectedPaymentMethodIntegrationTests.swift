//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenCard
@testable import AdyenDropIn
@testable import AdyenEncryption
@_spi(AdyenInternal) @testable import AdyenUI
import Testing
import UIKit

@MainActor
struct PreselectedPaymentMethodIntegrationTests {

    // MARK: - UI Display Tests

    @Test("PaymentComponent - UI fields", arguments: PaymentComponentTestData.allCases)
    func componentIsPreSelected_validateWhatIsDisplayed(testData: PaymentComponentTestData) throws {
        // When paymentType is loaded
        let (preSelectedViewController, _, _) = makeSUT(component: testData.paymentComponent)

        preSelectedViewController.load()
        // Expected in the UI

        try #expect(preSelectedViewController.primaryTitleText == testData.expectedTitle, "Card number")
        try #expect(preSelectedViewController.subTitleText == testData.expectedSubTitleText, "Use payment.method")
        try #expect(preSelectedViewController.submitButtonText == testData.submitButtonText, "Pay button title is incorrect")
        try #expect(preSelectedViewController.showAllPaymentMethodsButtonText == testData.showAllPaymentMethodsButtonText, "Other Payment methods")
    }
    
    // MARK: - Submit Payment Tests
    
    @Test("PaymentComponent that is generic - submit payment triggers submit action")
    func genericComponent_submitPayment_triggersSubmit() async throws {
        // Given - use an initiable component that triggers submit directly
        let dropInFlowManager = DropInFlowManagingMock()
        let preSelectedViewController = makeSUT(
            dropInFlowManager: dropInFlowManager,
            component: PaymentComponentTestData.initiableBCMC.paymentComponent
        )

        // When - user submits payment
        preSelectedViewController.load()
        try preSelectedViewController.submitPayment()
        await waitUntil { dropInFlowManager.submitCalled }

        // Then - verify dropInFlowManager.submit was called
        #expect(dropInFlowManager.submitCalled)
    }

    /// Verifies that successful submission removes the loading state.
    @Test
    func loadingViewModel_whenSubmissionSucceeds_thenStopsLoading() throws {
        let component = makeGenericComponent()
        let (sut, _, _) = makeSUT(component: component)
        try sut.submitPayment()

        try sut.completePayment(from: component)

        #expect(try !sut.isLoading)
    }

    /// Verifies that failed submission removes the loading state.
    @Test
    func loadingViewModel_whenSubmissionFails_thenStopsLoading() throws {
        let component = makeGenericComponent()
        let (sut, _, _) = makeSUT(component: component)
        try sut.submitPayment()

        try sut.failPayment(with: Dummy.error, from: component)

        #expect(try !sut.isLoading)
    }

    /// Verifies that cancelling payment removes the loading state.
    @Test
    func loadingViewModel_whenPaymentIsCancelled_thenStopsLoading() throws {
        let component = makeGenericComponent()
        let (sut, _, _) = makeSUT(component: component)
        sut.load()
        try sut.submitPayment()

        sut.cancel()

        #expect(try !sut.isLoading)
    }

    @Test("PaymentComponent that is presentable - submit payment triggers presentation")
    func presentableComponent_submitPayment_triggersPresentation() throws {
        let mockedRouter = PreselectedPaymentMethodRoutingMock()
        let (preSelectedViewController, _, _) = makeSUT(mockedRouter: mockedRouter, component: PaymentComponentTestData.visa.paymentComponent)

        // When - user submits payment
        preSelectedViewController.load()
        try preSelectedViewController.submitPayment()
        
        // Then - verify presentComponent is called
        #expect(mockedRouter.presentComponentCallsCount == 1)
        #expect(mockedRouter.presentPaymentMethodListCallsCount == 0)
    }

    /// The preselected screen has no navigation stack of its own, so it shows the stored payment screen
    /// modally, wrapped in its own navigation controller that cannot be swiped away.
    @Test
    func storedComponentWithContent_whenPresented_thenShowsStoredPaymentMethodContentModally() throws {
        let rootViewController = ViewControllerSpy()
        let contentRouter = RouterMock()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: contentRouter)
        let sut = PreselectedPaymentMethodRouter(
            viewController: rootViewController,
            paymentMethodListAssembler: PaymentMethodListAssemblerProtocolMock(),
            componentContainerAssembler: ComponentContainerAssemblerProtocolMock(),
            storedPaymentMethodContentAssembler: contentAssembler,
            theme: .default
        )

        sut.present(component: PaymentComponentTestData.visa.paymentComponent)

        #expect(contentAssembler.resolveCallsCount == 1)
        #expect(contentAssembler.receivedIsPresentedModally == true)
        let navigationController = try #require(rootViewController.capturedPresentedViewController as? UINavigationController)
        #expect(navigationController.viewControllers.first === contentRouter.rootViewController)
        #expect(navigationController.isModalInPresentation)
        #expect(sut.childRouter === contentRouter)
    }

    /// When the shopper goes back from the stored payment screen, that screen does not close itself.
    /// It calls `dismissStoredPaymentMethodContent()` on the preselected screen that presented it,
    /// and the preselected screen dismisses the modal and drops its reference so the screen is released.
    @Test
    func storedPaymentMethodContent_whenDismissRequested_thenDismissesModalAndReleasesChildRouter() throws {
        let rootViewController = ViewControllerSpy()
        let contentAssembler = StoredPaymentMethodContentAssemblerSpy(router: RouterMock())
        let sut = PreselectedPaymentMethodRouter(
            viewController: rootViewController,
            paymentMethodListAssembler: PaymentMethodListAssemblerProtocolMock(),
            componentContainerAssembler: ComponentContainerAssemblerProtocolMock(),
            storedPaymentMethodContentAssembler: contentAssembler,
            theme: .default
        )
        sut.present(component: PaymentComponentTestData.visa.paymentComponent)
        try #require(sut.childRouter != nil)

        sut.dismissStoredPaymentMethodContent()

        #expect(rootViewController.dismissCallsCount == 1)
        #expect(sut.childRouter == nil)
    }

    // MARK: - Show All Payment Methods Tests

    @Test("PaymentComponent - show all payment methods presents payment method list")
    func paymentComponent_showAllPaymentMethods_presentsPaymentMethodList() throws {
        // Given
        let mockedRouter = PreselectedPaymentMethodRoutingMock()
        let (preSelectedViewController, _, _) = makeSUT(mockedRouter: mockedRouter, component: PaymentComponentTestData.visa.paymentComponent)

        // When - user requests to see all payment methods
        preSelectedViewController.load()
        try preSelectedViewController.showAllPaymentMethods()
        
        // Then - verify payment method list is presented
        #expect(mockedRouter.presentPaymentMethodListCallsCount == 1)
        #expect(mockedRouter.presentComponentCallsCount == 0)
    }

    @Test("PaymentComponent - show all payment methods button uses the localization provider override")
    func paymentComponent_withLocalizationProvider_showAllPaymentMethodsButtonUsesOverride() throws {
        // Given
        let provider = PreselectedPaymentMethodLocalizationProviderMock(values: [
            .dropinPreselectedPaymentMethodOtherPaymentMethodsButtonLabel: "See all payment methods"
        ])
        let (preSelectedViewController, _, _) = makeSUT(
            component: PaymentComponentTestData.visa.paymentComponent,
            localizationProvider: provider
        )

        // When
        preSelectedViewController.load()

        // Then
        try #expect(preSelectedViewController.showAllPaymentMethodsButtonText == "See all payment methods")
    }

    // MARK: - Sending event on didLoad

    @Test("On preselected payment method load - we send an info event on load")
    func paymentComponent_onLoad_sendsInfoEvent() throws {
        // Given
        let (preSelectedViewController, _, analyticsProviderMock) = makeSUT(component: PaymentComponentTestData.visa.paymentComponent)

        preSelectedViewController.load()

        // Then - verify info event is sent on load
        #expect(analyticsProviderMock.infos.count == 1)
        let infoEvent = try #require(analyticsProviderMock.infos.first)
        #expect(infoEvent.component == "dropin")
        #expect(infoEvent.type == AnalyticsEventInfo.InfoType.rendered)
    }

    // MARK: - Cancel Tests

    @Test("Closing the drop in from the preselected payment method notifies the merchant and dismisses the whole drop in.")
    func cancel_shouldCancelAndDismissTheDropIn() {
        // Given
        let (preSelectedViewController, dropInFlowManagerMock, _) = makeSUT(component: PaymentComponentTestData.visa.paymentComponent)
        preSelectedViewController.load()

        // When
        preSelectedViewController.cancel()

        // Then
        #expect(dropInFlowManagerMock.cancelAndDismissDropInCallsCount == 1)
        #expect(dropInFlowManagerMock.discardPendingSubmissionCallsCount == 0)
    }

    @Test("A cancellation reported by the payment method keeps the shopper on the preselected payment method.")
    func didFail_givenCancellation_shouldDiscardThePendingSubmissionWithoutClosingTheDropIn() throws {
        // Given
        let component = makeGenericComponent()
        let (preSelectedViewController, dropInFlowManagerMock, _) = makeSUT(component: component)
        preSelectedViewController.load()

        // When
        try preSelectedViewController.failPayment(with: ComponentError.cancelled, from: component)

        // Then
        #expect(dropInFlowManagerMock.discardPendingSubmissionCallsCount == 1)
        #expect(dropInFlowManagerMock.cancelAndDismissDropInCallsCount == 0)
        #expect(dropInFlowManagerMock.failCallsCount == 0)
    }

    private func makeGenericComponent() -> PaymentComponentMock {
        let component = PaymentComponentMock(paymentMethod: PaymentComponentTestData.visa.paymentComponent.paymentMethod)
        component.shouldCallDelegateOnSubmit = false
        return component
    }

    // MARK: - Setup of the system under test

    /// A setup with the payment method router mocked to test actions made by the user for a paymentComponent that is PaymentComponent
    private func makeSUT(
        mockedRouter: PreselectedPaymentMethodRoutingMock? = nil,
        component: PaymentComponent,
        localizationProvider: (any CheckoutLocalizationProvider)? = nil
    ) -> (
        preSelectedViewController: PreSelectedPaymentViewControllerProxy,
        dropInFlowManagerMock: DropInFlowManagingMock,
        analyticsProviderMock: AnalyticsProviderMock
    ) {
        let mockedRouter = mockedRouter ?? PreselectedPaymentMethodRoutingMock()
        let dropInFlowManagerMock = DropInFlowManagingMock()
        let analyticsProviderMock = AnalyticsProviderMock()
        let routerMock = RouterMock()
        var configuration = DropInConfiguration()
        configuration.localizationProvider = localizationProvider

        let viewModel = PreselectedPaymentMethodViewModel(
            component: component,
            theme: configuration.theme,
            localizationParameters: configuration.resolvedLocalizationParameters,
            showsAllPaymentMethodsButton: true,
            analyticsProvider: analyticsProviderMock,
            dropInAnalyticsConfiguration: DropInAnalyticsConfiguration(configuration: configuration),
            dropInFlowManager: dropInFlowManagerMock
        )
        let viewController = PreselectedPaymentMethodViewController(viewModel: viewModel)
        viewModel.router = mockedRouter
        routerMock.rootViewController = viewController
        let preSelectedViewController = PreSelectedPaymentViewControllerProxy(viewController: viewController)

        return (preSelectedViewController, dropInFlowManagerMock, analyticsProviderMock)
    }

    private func makeSUT(
        dropInFlowManager: DropInFlowManagingMock,
        component: PaymentComponent
    ) -> PreSelectedPaymentViewControllerProxy {
        let paymentMethodListAssemblerMock = PaymentMethodListAssemblerProtocolMock()
        let componentContainerAssemblerMock = ComponentContainerAssemblerProtocolMock()
        let componentContainerRouterMock = RouterMock()
        componentContainerRouterMock.rootViewController = UIViewController()
        componentContainerAssemblerMock.resolveComponentContainerRouterReturnValue = componentContainerRouterMock

        let assembler = PreselectedPaymentMethodAssembler(
            paymentMethodListAssembler: paymentMethodListAssemblerMock,
            componentContainerAssembler: componentContainerAssemblerMock,
            storedPaymentMethodContentAssembler: StoredPaymentMethodContentAssemblerSpy(router: RouterMock()),
            showsAllPaymentMethodsButton: true,
            configuration: .init(),
            dropInFlowManager: dropInFlowManager,
            partialPaymentDelegate: nil,
            analyticsProvider: AnalyticsProviderMock()
        )

        let router = assembler.resolvePreselectedPaymentMethodRouter(
            component: component,
            title: "Test Title"
        )

        return PreSelectedPaymentViewControllerProxy(viewController: router.rootViewController)
    }

    // MARK: - SUT: (ViewControllerProxy)

    /// A view controller proxy to `inspect/perform actions` on the view.
    /// The assumption is that the viewcontroller will be PreSelectedPaymentMethodViewController
    @MainActor
    struct PreSelectedPaymentViewControllerProxy {
        let viewController: UIViewController

        // MARK: - Readable UI accessors

        private var preselectedViewController: PreselectedPaymentMethodViewController {
            get throws {
                try #require(viewController as? PreselectedPaymentMethodViewController)
            }
        }

        func load() {
            viewController.loadViewIfNeeded()
        }

        var primaryTitleText: String {
            get throws {
                try preselectedViewController.viewModel.header.title
            }
        }

        var subTitleText: String {
            get throws {
                try preselectedViewController.viewModel.header.subtitle
            }
        }

        var submitButtonText: String {
            get throws {
                try preselectedViewController.viewModel.submitButtonTitle
            }
        }

        var showAllPaymentMethodsButtonText: String {
            get throws {
                try preselectedViewController.viewModel.showAllPaymentMethodsButtonTitle
            }
        }

        var isLoading: Bool {
            get throws {
                try preselectedViewController.viewModel.isLoading
            }
        }

        // MARK: - User Actions

        func submitPayment() throws {
            try preselectedViewController.viewModel.submitPayment()
        }

        func completePayment(from component: PaymentComponent) throws {
            let details = GenericPaymentDetails(type: component.paymentMethod.type)
            let data = PaymentComponentData(paymentMethodDetails: details, order: nil)
            try preselectedViewController.viewModel.didSubmit(data, from: component)
        }

        func failPayment(with error: Error, from component: PaymentComponent) throws {
            try preselectedViewController.viewModel.didFail(with: error, from: component)
        }

        func showAllPaymentMethods() throws {
            try preselectedViewController.viewModel.showAllPaymentMethods()
        }

        func cancel() {
            let cancelButton = viewController.navigationItem.leftBarButtonItem
            _ = cancelButton?.target?.perform(cancelButton?.action)
        }
    }

    // MARK: - Test data
    
    enum PaymentComponentTestData: CaseIterable {
        // PrsentableComponent
        case visa
        case visaWithoutAmount
        case visaWithZeroAmount

        case bcmc

        /// PaymentInitiable
        case initiableBCMC

        @MainActor
        var paymentComponent: PaymentComponent {
            switch self {
            case .visa:
                let storedCardPaymentMethod = try! AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
                return StoredCardSecurityCodeComponent(
                    storedCardPaymentMethod: storedCardPaymentMethod,
                    context: Dummy.context(with: Amount(value: 100, currencyCode: "EUR")),
                    theme: CheckoutTheme()
                )

            case .visaWithoutAmount:
                let storedCardPaymentMethod = try! AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
                return StoredCardSecurityCodeComponent(
                    storedCardPaymentMethod: storedCardPaymentMethod,
                    context: Dummy.context(with: nil),
                    theme: CheckoutTheme()
                )

            case .visaWithZeroAmount:
                let storedCardPaymentMethod = try! AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
                return StoredCardSecurityCodeComponent(
                    storedCardPaymentMethod: storedCardPaymentMethod,
                    context: Dummy.context(with: Amount(value: 0, currencyCode: "EUR")),
                    theme: CheckoutTheme()
                )

            case .bcmc:
                let paymentMethod = try! AdyenCoder.decode(storedBcmcDictionary) as StoredBCMCPaymentMethodModel
                return StoredPaymentMethodComponent(
                    paymentMethod: paymentMethod,
                    context: Dummy.context
                )

            case .initiableBCMC:
                let paymentMethod = try! AdyenCoder.decode(storedBcmcDictionary) as StoredBCMCPaymentMethodModel
                return PaymentComponentMock(paymentMethod: paymentMethod)
            }
        }

        var expectedTitle: String {
            switch self {
            case .visa, .visaWithoutAmount, .visaWithZeroAmount: "\(String.Adyen.securedString)1111"
            case .bcmc, .initiableBCMC: "\(String.Adyen.securedString)4449"
            }
        }

        var expectedSubTitleText: String {
            switch self {
            case .visa: "Use VISA to pay €1.00"
            case .visaWithoutAmount: "Use VISA to pay"
            case .visaWithZeroAmount: "Use VISA to save details"
            case .bcmc, .initiableBCMC: "Use Maestro to pay €1.00"
            }
        }

        var submitButtonText: String {
            switch self {
            case .visa, .visaWithoutAmount: "Use VISA"
            case .visaWithZeroAmount: "Save details"
            case .bcmc, .initiableBCMC: "Use Maestro"
            }
        }

        var showAllPaymentMethodsButtonText: String {
            "Other payment solutions"
        }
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

private final class PreselectedPaymentMethodLocalizationProviderMock: CheckoutLocalizationProvider {

    private let values: [CheckoutLocalizationKey: String]

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        values[key]
    }
}
