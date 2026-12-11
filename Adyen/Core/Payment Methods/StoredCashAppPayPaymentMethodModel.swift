//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

/// A stored Cash App Pay account.
package struct StoredCashAppPayPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package let type: PaymentMethodType

    package let name: String
    
    /// Public identifier for the customer on Cash App.
    package let cashtag: String
    
    package let identifier: String

    package let supportedShopperInteractions: [ShopperInteraction]

    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        let accessibilityLabel = [
            name,
            "\(localizedString(.cashAppPayCashtag, parameters)): \(cashtag)"
        ].joined(separator: ", ")
        
        return DisplayInformation(
            title: cashtag,
            subtitle: name,
            logoName: type.rawValue,
            accessibilityLabel: accessibilityLabel
        )
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case cashtag
        case identifier = "id"
        case supportedShopperInteractions

    }
}

// MARK: - PaymentComponentBuildable

extension StoredCashAppPayPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
