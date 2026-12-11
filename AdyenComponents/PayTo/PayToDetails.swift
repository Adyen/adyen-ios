//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import protocol Adyen.ShopperInformation

/// Contains the details supplied by the PayTo component.
package struct PayToDetails: PaymentMethodDetails, ShopperInformation {
    
    package var checkoutAttemptId: String?
    
    /// The payment method type.
    package let type: PaymentMethodType
    
    /// The identifier value from the selected payment option.
    package let accountIdentifier: String
    
    /// Name of the shopper.
    package let shopperName: ShopperName?
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the PayTo Component Details.
    /// - Parameters:
    ///   - paymentMethod: paymentMethod.
    ///   - accountIdentifier: account identifier .
    ///   - shopperName: shopper name .
    package init(
        paymentMethod: PaymentMethodModel,
        accountIdentifier: String,
        shopperName: ShopperName?
    ) {
        self.type = paymentMethod.type
        self.accountIdentifier = accountIdentifier
        self.shopperName = shopperName
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case accountIdentifier = "shopperAccountIdentifier"
        case sdkData
    }
}
