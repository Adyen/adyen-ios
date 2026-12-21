//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Stored Blik payment.
package struct StoredBLIKPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {

    package let type: PaymentMethodType

    package let name: String
    
    package let identifier: String

    package let supportedShopperInteractions: [ShopperInteraction]
    
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        DisplayInformation(title: name.uppercased(), subtitle: nil, logoName: type.rawValue)
    }

    // MARK: - Decoding

    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case identifier = "id"
        case supportedShopperInteractions
    }

}

// MARK: - PaymentComponentBuildable

extension StoredBLIKPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
