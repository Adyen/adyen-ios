//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen

package typealias StoredPaymentMethodRemovalHandler = @MainActor @Sendable (StoredPaymentMethodModel) async throws -> Void

package struct StoredPaymentMethodManagementCapability {

    package let remove: StoredPaymentMethodRemovalHandler

    package init(remove: @escaping StoredPaymentMethodRemovalHandler) {
        self.remove = remove
    }
}

package enum StoredPaymentMethodRemovalError: Error, Equatable {
    case unavailable
    case unsuccessful
}
