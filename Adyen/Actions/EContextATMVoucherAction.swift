//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Describes an action in which an EContext ATM voucher is presented to the shopper.
package struct EContextATMVoucherAction: GenericVoucherActionComposing,
    InstructionAwareVoucherAction {

    /// The shared voucher fields.
    package let base: GenericVoucherAction

    /// Masked shopper telephone number.
    package let maskedTelephoneNumber: String
    
    /// The instruction `URL` object.
    package let instructionsURL: URL

    /// Collection institution number.
    package let collectionInstitutionNumber: String

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        maskedTelephoneNumber = try container.decode(String.self, forKey: .maskedTelephoneNumber)
        instructionsURL = try container.decode(URL.self, forKey: .instructionsUrl)
        collectionInstitutionNumber = try container.decode(String.self, forKey: .collectionInstitutionNumber)
        base = try GenericVoucherAction(from: decoder)
    }

    private enum CodingKeys: String, CodingKey {
        case maskedTelephoneNumber,
             instructionsUrl,
             collectionInstitutionNumber
    }
}
