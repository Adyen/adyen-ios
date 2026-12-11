//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Stored PayByBank US payment method.
package struct StoredPayByBankUSPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {

    package let type: PaymentMethodType

    package let name: String
    
    package let label: String?
    
    package let identifier: String

    package let supportedShopperInteractions: [ShopperInteraction]
    
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        let title: String
        let subtitle: String?

        if let label {
            title = label
            subtitle = name
        } else {
            title = name
            subtitle = nil
        }

        return DisplayInformation(title: title, subtitle: subtitle, logoName: type.rawValue)
    }

    // MARK: - Decoding

    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case label
        case identifier = "id"
        case supportedShopperInteractions
    }

}

// MARK: - PaymentComponentBuildable

extension StoredPayByBankUSPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
