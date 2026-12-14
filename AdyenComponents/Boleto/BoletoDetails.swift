//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation
@_spi(AdyenInternal) import protocol Adyen.ShopperInformation

/// Contains the details supplied by the Boleto component.
package struct BoletoDetails: PaymentMethodDetails, ShopperInformation {
    
    package var checkoutAttemptId: String?

    /// The type of the payment method
    package let type: PaymentMethodType

    /// The first name and last name of the shopper.
    package let shopperName: ShopperName?

    /// The social security number of the shopper.
    package let socialSecurityNumber: String?

    /// The email address of the shopper.
    package let emailAddress: String?

    /// The billing address of the shopper.
    package let billingAddress: PostalAddress?
    
    package let telephoneNumber: String? = nil
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?
    
    /// Initializes the Boleto details
    /// - Parameters:
    ///   - type: Boleto payment method.
    ///   - shopperName: Name of the shopper.
    ///   - socialSecurityNumber: CPF/CNPJ of the shopper.
    ///   - emailAddress: Optional email address of the shopper.
    ///   - billingAddress: Billing address of the shopper.
    package init(
        type: PaymentMethodType,
        shopperName: ShopperName,
        socialSecurityNumber: String,
        emailAddress: String?,
        billingAddress: PostalAddress
    ) {
        self.type = type
        self.shopperName = shopperName
        self.socialSecurityNumber = socialSecurityNumber
        self.emailAddress = emailAddress
        self.billingAddress = billingAddress
    }
    
    private enum CodingKeys: CodingKey {
        case type
        case sdkData
    }
}
