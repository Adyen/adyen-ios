//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A payment method that is available to use.
package protocol PaymentMethodModel: Codable {
    
    /// A string identifying the type of payment method, such as `"scheme"`, `"ideal"`, `"applepay"`.
    var type: PaymentMethodType { get }
    
    /// The name of the payment method, such as `"Credit Card"`, `"iDEAL"`, `"Apple Pay"`.
    var name: String { get }
}

/// A payment method that can build a `PaymentComponent` using a `PaymentComponentBuilder`.
package protocol PaymentComponentBuildable {
    func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent?
}

/// A protocol to define any partial payment method such as gift cards, `MealVoucher` etc.
package protocol PartialPaymentMethodModel: PaymentMethodModel {}

// MARK: - Display Information

/// Internal protocol for payment methods that provide custom display information.
package protocol PaymentMethodDisplayOverridable {
    func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation
}

package extension PaymentMethodModel {
    
    /// Returns the display information for this payment method.
    /// If the payment method conforms to `PaymentMethodDisplayOverridable`, its custom implementation is used.
    /// Otherwise, returns the default display information based on name and type.
    /// Stored cards can provide a localized expired subtitle through their custom implementation.
    func displayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        if let displayable = self as? PaymentMethodDisplayOverridable {
            return displayable.overriddenDisplayInformation(using: parameters)
        }
        return DisplayInformation(title: name, subtitle: nil, logoName: type.rawValue)
    }
}

// MARK: - Stored Payment Method

/// A payment method that has been stored for later use.
package protocol StoredPaymentMethodModel: PaymentMethodModel {
    
    /// A unique identifier of the stored payment method.
    var identifier: String { get }

    /// The supported types of shopper interaction.
    var supportedShopperInteractions: [ShopperInteraction] { get }
    
}

package func == (lhs: StoredPaymentMethodModel, rhs: StoredPaymentMethodModel) -> Bool {
    lhs.type == rhs.type &&
        lhs.name == rhs.name &&
        lhs.identifier == rhs.identifier &&
        lhs.supportedShopperInteractions == rhs.supportedShopperInteractions &&
        String(describing: type(of: lhs)) == String(describing: type(of: rhs))
}

package func != (lhs: StoredPaymentMethodModel, rhs: StoredPaymentMethodModel) -> Bool {
    !(lhs == rhs)
}

package func == (lhs: PaymentMethodModel, rhs: PaymentMethodModel) -> Bool {
    lhs.type == rhs.type &&
        lhs.name == rhs.name &&
        String(describing: type(of: lhs)) == String(describing: type(of: rhs))
}

package func != (lhs: PaymentMethodModel, rhs: PaymentMethodModel) -> Bool {
    !(lhs == rhs)
}
