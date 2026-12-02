//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import AdyenComponents
import AdyenDropIn
import AdyenSession
import Foundation

@MainActor
package protocol CheckoutCoreProtocol: AnyObject {
    var session: SessionProtocol? { get }

    var paymentMethods: PaymentMethodsModel? { get }

    var publicPaymentMethods: PaymentMethods { get }

    func handle(action: Action)

    func isPaymentMethodAvailable(for paymentMethod: any PaymentMethod) -> Bool

    func createPaymentComponent(for paymentMethod: any PaymentMethod) throws -> CheckoutPaymentComponent

    func createDropIn() throws -> CheckoutDropInComponent
}

@MainActor
package final class CheckoutCore: CheckoutCoreProtocol {

    package let paymentMethods: PaymentMethodsModel?
    package let publicPaymentMethods: PaymentMethods
    package let session: SessionProtocol?
    private let paymentMethodRegistry: [String: any PaymentMethodModel]

    package let configuration: CheckoutConfiguration
    package let adyenContext: AdyenContext
    package let resultCallbacks: any CheckoutResultCallbacks
    package let callbackHandler: any CheckoutCallbackHandling
    package let additionalCallbacks: AdditionalCallbacksStore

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
        self.paymentMethods = resolvedPaymentMethods
        let mapped = PaymentMethodMapper.map(resolvedPaymentMethods)
        self.publicPaymentMethods = mapped.paymentMethods
        self.paymentMethodRegistry = mapped.registry
        self.adyenContext = adyenContext
        self.resultCallbacks = resultCallbacks
        self.callbackHandler = callbackHandler
        self.additionalCallbacks = additionalCallbacks
    }

    deinit {
        submitTask?.cancel()
        additionalDetailsTask?.cancel()
    }

    package func paymentMethodModel(for id: String) -> (any PaymentMethodModel)? {
        paymentMethodRegistry[id]
    }

    package func isPaymentMethodAvailable(for paymentMethod: any PaymentMethod) -> Bool {
        guard let model = paymentMethodModel(for: paymentMethod.id) else { return false }

        return CheckoutComponentBuilder.isAvailable(
            forAnyPaymentMethod: model,
            configuration: configuration
        )
    }

    package func createPaymentComponent(for paymentMethod: any PaymentMethod) throws -> CheckoutPaymentComponent {
        guard let model = paymentMethodModel(for: paymentMethod.id) else {
            throw CheckoutError(
                code: .paymentMethodFailure,
                message: "Payment method with id \(paymentMethod.id) was not found in the current payment methods."
            )
        }

        let paymentComponent = try CheckoutComponentBuilder.build(
            forAnyPaymentMethod: model,
            configuration: configuration,
            policy: .components(configuration),
            sessionConfiguration: session?.componentConfiguration,
            additionalCallbacks: additionalCallbacks,
            context: adyenContext
        )
        paymentComponent.delegate = self
        return CheckoutPaymentComponent(paymentComponent: paymentComponent)
    }

    package func handle(action: Action) {
        actionHandlingComponent.handle(action)
    }
}
