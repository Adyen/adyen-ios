//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A Bancontact card payment method.
package struct BCMCPaymentMethodModel: AnyCardPaymentMethodModel {

    private var cardPaymentMethod: CardPaymentMethodModel

    package var type: PaymentMethodType {
        cardPaymentMethod.type
    }

    package var name: String {
        cardPaymentMethod.name
    }
    
    /// An array containing the supported brands, such as `"mc"`, `"visa"`, `"amex"`, `"bcmc"`.
    ///
    /// Used to configure the `supportedCardBrands` on the `BCMCComponent`'s configuration
    package var brands: [CardBrand] {
        cardPaymentMethod.brands
    }
    
    package var fundingSource: CardFundingSource? {
        cardPaymentMethod.fundingSource
    }
    
    internal init(cardPaymentMethod: CardPaymentMethodModel) {
        self.cardPaymentMethod = cardPaymentMethod
    }
    
    package init(from decoder: Decoder) throws {
        let cardPaymentMethod = try CardPaymentMethodModel(from: decoder)
        self.init(cardPaymentMethod: cardPaymentMethod)
    }
    
    package func encode(to encoder: Encoder) throws {
        try cardPaymentMethod.encode(to: encoder)
    }
}

// MARK: - PaymentComponentBuildable

extension BCMCPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
