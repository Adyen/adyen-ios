//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import protocol Adyen.ShopperInformation
import AdyenEncryption
import Foundation
#if canImport(AdyenAuthentication)
    import AdyenAuthentication
#endif

/// Contains the details provided by the card component.
package struct CardDetails: PaymentMethodDetails, ShopperInformation {
    
    package var checkoutAttemptId: String?

    /// The payment method type.
    package let type: PaymentMethodType

    /// The identifier of the selected stored payment method.
    package let storedPaymentMethodIdentifier: String?

    /// The encrypted card number.
    package let encryptedCardNumber: String?

    /// The encrypted expiration month.
    package let encryptedExpiryMonth: String?

    /// The encrypted expiration year.
    package let encryptedExpiryYear: String?

    /// The encrypted security code.
    package let encryptedSecurityCode: String?

    /// The name on card.
    package let holderName: String?

    /// The card funding source.
    package let fundingSource: CardFundingSource?

    /// The billing address information.
    package let billingAddress: PostalAddress?

    /// The card password (2 digits).
    package let password: String?

    /// The cardholder Birthdate (6 digits in a YYMMDD format) for private cards
    /// or Corporate registration number (10 digits) for corporate cards.
    package let taxNumber: String?

    /// Social security number of the shopper, if required by country.
    package let socialSecurityNumber: String?
    
    /// Brand of the card.
    package let selectedBrand: String?
    
    /// Delegated Authentication Data.
    package let delegatedAuthenticationData: DelegatedAuthenticationData?
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the card payment details.
    ///
    ///
    /// - Parameters:
    ///   - paymentMethod: The used card payment method.
    ///   - encryptedCard: The encrypted card to read the details from.
    ///   - holderName: The holder name if available.
    ///   - selectedBrand: Brand of the card.
    ///   - billingAddress: The billing address information.
    ///   - kcpDetails: The additional details for KCP authentication.
    package init(
        paymentMethod: AnyCardPaymentMethodModel,
        encryptedCard: CheckoutEncryptedCard,
        holderName: String? = nil,
        selectedBrand: String? = nil,
        billingAddress: PostalAddress? = nil,
        kcpDetails: KCPDetails? = nil,
        socialSecurityNumber: String? = nil,
        delegatedAuthenticationData: DelegatedAuthenticationData? = nil
    ) {
        self.type = paymentMethod.type
        self.encryptedCardNumber = encryptedCard.number
        self.encryptedExpiryMonth = encryptedCard.expiryMonth
        self.encryptedExpiryYear = encryptedCard.expiryYear
        self.encryptedSecurityCode = encryptedCard.securityCode
        self.holderName = holderName
        self.selectedBrand = selectedBrand
        self.storedPaymentMethodIdentifier = nil
        self.fundingSource = paymentMethod.fundingSource
        self.billingAddress = billingAddress
        self.taxNumber = kcpDetails?.taxNumber
        self.password = kcpDetails?.password
        self.socialSecurityNumber = socialSecurityNumber
        self.delegatedAuthenticationData = delegatedAuthenticationData ?? Self.createDelegatedAuthenticationData()
    }
    
    private static func createDelegatedAuthenticationData() -> DelegatedAuthenticationData? {
        #if canImport(AdyenAuthentication)
            (try? DeviceSupportChecker().checkSupport()).map { DelegatedAuthenticationData.sdkOutput($0) }
        #else
            nil
        #endif
    }

    /// Initializes the card payment details for a stored card payment method.
    ///
    ///
    /// - Parameters:
    ///   - paymentMethod: The used stored card payment method.
    ///   - encryptedSecurityCode: The encrypted security code.
    package init(paymentMethod: StoredCardPaymentMethodModel, encryptedSecurityCode: String) {
        self.type = paymentMethod.type
        self.encryptedSecurityCode = encryptedSecurityCode
        self.storedPaymentMethodIdentifier = paymentMethod.identifier
        self.encryptedCardNumber = nil
        self.encryptedExpiryMonth = nil
        self.encryptedExpiryYear = nil
        self.holderName = nil
        self.fundingSource = paymentMethod.fundingSource
        self.billingAddress = nil
        self.taxNumber = nil
        self.password = nil
        self.socialSecurityNumber = nil
        self.selectedBrand = nil
        self.delegatedAuthenticationData = Self.createDelegatedAuthenticationData()
    }

    // MARK: - Encoding

    private enum CodingKeys: String, CodingKey {
        case type
        case storedPaymentMethodIdentifier = "storedPaymentMethodId"
        case encryptedCardNumber
        case encryptedExpiryMonth
        case encryptedExpiryYear
        case encryptedSecurityCode
        case holderName
        case selectedBrand = "brand"
        case fundingSource
        case taxNumber
        case password = "encryptedPassword"
        case sdkData
    }

}

extension CardDetails: DelegatedAuthenticationAware {}

extension CardDetails: SDKDataAuthenticationProvider {
    package var authentication: SDKData.Authentication {
        .init(threeDS2SdkVersion: threeDS2SdkVersion)
    }
}
