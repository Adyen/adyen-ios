//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenEncryption
import Foundation

/// Contains the details provided by the gift card component.
package struct GiftCardDetails: PartialPaymentMethodDetails {
    
    package var checkoutAttemptId: String?

    /// The payment method type.
    package let type: PaymentMethodType

    /// The encrypted card number.
    package let encryptedCardNumber: String

    /// The encrypted security code.
    package let encryptedSecurityCode: String

    /// The gift card brand.
    package let brand: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the gift card payment details.
    ///
    /// - Parameters:
    ///   - paymentMethod: The used gift card payment method.
    ///   - encryptedCardNumber: The encrypted card number.
    ///   - encryptedSecurityCode: The encrypted security code.
    package init(paymentMethod: GiftCardPaymentMethodModel, encryptedCardNumber: String, encryptedSecurityCode: String) {
        self.type = paymentMethod.type
        self.brand = paymentMethod.brand
        self.encryptedCardNumber = encryptedCardNumber
        self.encryptedSecurityCode = encryptedSecurityCode
    }
    
    /// Initializes the gift card payment details.
    ///
    /// - Parameters:
    ///   - paymentMethod: The used gift card payment method.
    ///   - encryptedCard: The encrypted card .
    package init(paymentMethod: GiftCardPaymentMethodModel, encryptedCard: CheckoutEncryptedCard) throws {
        guard let number = encryptedCard.number,
              let securityCode = encryptedCard.securityCode else { throw GiftCardComponent.Error.cardEncryptionFailed }
        
        self.type = paymentMethod.type
        self.brand = paymentMethod.brand
        self.encryptedCardNumber = number
        self.encryptedSecurityCode = securityCode
    }

    // MARK: - Encoding

    private enum CodingKeys: String, CodingKey {
        case type
        case encryptedCardNumber
        case encryptedSecurityCode
        case brand
        case sdkData
    }

}
