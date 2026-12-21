//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenComponents
import AdyenSession
#if canImport(AdyenActions)
    import AdyenActions
#endif
#if canImport(AdyenDropIn)
    import AdyenDropIn
#endif
import Foundation

@MainActor
package protocol CheckoutCoreProtocol: AnyObject {
    var session: SessionProtocol? { get }

    var paymentMethods: PaymentMethods { get }

    #if canImport(AdyenActions)
        func handle(action: Action)
    #endif

    func isPaymentMethodAvailable(for paymentMethod: any PaymentMethod) -> Bool

    func createPaymentComponent(for paymentMethod: any PaymentMethod) throws -> CheckoutPaymentComponent

    #if canImport(AdyenDropIn)
        func createDropIn() throws -> CheckoutDropInComponent
    #endif
}

@MainActor
package final class CheckoutCore: CheckoutCoreProtocol {

    internal let paymentMethodsModel: PaymentMethodsModel?
    package let paymentMethods: PaymentMethods
    package let session: SessionProtocol?
    internal let modelLookup: [String: any PaymentMethodModel]

    package let configuration: CheckoutConfiguration
    package let adyenContext: AdyenContext
    package let resultCallbacks: any CheckoutResultCallbacks
    package let callbackHandler: any CheckoutCallbackHandling
    package let additionalCallbacks: AdditionalCallbacksStore

    #if canImport(AdyenActions)
        internal lazy var actionComponentConfiguration: CheckoutActionComponent.Configuration = {
            var authenticationConfiguration: AuthenticationConfiguration = configuration.configuration(
                for: .threeDS2,
                defaultValue: AuthenticationConfiguration(theme: configuration.theme)
            )
            authenticationConfiguration.localizationParameters = configuration.resolvedCheckoutLocalizationParameters(
                mergingExistingParameters: authenticationConfiguration.localizationParameters
            )

            return CheckoutActionComponent.Configuration(
                localizationParameters: configuration.resolvedCheckoutLocalizationParameters(),
                theme: configuration.theme,
                authentication: authenticationConfiguration,
                twint: configuration.configuration(for: .twint)
            )
        }()

        internal lazy var actionHandlingComponent: ActionHandlingComponent = {
            let actionHandlingComponent = CheckoutActionComponent(
                context: adyenContext,
                configuration: actionComponentConfiguration
            )
            actionHandlingComponent.delegate = self
            actionHandlingComponent.actionPresentationDelegate = self
            return actionHandlingComponent
        }()
    #endif

    internal var submitTask: Task<Void, Never>?
    internal var additionalDetailsTask: Task<Void, Never>?

    internal weak var pendingPaymentComponent: (any PaymentComponent)?
    internal weak var pendingDropInComponent: (any AnyDropInComponent)?

    package init(
        configuration: CheckoutConfiguration,
        session: SessionProtocol? = nil,
        paymentMethods: PaymentMethodsModel? = nil,
        adyenContext: AdyenContext,
        resultCallbacks: any CheckoutResultCallbacks,
        callbackHandler: any CheckoutCallbackHandling,
        additionalCallbacks: AdditionalCallbacksStore = .init()
    ) {
        self.configuration = configuration
        self.session = session
        let resolvedPaymentMethods = paymentMethods ?? session?.state.paymentMethods
        self.paymentMethodsModel = resolvedPaymentMethods
        let mapped = PaymentMethodMapper.map(resolvedPaymentMethods)
        self.paymentMethods = mapped.paymentMethods
        self.modelLookup = mapped.modelLookup
        self.adyenContext = adyenContext
        self.resultCallbacks = resultCallbacks
        self.callbackHandler = callbackHandler
        self.additionalCallbacks = additionalCallbacks
    }

    deinit {
        submitTask?.cancel()
        additionalDetailsTask?.cancel()
    }

    package func isPaymentMethodAvailable(for paymentMethod: any PaymentMethod) -> Bool {
        guard let model = modelLookup[paymentMethod.id] else { return false }

        return CheckoutComponentBuilder.isAvailable(
            for: model,
            configuration: configuration
        )
    }

    package func createPaymentComponent(for paymentMethod: any PaymentMethod) throws -> CheckoutPaymentComponent {
        guard let model = modelLookup[paymentMethod.id] else {
            throw CheckoutError(
                code: .paymentMethodFailure,
                message: "Payment method with id \(paymentMethod.id) was not found in the current payment methods."
            )
        }

        let paymentComponent = try CheckoutComponentBuilder.build(
            for: model,
            configuration: configuration,
            policy: .components(configuration),
            sessionConfiguration: session?.componentConfiguration,
            additionalCallbacks: additionalCallbacks,
            context: adyenContext
        )
        paymentComponent.delegate = self
        return CheckoutPaymentComponent(paymentComponent: paymentComponent)
    }

    #if canImport(AdyenActions)
        package func handle(action: Action) {
            actionHandlingComponent.handle(action)
        }
    #endif
}
