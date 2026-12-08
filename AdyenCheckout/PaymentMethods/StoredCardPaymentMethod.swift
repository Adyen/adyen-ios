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

    /// The brand identifier of the stored card, such as `.visa`, `.masterCard`, or `.bcmc`.
    public let brand: CardBrand

    /// The last four digits of the stored card number.
    public let lastFour: String

    /// The expiry month of the stored card.
    public let expiryMonth: String

    /// The expiry year of the stored card.
    public let expiryYear: String
    internal init(_ model: StoredCardPaymentMethodModel) {
        self.id = model.identifier
        self.type = model.type
        self.name = model.name
        self.brand = model.brand
        self.lastFour = model.lastFour
        self.expiryMonth = model.expiryMonth
        self.expiryYear = model.expiryYear
    }
}
