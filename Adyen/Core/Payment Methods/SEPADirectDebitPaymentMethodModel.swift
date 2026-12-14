//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A SEPA Direct Debit payment method.
package struct SEPADirectDebitPaymentMethodModel: PaymentMethodModel {
    
    package let type: PaymentMethodType
    
    package let name: String
        
    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }
    
}

// MARK: - PaymentComponentBuildable

extension SEPADirectDebitPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
