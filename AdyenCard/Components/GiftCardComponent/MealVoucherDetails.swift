//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenEncryption
import Foundation

/// Contains the details provided by the gift card component with meal voucher payment method.
package struct MealVoucherDetails: PartialPaymentMethodDetails {
    
    package var checkoutAttemptId: String?

    /// The brand of a payment method.
    internal let brand: PaymentMethodType

    /// The payment method type.
    package let type: PaymentMethodType = .mealVoucherFR

    /// The encrypted card number.
    package let encryptedCardNumber: String

    /// The encrypted security code.
    package let encryptedSecurityCode: String
    
    /// The encrypted expiration month.
    package let encryptedExpiryMonth: String?

    /// The encrypted expiration year.
    package let encryptedExpiryYear: String?
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?
    
    /// Initializes the meal voucher payment details.
    ///
    /// - Parameters:
    ///   - paymentMethod: The used gift card payment method.
    ///   - encryptedCard: The encrypted card .
    package init(paymentMethod: MealVoucherPaymentMethodModel, encryptedCard: CheckoutEncryptedCard) throws {
        guard let number = encryptedCard.number,
              let securityCode = encryptedCard.securityCode else { throw GiftCardComponent.Error.cardEncryptionFailed }

        self.brand = paymentMethod.type
        self.encryptedCardNumber = number
        self.encryptedSecurityCode = securityCode
        self.encryptedExpiryYear = encryptedCard.expiryYear
        self.encryptedExpiryMonth = encryptedCard.expiryMonth
    }
}
