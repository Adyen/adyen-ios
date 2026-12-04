//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The values returned by the backend in the `configuration` of a payment method that apply to any payment method.
///
/// Values that only apply to a specific payment method, such as the Cash App Pay `clientId`,
/// are decoded by that payment method instead.
internal struct PaymentMethodConfiguration: Equatable {

    /// The disclaimer to show together with the payment method.
    internal var disclaimer: PaymentMethodDisclaimer?

    internal init(disclaimer: PaymentMethodDisclaimer? = nil) {
        self.disclaimer = disclaimer
    }

    /// Whether there are no values to carry.
    internal var isEmpty: Bool {
        disclaimer == nil
    }
}

// MARK: - Coding

extension PaymentMethodConfiguration {

    /// Reads the values from the `configuration` of a payment method.
    ///
    /// Missing or invalid values are left empty, so they never fail the decoding of the payment method.
    ///
    /// - Parameter decoder: The decoder of the payment method.
    internal init(from decoder: Decoder) {
        guard let container = try? decoder.container(keyedBy: CodingKeys.self),
              let configuration = try? container.nestedContainer(keyedBy: Keys.self, forKey: .configuration) else {
            self.init()
            return
        }

        self.init(disclaimer: PaymentMethodDisclaimer(from: configuration))
    }

    /// Writes the values to the `configuration` of a payment method,
    /// next to any configuration values the payment method encodes itself.
    ///
    /// - Parameter encoder: The encoder of the payment method.
    internal func encode(to encoder: Encoder) throws {
        guard !isEmpty else { return }

        var container = encoder.container(keyedBy: CodingKeys.self)
        var configuration = container.nestedContainer(keyedBy: Keys.self, forKey: .configuration)
        try disclaimer?.encode(to: &configuration)
    }

    private enum CodingKeys: String, CodingKey {
        case configuration
    }

    /// The keys within the `configuration` of a payment method.
    internal enum Keys: String, CodingKey {
        case disclaimerMessage
        case disclaimerLinkText
        case disclaimerLink
    }
}

// MARK: - Payment Method

public extension PaymentMethod {

    /// The disclaimer returned by the backend in the `configuration` of the payment method, if any.
    ///
    /// Show it together with the payment method when not using Drop-in, which shows it automatically.
    /// It is only available on payment methods decoded as part of ``PaymentMethods``.
    var disclaimer: PaymentMethodDisclaimer? {
        (self as? PaymentMethodConfigurationProviding)?.sharedConfiguration.disclaimer
    }
}

/// A payment method that carries the values returned in its `configuration` that apply to any payment method.
internal protocol PaymentMethodConfigurationProviding {

    /// The values decoded from the `configuration` of the payment method that apply to any payment method.
    var sharedConfiguration: PaymentMethodConfiguration { get set }
}

// MARK: - Conformances

extension ACHDirectDebitPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredACHDirectDebitPaymentMethod: PaymentMethodConfigurationProviding {}
extension AffirmPaymentMethod: PaymentMethodConfigurationProviding {}
extension ApplePayPaymentMethod: PaymentMethodConfigurationProviding {}
extension AtomePaymentMethod: PaymentMethodConfigurationProviding {}
extension BACSDirectDebitPaymentMethod: PaymentMethodConfigurationProviding {}
extension BCMCPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredBCMCPaymentMethod: PaymentMethodConfigurationProviding {}
extension BLIKPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredBLIKPaymentMethod: PaymentMethodConfigurationProviding {}
extension BoletoPaymentMethod: PaymentMethodConfigurationProviding {}
extension CardPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredCardPaymentMethod: PaymentMethodConfigurationProviding {}
extension CashAppPayPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredCashAppPayPaymentMethod: PaymentMethodConfigurationProviding {}
extension DokuPaymentMethod: PaymentMethodConfigurationProviding {}
extension EContextPaymentMethod: PaymentMethodConfigurationProviding {}
extension GiftCardPaymentMethod: PaymentMethodConfigurationProviding {}
extension InstantPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredInstantPaymentMethod: PaymentMethodConfigurationProviding {}
extension IssuerListPaymentMethod: PaymentMethodConfigurationProviding {}
extension MBWayPaymentMethod: PaymentMethodConfigurationProviding {}
extension MealVoucherPaymentMethod: PaymentMethodConfigurationProviding {}
extension OnlineBankingPaymentMethod: PaymentMethodConfigurationProviding {}
extension PayByBankUSPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredPayByBankUSPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredPayPalPaymentMethod: PaymentMethodConfigurationProviding {}
extension PayToPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredPayToPaymentMethod: PaymentMethodConfigurationProviding {}
extension QiwiWalletPaymentMethod: PaymentMethodConfigurationProviding {}
extension SEPADirectDebitPaymentMethod: PaymentMethodConfigurationProviding {}
extension TwintPaymentMethod: PaymentMethodConfigurationProviding {}
extension StoredTwintPaymentMethod: PaymentMethodConfigurationProviding {}
extension UPIPaymentMethod: PaymentMethodConfigurationProviding {}
extension WeChatPayPaymentMethod: PaymentMethodConfigurationProviding {}
