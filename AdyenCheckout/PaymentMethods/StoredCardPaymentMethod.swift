//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A stored card payment method.
public struct StoredCardPaymentMethod: StoredPaymentMethod {

    /// An opaque identifier for this stored payment method.
    ///
    /// This equals the backend identifier of the stored payment method.
    public let id: String

    /// The type of payment method (for example, `.scheme`).
    public let type: PaymentMethodType

    /// The display name of the stored card payment method.
    public let name: String

    /// The brand identifier of the stored card, such as `"visa"`, `"mc"`, or `"bcmc"`.
    public let brand: String

    /// The last four digits of the stored card number.
    public let lastFour: String

    /// The expiry month of the stored card.
    public let expiryMonth: String

    /// The expiry year of the stored card.
    public let expiryYear: String
}

extension StoredCardPaymentMethodModel: StoredPaymentMethodConvertible {

    internal func makePublic(id: String) -> any StoredPaymentMethod {
        StoredCardPaymentMethod(
            id: id,
            type: type,
            name: name,
            brand: brand.rawValue,
            lastFour: lastFour,
            expiryMonth: expiryMonth,
            expiryYear: expiryYear
        )
    }
}

extension StoredBCMCPaymentMethodModel: StoredPaymentMethodConvertible {

    internal func makePublic(id: String) -> any StoredPaymentMethod {
        StoredCardPaymentMethod(
            id: id,
            type: .scheme,
            name: name,
            brand: "bcmc",
            lastFour: lastFour,
            expiryMonth: expiryMonth,
            expiryYear: expiryYear
        )
    }
}
