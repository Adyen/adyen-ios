//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A payment method without type-specific properties.
internal struct GenericPaymentMethod: RegularPaymentMethod {

    internal let id: String

    internal let type: PaymentMethodType

    internal let name: String
}

/// A stored payment method without type-specific properties.
internal struct GenericStoredPaymentMethod: StoredPaymentMethod {

    internal let id: String

    internal let type: PaymentMethodType

    internal let name: String
}
