//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// BACS Direct Debit payment method.
package struct BACSDirectDebitPaymentMethodModel: PaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }
}

// MARK: - PaymentComponentBuildable

extension BACSDirectDebitPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
