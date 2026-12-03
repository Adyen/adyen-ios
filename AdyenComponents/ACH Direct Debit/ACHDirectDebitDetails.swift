//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import protocol Adyen.ShopperInformation

/// Contains the details supplied by the ACH Direct Debit component.
public struct ACHDirectDebitDetails: PaymentMethodDetails, ShopperInformation {
    
    @_spi(AdyenInternal)
    public var checkoutAttemptId: String?
    
    /// The payment method type.
    public let type: PaymentMethodType

    /// The name of the bank account holder.
    public let holderName: String

    /// The encrypted bank account number (without separators).
    public let encryptedBankAccountNumber: String

    /// The encrypted bank routing number of the account.
    public let encryptedBankRoutingNumber: String?
    
    /// The shopper's billing address.
    public let billingAddress: PostalAddress?
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    public var sdkData: String?
    
    /// Initializes the ACH Direct Debit details.
    /// - Parameters:
    ///   - paymentMethod: ACH Direct Debit payment method.
    ///   - holderName: Name of the account holder.
    ///   - encryptedBankAccountNumber: Encrypted bank account number.
    ///   - encryptedBankRoutingNumber: Encrypted bank routing number.
    ///   - billingAddress: Billing address.
    public init(paymentMethod: ACHDirectDebitPaymentMethodModel, holderName: String, encryptedBankAccountNumber: String, encryptedBankRoutingNumber: String?, billingAddress: PostalAddress?) {
        self.type = paymentMethod.type
        self.holderName = holderName
        self.encryptedBankAccountNumber = encryptedBankAccountNumber
        self.encryptedBankRoutingNumber = encryptedBankRoutingNumber
        self.billingAddress = billingAddress
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case holderName = "ownerName"
        case encryptedBankAccountNumber
        case encryptedBankRoutingNumber = "encryptedBankLocationId"
        case sdkData
    }
}
