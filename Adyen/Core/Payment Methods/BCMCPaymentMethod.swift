//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A Bancontact card payment method.
public struct BCMCPaymentMethodModel: AnyCardPaymentMethodModel {

    private var cardPaymentMethod: CardPaymentMethodModel

    public var type: PaymentMethodType {
        cardPaymentMethod.type
    }

    public var name: String {
        cardPaymentMethod.name
    }
    
    /// An array containing the supported brands, such as `"mc"`, `"visa"`, `"amex"`, `"bcmc"`.
    ///
    /// Used to configure the `supportedCardBrands` on the `BCMCComponent`'s configuration
    public var brands: [CardBrand] {
        cardPaymentMethod.brands
    }
    
    public var fundingSource: CardFundingSource? {
        cardPaymentMethod.fundingSource
    }
    
    internal init(cardPaymentMethod: CardPaymentMethodModel) {
        self.cardPaymentMethod = cardPaymentMethod
    }
    
    public init(from decoder: Decoder) throws {
        let cardPaymentMethod = try CardPaymentMethodModel(from: decoder)
        self.init(cardPaymentMethod: cardPaymentMethod)
    }
    
    public func encode(to encoder: Encoder) throws {
        try cardPaymentMethod.encode(to: encoder)
    }
}

// MARK: - PaymentComponentBuildable

extension BCMCPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
