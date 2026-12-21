//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen

/// Contains the details supplied by the Online Banking component.
package struct OnlineBankingDetails: PaymentMethodDetails {
    
    package var checkoutAttemptId: String?

    /// The payment method type.
    package let type: PaymentMethodType

    ///  Selected issuer
    package let issuer: String
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the Online Banking details.
    /// - Parameters:
    ///   - paymentMethod: Online Banking payment method.
    ///   - issuerName: The issuer's identifier.
    package init(
        paymentMethod: PaymentMethodModel,
        issuer: String
    ) {
        self.type = paymentMethod.type
        self.issuer = issuer
    }

}
