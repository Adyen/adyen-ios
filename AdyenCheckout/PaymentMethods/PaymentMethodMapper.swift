//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

internal enum PaymentMethodMapper {

    internal static func map(
        _ model: PaymentMethodsModel?,
        idGenerator: () -> String = { UUID().uuidString }
    ) -> PaymentMethods {
        guard let model else {
            return PaymentMethods(regular: [], stored: [])
        }

        var regular: [any RegularPaymentMethod] = []
        var stored: [any StoredPaymentMethod] = []
        var seenIds: Set<String> = []

        for entry in model.regular {
            let id = idGenerator()
            seenIds.insert(id)
            regular.append(mapRegular(entry, id: id))
        }

        for entry in model.stored {
            let id = entry.identifier
            guard seenIds.insert(id).inserted else { continue }
            stored.append(mapStored(entry))
        }

        return PaymentMethods(regular: regular, stored: stored)
    }

    private static func mapRegular(
        _ entry: any PaymentMethodModel,
        id: String
    ) -> any RegularPaymentMethod {
        switch entry {
        case let card as any AnyCardPaymentMethodModel:
            CardPaymentMethod(id: id, type: card.type, name: card.name, brands: card.brands, fundingSource: card.fundingSource)
        default:
            GenericPaymentMethod(id: id, type: entry.type, name: entry.name)
        }
    }

    private static func mapStored(_ entry: any StoredPaymentMethodModel) -> any StoredPaymentMethod {
        switch entry {
        case let card as StoredCardPaymentMethodModel:
            StoredCardPaymentMethod(card)
        case let bancontact as StoredBCMCPaymentMethodModel:
            StoredCardPaymentMethod(bancontact.storedCardPaymentMethod)
        default:
            GenericStoredPaymentMethod(id: entry.identifier, type: entry.type, name: entry.name)
        }
    }
}
