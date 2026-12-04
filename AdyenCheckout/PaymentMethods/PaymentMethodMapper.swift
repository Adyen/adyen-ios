//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Models adopt this to provide a specialized regular public representation; models without it map to the generic type.
internal protocol RegularPaymentMethodConvertible {
    func makePublic(id: String) -> any RegularPaymentMethod
}

/// Models adopt this to provide a specialized stored public representation; models without it map to the generic type.
internal protocol StoredPaymentMethodConvertible {
    func makePublic(id: String) -> any StoredPaymentMethod
}

internal enum PaymentMethodMapper {

    internal static func map(
        _ model: PaymentMethodsModel?,
        idGenerator: () -> String = { UUID().uuidString }
    ) -> (paymentMethods: PaymentMethods, registry: [String: any PaymentMethodModel]) {
        guard let model else {
            return (PaymentMethods(regular: [], stored: []), [:])
        }

        var regular: [any RegularPaymentMethod] = []
        var stored: [any StoredPaymentMethod] = []
        var registry: [String: any PaymentMethodModel] = [:]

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
        (entry as? RegularPaymentMethodConvertible)?.makePublic(id: id) ?? GenericPaymentMethod(
            id: id,
            type: entry.type,
            name: entry.name
        )
    }

    private static func mapStored(
        _ entry: any StoredPaymentMethodModel,
        id: String
    ) -> any StoredPaymentMethod {
        (entry as? StoredPaymentMethodConvertible)?.makePublic(id: id) ?? GenericStoredPaymentMethod(
            id: id,
            type: entry.type,
            name: entry.name
        )
    }
}
