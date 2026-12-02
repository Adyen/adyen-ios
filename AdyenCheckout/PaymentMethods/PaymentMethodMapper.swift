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
    ) -> (paymentMethods: PaymentMethods, registry: [String: any PaymentMethodModel]) {
        guard let model else {
            return (PaymentMethods(regular: [], stored: []), [:])
        }

        var regular: [any RegularPaymentMethod] = []
        regular.reserveCapacity(model.regular.count)
        var stored: [any StoredPaymentMethod] = []
        stored.reserveCapacity(model.stored.count)
        var registry: [String: any PaymentMethodModel] = [:]
        registry.reserveCapacity(model.regular.count + model.stored.count)

        for entry in model.regular {
            let id = idGenerator()
            registry[id] = entry
            regular.append(mapRegular(entry, id: id))
        }

        for entry in model.stored {
            let id = entry.identifier
            guard registry[id] == nil else { continue }
            registry[id] = entry
            stored.append(mapStored(entry, id: id))
        }

        return (PaymentMethods(regular: regular, stored: stored), registry)
    }

    private static func mapRegular(
        _ entry: any PaymentMethodModel,
        id: String
    ) -> any RegularPaymentMethod {
        if let card = entry as? CardPaymentMethodModel {
            return CardPaymentMethod(
                id: id,
                type: card.type,
                name: card.name,
                brands: card.brands.map(\.rawValue),
                fundingSource: card.fundingSource?.rawValue
            )
        }

        return GenericPaymentMethod(
            id: id,
            type: entry.type,
            name: entry.name
        )
    }

    private static func mapStored(
        _ entry: any StoredPaymentMethodModel,
        id: String
    ) -> any StoredPaymentMethod {
        switch entry {
        case let card as StoredCardPaymentMethodModel:
            return StoredCardPaymentMethod(
                id: id,
                type: card.type,
                name: card.name,
                brand: card.brand.rawValue,
                lastFour: card.lastFour,
                expiryMonth: card.expiryMonth,
                expiryYear: card.expiryYear
            )
        case let bcmc as StoredBCMCPaymentMethodModel:
            return StoredCardPaymentMethod(
                id: id,
                type: .scheme,
                name: bcmc.name,
                brand: "bcmc",
                lastFour: bcmc.lastFour,
                expiryMonth: bcmc.expiryMonth,
                expiryYear: bcmc.expiryYear
            )
        default:
            return GenericStoredPaymentMethod(
                id: id,
                type: entry.type,
                name: entry.name
            )
        }
    }
}
