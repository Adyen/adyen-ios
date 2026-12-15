//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The result of a BIN lookup, passed to the `onBinLookup` callback.
public struct BinLookupData: Decodable, Equatable {

    /// The issuing country code detected from the BIN, or `nil` if not available.
    public let issuingCountryCode: String?

    /// The card brands detected from the BIN. Empty when no brands are detected.
    public let brands: [BinLookupBrand]
}

/// Describes a single card brand entry in a BIN lookup result.
public struct BinLookupBrand: Decodable, Equatable {

    /// The brand identifier, such as `"visa"` or `"mc"`.
    public let brand: String

    /// Whether your account supports the brand.
    public let supported: Bool

    /// The payment method variant, if provided by the backend.
    public let paymentMethodVariant: String?
}
