//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The result code of a payment, as returned by Adyen's servers.
///
/// You get the result code in the `resultCode` property of `CheckoutResult` or `AdvancedCheckoutResult` when a payment
/// completes. Compare it with the static properties, such as ``authorised``, to decide what to show the shopper.
public struct CheckoutResultCode: RawRepresentable, Hashable, Decodable, Sendable {

    /// The raw value as returned in the `resultCode` field of the response.
    public let rawValue: String

    /// Creates a result code with the given raw value.
    /// - Parameter rawValue: The raw value as returned in the `resultCode` field of the response.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    // MARK: - Coding

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    // MARK: - Known result codes

    /// The 3D Secure 2 authentication finished.
    public static let authenticationFinished = CheckoutResultCode(rawValue: "AuthenticationFinished")

    /// The payment does not require 3D Secure 2 authentication.
    public static let authenticationNotRequired = CheckoutResultCode(rawValue: "AuthenticationNotRequired")

    /// The payment was authorised.
    public static let authorised = CheckoutResultCode(rawValue: "Authorised")

    /// The payment was refused.
    public static let refused = CheckoutResultCode(rawValue: "Refused")

    /// The final result of the payment is not available yet.
    public static let pending = CheckoutResultCode(rawValue: "Pending")

    /// The payment was cancelled.
    public static let cancelled = CheckoutResultCode(rawValue: "Cancelled")

    /// An error occurred while the payment was processed.
    public static let error = CheckoutResultCode(rawValue: "Error")

    /// The payment request was received, and the final result is not available yet.
    public static let received = CheckoutResultCode(rawValue: "Received")

    /// The shopper needs to be redirected to complete the payment.
    public static let redirectShopper = CheckoutResultCode(rawValue: "RedirectShopper")

    /// The issuer requires the 3D Secure 2 device fingerprint of the shopper.
    public static let identifyShopper = CheckoutResultCode(rawValue: "IdentifyShopper")

    /// The issuer requires a 3D Secure 2 challenge.
    public static let challengeShopper = CheckoutResultCode(rawValue: "ChallengeShopper")

    /// A voucher or QR code needs to be presented to the shopper.
    public static let presentToShopper = CheckoutResultCode(rawValue: "PresentToShopper")
}

package extension CheckoutResultCode {

    /// Whether this result code represents a successful terminal outcome for the shopper.
    ///
    /// Used by components with suspend/resume semantics (e.g., Apple Pay) to decide
    /// whether to present the success or failure animation when the flow completes.
    var isSuccessful: Bool {
        [.authorised, .received, .pending].contains(self)
    }
}
