//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A stored payment method that does not require any handling and could be submitted directly.
package struct StoredGenericPaymentMethodModel: StoredPaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String
    
    package let identifier: String

    package let supportedShopperInteractions: [ShopperInteraction]

    // MARK: - Decoding
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case identifier = "id"
        case supportedShopperInteractions
    }
    
}

// MARK: - PaymentComponentBuildable

extension StoredGenericPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
