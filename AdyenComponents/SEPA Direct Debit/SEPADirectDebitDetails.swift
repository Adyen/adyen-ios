//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Contains the details supplied by the SEPA Direct Debit component.
package struct SEPADirectDebitDetails: PaymentMethodDetails {
    
    package var checkoutAttemptId: String?
    
    /// The payment method type.
    package let type: PaymentMethodType
    
    /// The account IBAN number.
    package let iban: String
    
    /// The account owner name.
    package let ownerName: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?
    
    /// Initializes the SEPA Direct Debit details.
    ///
    ///
    /// - Parameters:
    ///   - paymentMethod: The SEPA Direct Debit payment method.
    ///   - iban: The account IBAN number.
    ///   - ownerName: The account owner name.
    package init(paymentMethod: SEPADirectDebitPaymentMethodModel, iban: String, ownerName: String) {
        self.type = paymentMethod.type
        self.iban = iban
        self.ownerName = ownerName
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case iban
        case ownerName
        case sdkData
    }
    
}
