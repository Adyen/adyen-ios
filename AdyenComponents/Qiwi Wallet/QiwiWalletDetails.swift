//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Contains the details supplied by the Qiwi Wallet component.
package struct QiwiWalletDetails: PaymentMethodDetails {
    
    package var checkoutAttemptId: String?
    
    /// The payment method type.
    package let type: PaymentMethodType
    
    /// The telephone number prefix.
    package let phonePrefix: String
    
    /// The telephone number.
    package let phoneNumber: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?
    
    /// Initializes the Qiwi Wallet details.
    ///
    ///
    /// - Parameters:
    ///   - paymentMethod: The Qiwi Wallet payment method.
    ///   - phonePrefix: The telephone number prefix.
    ///   - phoneNumber: The telephone number.
    package init(paymentMethod: PaymentMethodModel, phonePrefix: String, phoneNumber: String) {
        self.type = paymentMethod.type
        self.phonePrefix = phonePrefix
        self.phoneNumber = phoneNumber
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case phonePrefix = "qiwiwallet.telephoneNumberPrefix"
        case phoneNumber = "qiwiwallet.telephoneNumber"
        case sdkData
    }
    
}
