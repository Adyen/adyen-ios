//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation
#if canImport(AdyenDropIn)
    import AdyenDropIn
#endif
#if canImport(AdyenUI)
    import AdyenUI
#endif

/// A configuration container for customizing the behavior of Drop-in and individual components.
///
/// `CheckoutConfiguration` is the central entry point for defining custom behavior in your integration.
/// It customizes component behavior by allowing you to:
/// - Supply component-specific `CheckoutComponentConfiguration` instances.
/// - Control presentation options such as whether to show the default submit button.
///
/// You can add component configurations using a Swift DSL, enabling a declarative setup of your integration.
///
/// For example:
/// ```swift
/// let configuration = try CheckoutConfiguration(
///     environment: .test,
///     clientKey: "<client-key>"
/// ) {
///     CardConfiguration()
///     ApplePayConfiguration()
/// }
/// ```
///
public struct CheckoutConfiguration {
    
    package var showsSubmitButton: Bool = true
    
    package var configurations: [CheckoutComponentType: CheckoutComponentConfiguration]

    #if canImport(AdyenDropIn)
        package var dropInConfiguration: DropInConfiguration
    #endif

    package var localizationProvider: (any CheckoutLocalizationProvider)?
    package var theme: CheckoutTheme

    package let apiContext: APIContext

    package let analyticsApiContext: APIContext?

    package let analyticsConfiguration: AnalyticsConfiguration

    /// Creates a CheckoutConfiguration instance.
    /// - Parameters:
    ///   - environment: The environment to retrieve internal resources from.
    ///   - clientKey: The client key that corresponds to the web service user you will use for initiating the payment.
    ///   - content: Configuration builder to provide the desired configuration instances.
    ///   See https://docs.adyen.com/user-management/client-side-authentication for more information.
    /// - Throws: `CheckoutError` with one of the following codes if the configuration is invalid:
    ///   - ``CheckoutError/Code/invalidClientKey`` — the client key is malformed.
    ///   - ``CheckoutError/Code/invalidConfiguration`` — a component configuration (e.g. Apple Pay) is invalid.
    public init(
        environment: Environment,
        clientKey: String,
        analyticsConfiguration: AnalyticsConfiguration = .init(),
        @CheckoutConfigurationBuilder content: () throws -> CheckoutConfigurable
    ) throws {
        let apiContext = try APIContext(environment: environment, clientKey: clientKey)
        let analyticsApiContext = Self.createAnalyticsAPIContext(apiContext: apiContext)

        var configDictionary: [CheckoutComponentType: CheckoutComponentConfiguration] = [:]
        #if canImport(AdyenDropIn)
            var dropInConfiguration = DropInConfiguration()
        #endif
        let configurations: CheckoutConfigurable
        do {
            configurations = try content()
        } catch {
            throw CheckoutError(error: error, fallback: .invalidConfiguration)
        }
        let configArray = (configurations as? CompositeCheckoutConfiguration)?.configurations ?? []
        
        for configuration in configArray {
            if let configuration = configuration as? CheckoutComponentConfiguration {
                configDictionary[configuration.componentType] = configuration
            }
            #if canImport(AdyenDropIn)
                if let configuration = configuration as? DropInConfiguration {
                    dropInConfiguration = configuration
                }
            #endif
        }

        self.init(
            apiContext: apiContext,
            analyticsApiContext: analyticsApiContext,
            analyticsConfiguration: analyticsConfiguration,
            configurations: configDictionary
        )
        #if canImport(AdyenDropIn)
            self.dropInConfiguration = dropInConfiguration
        #endif
    }
    
    #if canImport(AdyenDropIn)
        internal init(
            apiContext: APIContext,
            analyticsApiContext: APIContext?,
            analyticsConfiguration: AnalyticsConfiguration,
            configurations: [CheckoutComponentType: CheckoutComponentConfiguration] = [:],
            dropInConfiguration: DropInConfiguration = .init(),
            localizationProvider: (any CheckoutLocalizationProvider)? = nil,
            theme: CheckoutTheme = .default
        ) {
            self.analyticsConfiguration = analyticsConfiguration
            self.analyticsApiContext = analyticsApiContext
            self.apiContext = apiContext
            self.configurations = configurations
            self.dropInConfiguration = dropInConfiguration
            self.localizationProvider = localizationProvider
            self.theme = theme
        }
    #else
        internal init(
            apiContext: APIContext,
            analyticsApiContext: APIContext?,
            analyticsConfiguration: AnalyticsConfiguration,
            configurations: [CheckoutComponentType: CheckoutComponentConfiguration] = [:],
            localizationProvider: (any CheckoutLocalizationProvider)? = nil,
            theme: CheckoutTheme = .default
        ) {
            self.analyticsConfiguration = analyticsConfiguration
            self.analyticsApiContext = analyticsApiContext
            self.apiContext = apiContext
            self.configurations = configurations
            self.localizationProvider = localizationProvider
            self.theme = theme
        }
    #endif
    
    internal func configuration<T: CheckoutComponentConfiguration>(
        for paymentMethod: PaymentMethodModel,
        defaultValue: @autoclosure () throws -> T
    ) throws -> T {
        if let config = configurations[.payment(paymentMethod.type)] as? T {
            return config
        }
        return try defaultValue()
    }
    
    internal func configuration<T: CheckoutComponentConfiguration>(for actionType: ActionComponentType, defaultValue: @autoclosure () -> T) -> T {
        if let config = configurations[.action(actionType)] as? T {
            return config
        }
        return defaultValue()
    }
    
    internal func configuration<T: CheckoutComponentConfiguration>(for actionType: ActionComponentType) -> T? {
        configurations[.action(actionType)] as? T
    }

    /// Resolves runtime localization parameters from the checkout-wide provider only.
    ///
    /// Checkout flows do not define component-level localization-provider precedence.
    /// Merchants configure provider-based overrides exclusively through
    /// `CheckoutConfiguration.localizationProvider(...)`.
    internal func resolvedCheckoutLocalizationParameters(
        mergingExistingParameters base: LocalizationParameters? = nil
    ) -> LocalizationParameters? {
        guard let localizationProvider else {
            return base
        }

        return (base ?? LocalizationParameters()).withProvider(localizationProvider)
    }

    package static func createAnalyticsAPIContext(
        apiContext: APIContext
    ) -> APIContext? {
        guard
            let analyticsEnvironment = (apiContext.environment as? Environment)?.toAnalyticsEnvironment(),
            let analyticsApiContext = try? APIContext(
                environment: analyticsEnvironment,
                clientKey: apiContext.clientKey
            )
        else {
            AdyenAssertion.assertionFailure(
                message: "APIClient for Analytics couldn't be created. Ensure the used environment is of type `Environment`"
            )
            return nil
        }

        return analyticsApiContext
    }
}

extension CheckoutConfiguration {
    
    /// Sets whether payment components show their own submit button.
    ///
    /// Hide the button when you want to trigger the payment yourself by calling `submit()` on the component.
    ///
    /// - Note: This applies only to components created with `createPaymentComponent`.
    ///   Drop-in ignores it and always shows the submit buttons of the components it presents.
    /// - Parameter showsSubmitButton: Whether components show their submit button. Defaults to `true`.
    /// - Returns: A modified copy of the configuration.
    public func showsSubmitButton(_ showsSubmitButton: Bool) -> Self {
        var copy = self
        copy.showsSubmitButton = showsSubmitButton
        return copy
    }

    /// Sets a custom localization provider for programmatic string overrides.
    ///
    /// The provider is called for each string the SDK renders. Return a non-`nil` value
    /// to override the default, or return `nil` to let the SDK's standard localization
    /// fallback chain handle the key (app bundle → SDK bundle → English).
    ///
    /// In checkout flows, this is the only merchant-facing provider override. Checkout
    /// resolves it into internal runtime localization parameters before constructing
    /// payment and action components.
    ///
    /// - Note: To add support for a *completely new language*, place a `.strings` or
    ///   `.xcstrings` file with `adyen.*` and `adyen_checkout_*` keys in your app bundle instead of using this provider.
    public func localizationProvider(_ localizationProvider: any CheckoutLocalizationProvider) -> Self {
        var copy = self
        copy.localizationProvider = localizationProvider
        return copy
    }

    /// Sets the theme for the checkout configuration.
    ///
    /// Use `CheckoutTheme` to provide shared checkout color overrides, such as a custom `CheckoutColors` palette.
    ///
    /// - Parameter theme: The CheckoutTheme to apply to the checkout configuration.
    /// - Returns: A modified CheckoutConfiguration with the specified theme.
    public func theme(_ theme: CheckoutTheme) -> Self {
        var copy = self
        copy.theme = theme
        return copy
    }
}
