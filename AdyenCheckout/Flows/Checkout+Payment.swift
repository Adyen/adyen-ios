//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenDropIn
import Foundation

extension Checkout {

    /// The regular and stored payment methods available for this checkout.
    ///
    /// Entries are returned in response order and keep the same `id` values for the lifetime of this
    /// ``Checkout`` instance. Pass an entry from ``PaymentMethods/regular`` or ``PaymentMethods/stored``
    /// to ``isPaymentMethodAvailable(for:)`` or ``createPaymentComponent(for:)``.
    public var paymentMethods: PaymentMethods {
        core.publicPaymentMethods
    }

    /// Returns whether a payment method from this checkout can be used on the current device.
    ///
    /// Lookup matches by `paymentMethod.id` against this checkout's payment methods. Use this to decide
    /// whether to show a payment method before creating its component. Payment methods without device or
    /// configuration requirements are available when supported; gift cards are not yet supported and return `false`.
    /// The result is a snapshot: device or wallet state can change afterwards.
    ///
    /// ```swift
    /// if let applePay = checkout.paymentMethods.regular.first(where: { $0.type == .applePay }),
    ///    checkout.isPaymentMethodAvailable(for: applePay) {
    ///     let component = try checkout.createPaymentComponent(for: applePay)
    /// }
    /// ```
    ///
    /// - Parameter paymentMethod: A payment method from this checkout's ``paymentMethods``.
    /// - Returns: `true` if a component can be created for the payment method; `false` if its `id` is not
    ///   found in this checkout's payment methods, the payment method is not supported (such as gift cards),
    ///   or the device or configuration doesn't meet its requirements.
    public func isPaymentMethodAvailable(for paymentMethod: any PaymentMethod) -> Bool {
        core.isPaymentMethodAvailable(for: paymentMethod)
    }

    /// Creates a payment component for a payment method from this checkout.
    ///
    /// Lookup resolves the entry in this checkout's payment methods by `paymentMethod.id` only, so
    /// multiple entries sharing a `type` (such as split credit and debit cards) can be selected independently.
    ///
    /// - Parameter paymentMethod: A regular or stored payment method from this checkout's ``paymentMethods``.
    /// - Returns: A configured ``CheckoutPaymentComponent``.
    /// - Throws: ``CheckoutError`` with code ``CheckoutError/Code/paymentMethodFailure`` if `paymentMethod.id`
    ///   is not found in this checkout's payment methods (for example, an entry from another ``Checkout`` instance),
    ///   if the payment method is not supported (such as gift cards), or if it cannot be initialized on this device;
    ///   or ``CheckoutError/Code/invalidConfiguration`` if required component configuration is missing or invalid.
    public func createPaymentComponent(for paymentMethod: any PaymentMethod) throws -> CheckoutPaymentComponent {
        do {
            return try core.createPaymentComponent(for: paymentMethod)
        } catch {
            throw CheckoutError(error: error)
        }
    }

    /// Creates a Drop-in component with all available supported payment methods.
    ///
    /// Each call returns a new Drop-in component.
    ///
    /// - Returns: A configured ``CheckoutDropInComponent``.
    /// - Throws: ``CheckoutError`` with code ``CheckoutError/Code/paymentMethodFailure`` if no supported
    ///   payment method can be assembled.
    public func createDropIn() throws -> CheckoutDropInComponent {
        do {
            return try core.createDropIn()
        } catch {
            throw CheckoutError(error: error, fallback: .paymentMethodFailure)
        }
    }
}
