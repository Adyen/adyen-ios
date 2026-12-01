//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Describes an action in which an EContext Stores voucher is presented to the shopper.
package struct EContextStoresVoucherAction: GenericVoucherActionComposing,
    InstructionAwareVoucherAction {

    /// The shared voucher fields.
    package let base: GenericVoucherAction

    /// Masked shopper telephone number.
    package let maskedTelephoneNumber: String
    
    /// The instruction `URL` object.
    package let instructionsURL: URL

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        maskedTelephoneNumber = try container.decode(String.self, forKey: .maskedTelephoneNumber)
        instructionsURL = try container.decode(URL.self, forKey: .instructionsUrl)
        base = try GenericVoucherAction(from: decoder)
    }

    private enum CodingKeys: String, CodingKey {
        case maskedTelephoneNumber,
             instructionsUrl
    }
}
