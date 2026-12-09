//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A stored Bancontact account.
public struct StoredBCMCPaymentMethodModel: StoredPaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package private(set) var storedCardPaymentMethod: StoredCardPaymentMethodModel
    
    public let type: PaymentMethodType = .bcmc
    
    public var name: String {
        storedCardPaymentMethod.name
    }
    
    public var identifier: String {
        storedCardPaymentMethod.identifier
    }

    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        storedCardPaymentMethod.displayInformation(using: parameters)
    }

    package var descriptionProvider: StoredCardDescriptionProvider {
        get { storedCardPaymentMethod.descriptionProvider }
        set { storedCardPaymentMethod.descriptionProvider = newValue }
    }

    public var supportedShopperInteractions: [ShopperInteraction] {
        storedCardPaymentMethod.supportedShopperInteractions
    }
    
    /// The brand of the stored card, in this case its a constant `"bcmc"`.
    public let brand: String = PaymentMethodType.bcmc.rawValue
    
    /// The last four digits of the card number.
    public var lastFour: String {
        storedCardPaymentMethod.lastFour
    }
    
    /// The month the card expires.
    public var expiryMonth: String {
        storedCardPaymentMethod.expiryMonth
    }
    
    /// The year the card expires.
    public var expiryYear: String {
        storedCardPaymentMethod.expiryYear
    }
    
    /// The name of the cardholder.
    public var holderName: String? {
        storedCardPaymentMethod.holderName
    }

    // MARK: - Decoding
    
    public init(from decoder: Decoder) throws {
        self.storedCardPaymentMethod = try StoredCardPaymentMethodModel(from: decoder)
    }
    
    public func encode(to encoder: Encoder) throws {
        try storedCardPaymentMethod.encode(to: encoder)
    }
    
}

// MARK: - PaymentComponentBuildable

extension StoredBCMCPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
