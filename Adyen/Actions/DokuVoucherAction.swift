//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Describes an action in which a Doku voucher is presented to the shopper.
package struct DokuVoucherAction: GenericVoucherActionComposing, InstructionAwareVoucherAction {

    /// The shared voucher fields.
    package let base: GenericVoucherAction

    /// Shopper Name.
    package let shopperName: String

    /// The shopper email.
    package let shopperEmail: String
    
    /// The instruction `URL` object.
    package let instructionsURL: URL

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        shopperName = try container.decode(String.self, forKey: .shopperName)
        shopperEmail = try container.decode(String.self, forKey: .shopperEmail)
        instructionsURL = try container.decode(URL.self, forKey: .instructionsUrl)
        base = try GenericVoucherAction(from: decoder)
    }

    internal init(
        paymentMethodType: PaymentMethodType,
        initialAmount: Amount,
        totalAmount: Amount,
        reference: String,
        shopperEmail: String,
        expiresAt: Date,
        merchantName: String,
        shopperName: String,
        instructionsUrl: URL
    ) {
        self.shopperEmail = shopperEmail
        self.shopperName = shopperName
        self.instructionsURL = instructionsUrl
        self.base = GenericVoucherAction(
            paymentMethodType: paymentMethodType,
            initialAmount: initialAmount,
            totalAmount: totalAmount,
            reference: reference,
            expiresAt: expiresAt,
            merchantName: merchantName
        )
    }

    private enum CodingKeys: String, CodingKey {
        case shopperEmail,
             shopperName,
             instructionsUrl

    }
}
