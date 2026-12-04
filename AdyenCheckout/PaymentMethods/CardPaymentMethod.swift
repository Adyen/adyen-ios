//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A regular card payment method.
public struct CardPaymentMethod: RegularPaymentMethod {

    /// An opaque identifier for this payment method.
    ///
    /// This is a random UUID generated when the checkout is created.
    /// It remains stable for the lifetime of that checkout instance, but differs across checkouts.
    public let id: String

    /// The type of payment method (for example, `.scheme`).
    public let type: PaymentMethodType

    /// The display name of the card payment method, such as `"Credit Card"` or `"Debit Card"`.
    public let name: String

    /// The supported card brand identifiers in response order, such as `"visa"` and `"mc"`.
    public let brands: [String]

    /// The card funding source when split card funding sources are enabled (for example, `"credit"` or `"debit"`),
    /// or `nil` when not specified.
    public let fundingSource: String?
}

extension CardPaymentMethodModel: RegularPaymentMethodConvertible {

    internal func makePublic(id: String) -> any RegularPaymentMethod {
        CardPaymentMethod(
            id: id,
            type: type,
            name: name,
            brands: brands.map(\.rawValue),
            fundingSource: fundingSource?.rawValue
        )
    }
}
