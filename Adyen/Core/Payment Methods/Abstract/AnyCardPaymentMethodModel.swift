//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Any card payment method.
package protocol AnyCardPaymentMethodModel: PaymentMethodModel {
    
    /// An array containing the supported brands, such as `"mc"`, `"visa"`, `"amex"`, `"bcmc"`.
    var brands: [CardBrand] { get }
    
    /// Indicates the Card funding source.
    var fundingSource: CardFundingSource? { get }
    
}

/// The funding source of a card, such as debit or credit.
///
/// You find the funding source in the `fundingSource` property of card payment methods.
public struct CardFundingSource: RawRepresentable, Hashable, Codable, Sendable {

    /// The raw value as returned in the `/paymentMethods` response.
    public let rawValue: String

    /// Creates a funding source with the given raw value.
    /// - Parameter rawValue: The raw value as returned in the `/paymentMethods` response.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    // MARK: - Coding

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    // MARK: - Known funding sources

    /// Indicates that the card is a debit card.
    public static let debit = CardFundingSource(rawValue: "debit")

    /// Indicates that the card is a credit card.
    public static let credit = CardFundingSource(rawValue: "credit")
}
