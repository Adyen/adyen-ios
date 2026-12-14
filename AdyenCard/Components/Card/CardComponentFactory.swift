//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen

/// Factory for creating card payment components.
@MainActor
package struct CardComponentFactory: PaymentComponentFactory {
    
    package typealias Method = CardPaymentMethodModel
    package typealias Configuration = CardConfiguration
    package typealias Component = CardComponent
    package typealias Callbacks = CardCallbacks

    package init() {}

    /// Creates a card payment component.
    ///
    /// - Parameters:
    ///   - paymentMethod: The payment method for the component.
    ///   - context: The context object.
    ///   - configuration: The configuration for the component.
    ///   - callbacks: The card callbacks, including any address callbacks.
    /// - Returns: A configured card component.
    package func create(
        with paymentMethod: CardPaymentMethodModel,
        context: AdyenContext,
        configuration: CardConfiguration,
        callbacks: CardCallbacks?
    ) -> CardComponent {
        CardComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: configuration.applying(paymentMethod),
            callbacks: callbacks ?? .init()
        )
    }

    /// Combines the card callbacks with the separately supplied address callbacks.
    ///
    /// Returns card callbacks even when the merchant supplied only address callbacks.
    package func callbacks(from store: AdditionalCallbacksStore) -> CardCallbacks? {
        var callbacks = store.callbacks(of: CardCallbacks.self) ?? .init()
        callbacks.addressCallbacks = store.callbacks(of: AddressCallbacks.self)
        return callbacks
    }
    
    package func defaultConfiguration() -> CardConfiguration {
        CardConfiguration()
    }

    package func isAvailable(
        for _: Method,
        configuration _: Configuration
    ) -> Bool {
        true
    }
}
