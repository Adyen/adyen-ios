//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Contains the details supplied by the BLIK component.
package struct BLIKDetails: PaymentMethodDetails {
    
    package var checkoutAttemptId: String?

    /// The payment method type.
    package let type: PaymentMethodType

    /// The telephone number.
    package let blikCode: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the BLIK payment details.
    ///
    /// - Parameters:
    ///   - paymentMethod: The BLIK payment method.
    ///   - blikCode: The BLIK code.
    package init(paymentMethod: PaymentMethodModel, blikCode: String) {
        self.type = paymentMethod.type
        self.blikCode = blikCode
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case blikCode
        case sdkData
    }

}
