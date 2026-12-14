//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen

extension PaymentMethodsModel: Equatable {
    package static func == (lhs: PaymentMethodsModel, rhs: PaymentMethodsModel) -> Bool {
        guard lhs.regular.count == rhs.regular.count, lhs.stored.count == rhs.stored.count else { return false }
        for (paymentMethod1, paymentMethod2) in zip(lhs.regular, rhs.regular) {
            if paymentMethod1 != paymentMethod2 {
                return false
            }
        }
        for (paymentMethod1, paymentMethod2) in zip(lhs.stored, rhs.stored) {
            if paymentMethod1 != paymentMethod2 {
                return false
            }
        }
        return true
    }
}
