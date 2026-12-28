//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// An issuer list payment method, such as Open Banking.
package struct IssuerListPaymentMethodModel: PaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String
    
    /// The available issuers.
    package let issuers: [Issuer]
    
    // MARK: - Coding
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case issuers
    }
    
}

// MARK: - PaymentComponentBuildable

extension IssuerListPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
