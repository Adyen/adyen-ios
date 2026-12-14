//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// PayTo  payment method.
package struct PayToPaymentMethodModel: PaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }

}

/// A stored PayTo payment method.
package struct StoredPayToPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {
   
    package let type: PaymentMethodType
    
    package let name: String
    
    package let identifier: String
    
    package let label: String
    
    package let supportedShopperInteractions: [ShopperInteraction]
        
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        let accessibilityLabel = [
            name,
            label
        ].joined(separator: ", ")
        
        return DisplayInformation(
            title: label,
            subtitle: name,
            logoName: type.rawValue,
            accessibilityLabel: accessibilityLabel
        )
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case identifier = "id"
        case label
        case supportedShopperInteractions
    }
}

// MARK: - PaymentComponentBuildable

extension PayToPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}

extension StoredPayToPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
