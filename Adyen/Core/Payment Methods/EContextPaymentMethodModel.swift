//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// An E-context (ATM, Store, Online) or 7eleven payment method.
package struct EContextPaymentMethodModel: PaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String

    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }
}

/// A 7eleven payment method.
package typealias SevenElevenPaymentMethodModel = EContextPaymentMethodModel

// MARK: - PaymentComponentBuildable

extension EContextPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
