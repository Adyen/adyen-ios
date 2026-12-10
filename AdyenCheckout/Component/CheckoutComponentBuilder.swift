//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenCard
import AdyenComponents
import AdyenTwint
import Foundation
#if canImport(AdyenUI)
    import AdyenUI
#endif

package enum CheckoutComponentBuilder {
    
    // swiftlint:disable function_body_length
    @MainActor
    private static func buildRegular(
        for paymentMethod: PaymentMethodModel,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        sessionConfiguration: SessionComponentConfiguration? = nil,
        additionalCallbacks: AdditionalCallbacksStore = .init(),
        context: AdyenContext
    ) throws -> PaymentComponent {
        
        // Assembly layer
        switch paymentMethod {
            
        // components module
        #if canImport(AdyenComponents)
            case let blikPaymentMethod as BLIKPaymentMethodModel:
                return try createComponent(
                    using: BLIKComponentFactory(),
                    paymentMethod: blikPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
            case let achPaymentMethod as ACHDirectDebitPaymentMethodModel:
                return try createComponent(
                    using: ACHDirectDebitComponentFactory(),
                    paymentMethod: achPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
            case let bacsPaymentMethod as BACSDirectDebitPaymentMethodModel:
                return try createComponent(
                    using: BACSDirectDebitFactory(),
                    paymentMethod: bacsPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
            case let applePayPaymentMethod as ApplePayPaymentMethodModel:
                return try createComponent(
                    using: ApplePayComponentFactory(),
                    paymentMethod: applePayPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
            case let issuerListPaymentMethod as IssuerListPaymentMethodModel:
                return try createComponent(
                    using: IssuerListComponentFactory(),
                    paymentMethod: issuerListPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
            case let genericPaymentMethod as GenericPaymentMethodModel:
                return try createComponent(
                    using: GenericPaymentComponentFactory(),
                    paymentMethod: genericPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
        #endif
            
        // card module
        #if canImport(AdyenCard)
            case let cardPaymentMethod as CardPaymentMethodModel:
                return try createComponent(
                    using: CardComponentFactory(),
                    paymentMethod: cardPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
        #endif
            
        // twint module
        #if canImport(AdyenTwint)
            case let twintPaymentMethod as TwintPaymentMethodModel:
                return try createComponent(
                    using: TwintComponentFactory(),
                    paymentMethod: twintPaymentMethod,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    additionalCallbacks: additionalCallbacks,
                    context: context
                )
        #endif
        default:
            break
        }
        
        // TODO: for gift card, throw correct error code
        throw CheckoutError(code: .paymentMethodFailure, message: "Payment method \(paymentMethod.type.rawValue) is not supported.")
    }

    // swiftlint:enable function_body_length
    
    /// Builds stored payment components.
    @MainActor
    private static func buildStored(
        for storedPaymentMethod: StoredPaymentMethodModel,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        sessionConfiguration: SessionComponentConfiguration? = nil,
        context: AdyenContext
    ) throws -> PaymentComponent {
        switch storedPaymentMethod {

        #if canImport(AdyenCard)
            case let storedCard as StoredCardPaymentMethodModel:
                return try createStoredCardComponent(
                    storedPaymentMethod: storedCard,
                    configuration: configuration,
                    policy: policy,
                    sessionConfiguration: sessionConfiguration,
                    context: context
                )
        #endif

        default:
            return createStoredPaymentMethodComponent(
                storedPaymentMethod: storedPaymentMethod,
                configuration: configuration,
                policy: policy,
                context: context
            )
        }
    }

    /// Builds a component for a type-erased regular or stored payment method.
    @MainActor
    package static func build(
        for paymentMethod: PaymentMethodModel,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        sessionConfiguration: SessionComponentConfiguration? = nil,
        additionalCallbacks: AdditionalCallbacksStore = .init(),
        context: AdyenContext
    ) throws -> PaymentComponent {
        if let storedPaymentMethod = paymentMethod as? any StoredPaymentMethodModel {
            return try buildStored(
                for: storedPaymentMethod,
                configuration: configuration,
                policy: policy,
                sessionConfiguration: sessionConfiguration,
                context: context
            )
        }

        return try buildRegular(
            for: paymentMethod,
            configuration: configuration,
            policy: policy,
            sessionConfiguration: sessionConfiguration,
            additionalCallbacks: additionalCallbacks,
            context: context
        )
    }

    // swiftlint:disable function_body_length
    /// Returns whether a component can currently be built for a regular or stored payment method.
    ///
    /// The regular-method dispatch mirrors ``build(for:configuration:policy:sessionConfiguration:additionalCallbacks:context:)``.
    /// Keep the switch below in sync with the regular-method switch in
    /// `buildRegular(for:configuration:policy:sessionConfiguration:additionalCallbacks:context:)` when adding a payment method.
    @MainActor
    package static func isAvailable(
        for paymentMethod: PaymentMethodModel,
        configuration: CheckoutConfiguration
    ) -> Bool {
        // Stored methods always get a component: neither the stored card factory nor the generic stored component can fail.
        if paymentMethod is any StoredPaymentMethodModel {
            return true
        }

        switch paymentMethod {

        // components module
        #if canImport(AdyenComponents)
            case let blikPaymentMethod as BLIKPaymentMethodModel:
                return isAvailable(
                    using: BLIKComponentFactory(),
                    paymentMethod: blikPaymentMethod,
                    configuration: configuration
                )
            case let achPaymentMethod as ACHDirectDebitPaymentMethodModel:
                return isAvailable(
                    using: ACHDirectDebitComponentFactory(),
                    paymentMethod: achPaymentMethod,
                    configuration: configuration
                )
            case let bacsPaymentMethod as BACSDirectDebitPaymentMethodModel:
                return isAvailable(
                    using: BACSDirectDebitFactory(),
                    paymentMethod: bacsPaymentMethod,
                    configuration: configuration
                )
            case let applePayPaymentMethod as ApplePayPaymentMethodModel:
                return isAvailable(
                    using: ApplePayComponentFactory(),
                    paymentMethod: applePayPaymentMethod,
                    configuration: configuration
                )
            case let issuerListPaymentMethod as IssuerListPaymentMethodModel:
                return isAvailable(
                    using: IssuerListComponentFactory(),
                    paymentMethod: issuerListPaymentMethod,
                    configuration: configuration
                )
            case let genericPaymentMethod as GenericPaymentMethodModel:
                return isAvailable(
                    using: GenericPaymentComponentFactory(),
                    paymentMethod: genericPaymentMethod,
                    configuration: configuration
                )
        #endif

        // card module
        #if canImport(AdyenCard)
            case let cardPaymentMethod as CardPaymentMethodModel:
                return isAvailable(
                    using: CardComponentFactory(),
                    paymentMethod: cardPaymentMethod,
                    configuration: configuration
                )
        #endif

        // twint module
        #if canImport(AdyenTwint)
            case let twintPaymentMethod as TwintPaymentMethodModel:
                return isAvailable(
                    using: TwintComponentFactory(),
                    paymentMethod: twintPaymentMethod,
                    configuration: configuration
                )
        #endif
        default:
            return false
        }
    }

    // swiftlint:enable function_body_length

    /// Looks up the merchant's component configuration and asks the factory whether the component is available.
    ///
    /// The factory gets the merchant's configuration, or its default, as is. The settings the flow provides
    /// (session, theme, localization, build policy) only apply when the component is created.
    ///
    /// - Returns: `false` if no configuration can be found or the factory reports the component as unavailable.
    @MainActor
    internal static func isAvailable<Factory: PaymentComponentFactory>(
        using factory: Factory,
        paymentMethod: Factory.Method,
        configuration: CheckoutConfiguration
    ) -> Bool where Factory.Configuration: CheckoutComponentConfiguration {
        do {
            let componentConfiguration = try configuration.configuration(
                for: paymentMethod,
                defaultValue: factory.defaultConfiguration()
            )
            return factory.isAvailable(for: paymentMethod, configuration: componentConfiguration)
        } catch {
            adyenPrint("Payment method \(paymentMethod.type.rawValue) is unavailable:", error)
            return false
        }
    }
}

@MainActor
extension CheckoutComponentBuilder {

    /// Creates a component using the provided factory for standard payment methods.
    ///
    /// This works for all components whose configurations conform to
    /// `PaymentComponentConfiguration`.
    ///
    /// - Parameters:
    ///   - factory: The factory to use for component creation.
    ///   - paymentMethod: The payment method to create a component for.
    ///   - configuration: The checkout configuration.
    ///   - policy: The settings chosen by the flow that shows the component.
    ///   - sessionConfiguration: The session-owned settings, if the flow uses a session.
    ///   - additionalCallbacks: Additional callbacks provided, resolved by the factory.
    /// - Returns: A configured payment component.
    private static func createComponent<Factory: PaymentComponentFactory>( // swiftlint:disable:this function_parameter_count
        using factory: Factory,
        paymentMethod: Factory.Method,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        sessionConfiguration: SessionComponentConfiguration?,
        additionalCallbacks: AdditionalCallbacksStore,
        context: AdyenContext
    ) throws -> PaymentComponent where Factory.Configuration: PaymentComponentConfiguration {

        let componentConfiguration = try resolveConfiguration(
            for: paymentMethod,
            defaultValue: factory.defaultConfiguration(),
            configuration: configuration,
            sessionConfiguration: sessionConfiguration,
            policy: policy
        )

        return try factory.create(
            with: paymentMethod,
            context: context,
            configuration: componentConfiguration,
            callbacks: factory.callbacks(from: additionalCallbacks)
        )
    }

    private static func createStoredCardComponent(
        storedPaymentMethod: StoredCardPaymentMethodModel,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        sessionConfiguration: SessionComponentConfiguration?,
        context: AdyenContext
    ) throws -> PaymentComponent {
        let factory = StoredCardComponentFactory()

        let componentConfiguration = try resolveConfiguration(
            for: storedPaymentMethod,
            defaultValue: factory.defaultConfiguration(),
            configuration: configuration,
            sessionConfiguration: sessionConfiguration,
            policy: policy
        )

        return factory.create(
            with: storedPaymentMethod,
            context: context,
            configuration: componentConfiguration
        )
    }

    private static func createStoredPaymentMethodComponent(
        storedPaymentMethod: StoredPaymentMethodModel,
        configuration: CheckoutConfiguration,
        policy: ComponentBuildPolicy,
        context: AdyenContext
    ) -> PaymentComponent {
        let component = StoredPaymentMethodComponent(
            paymentMethod: storedPaymentMethod,
            context: context,
            theme: configuration.theme,
            showsSubmitButton: policy.showsSubmitButton
        )
        component.localizationParameters = configuration.resolvedCheckoutLocalizationParameters()

        return component
    }
    
    /// Looks up the merchant's component configuration, or the default, and applies the settings the flow provides.
    private static func resolveConfiguration<Configuration: PaymentComponentConfiguration>(
        for paymentMethod: PaymentMethodModel,
        defaultValue: @autoclosure () throws -> Configuration,
        configuration: CheckoutConfiguration,
        sessionConfiguration: SessionComponentConfiguration?,
        policy: ComponentBuildPolicy
    ) throws -> Configuration {

        var componentConfiguration = try configuration.configuration(
            for: paymentMethod,
            defaultValue: defaultValue()
        )

        if let sessionConfiguration {
            componentConfiguration = componentConfiguration.applying(sessionConfiguration)
        }

        componentConfiguration.theme = configuration.theme
        componentConfiguration.localizationParameters = configuration.resolvedCheckoutLocalizationParameters(
            mergingExistingParameters: componentConfiguration.localizationParameters
        )

        return componentConfiguration.applying(policy)
    }
}
