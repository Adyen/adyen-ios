//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The collection of regular and stored payment methods available in a checkout.
public struct PaymentMethods: Sendable {

    /// The regular payment methods in response order.
    public let regular: [any RegularPaymentMethod]

    /// The stored payment methods in response order.
    public let stored: [any StoredPaymentMethod]
}
