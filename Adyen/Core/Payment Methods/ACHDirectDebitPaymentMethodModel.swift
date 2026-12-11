//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// An ACH Direct Debit payment method.
package struct ACHDirectDebitPaymentMethodModel: PaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package let type: PaymentMethodType

    package let name: String
        
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        DisplayInformation(title: name.uppercased(), subtitle: nil, logoName: type.rawValue)
    }

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }
    
}

/// A stored ACH Direct Debit Account
package struct StoredACHDirectDebitPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package let type: PaymentMethodType

    package let name: String
    
    package let identifier: String

    package let supportedShopperInteractions: [ShopperInteraction]
        
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        let bankAccountLastFour = String(bankAccountNumber.suffix(4))
        let lastFourSeparated = bankAccountLastFour.map { String($0) }.joined(separator: ", ")
        let accessibilityLabel = [
            name,
            "\(localizedString(.accessibilityLastFourDigits, parameters)): \(lastFourSeparated)"
        ].joined(separator: ", ")

        return DisplayInformation(
            title: String.Adyen.securedString + bankAccountLastFour,
            subtitle: name,
            logoName: type.rawValue,
            accessibilityLabel: accessibilityLabel
        )
    }
    
    /// Number of the stored account
    package let bankAccountNumber: String
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case identifier = "id"
        case supportedShopperInteractions
        case bankAccountNumber
    }
}

// MARK: - PaymentComponentBuildable

extension ACHDirectDebitPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}

extension StoredACHDirectDebitPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
