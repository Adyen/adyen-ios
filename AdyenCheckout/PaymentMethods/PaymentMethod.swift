//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A payment method available in a checkout session.
///
/// Each payment method is identified by an opaque ``id``.
/// Use this value when checking availability or creating a payment component through ``Checkout``.
public protocol PaymentMethod: Sendable {

    /// An opaque identifier for this payment method.
    ///
    /// For regular payment methods, this is a random UUID generated when the checkout is created.
    /// It remains stable for the lifetime of that checkout instance, but differs across checkouts.
    /// For stored payment methods, this is the backend identifier of the stored payment method.
    var id: String { get }

    /// The type of payment method, such as `.scheme`, `.ideal`, or `.applePay`.
    var type: PaymentMethodType { get }

    /// The display name of the payment method, such as `"Credit Card"` or `"iDEAL"`.
    var name: String { get }
}

/// A regular (non-stored) payment method available in a checkout.
public protocol RegularPaymentMethod: PaymentMethod {}

/// A payment method that has been stored for reuse in a checkout.
public protocol StoredPaymentMethod: PaymentMethod {}
