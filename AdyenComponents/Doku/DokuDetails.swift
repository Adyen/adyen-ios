//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Contains the details supplied by the Doku component.
package struct DokuDetails: PaymentMethodDetails {
    
    package var checkoutAttemptId: String?

    /// The payment method type.
    package let type: PaymentMethodType

    /// The first Name.
    package let firstName: String

    /// The last Name.
    package let lastName: String

    /// The email address.
    package let emailAddress: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the MB Way details.
    ///
    ///
    /// - Parameters:
    ///   - paymentMethod: The Doku Wallet, Doku Alfamart, or Doku Indomaret payment method.
    ///   - firstName: The first Name.
    ///   - lastName: The last Name.
    ///   - emailAddress: The email address.
    package init(
        paymentMethod: PaymentMethodModel,
        firstName: String,
        lastName: String,
        emailAddress: String
    ) {
        self.type = paymentMethod.type
        self.firstName = firstName
        self.lastName = lastName
        self.emailAddress = emailAddress
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case firstName
        case lastName
        case emailAddress = "shopperEmail"
        case sdkData
    }

}
