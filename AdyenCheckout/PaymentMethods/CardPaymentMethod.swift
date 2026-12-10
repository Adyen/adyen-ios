//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A regular card payment method, including card-like methods such as Bancontact.
///
/// Check `type` to distinguish card schemes from Bancontact.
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

    /// The supported card brand identifiers in response order, such as `.visa`, `.masterCard`, and `.bcmc`.
    public let brands: [CardBrand]

    /// The card funding source when split card funding sources are enabled (for example, `.credit` or `.debit`),
    /// or `nil` when not specified.
    public let fundingSource: CardFundingSource?
}
