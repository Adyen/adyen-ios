//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenComponents
import Foundation

internal enum IntegrationError: LocalizedError {

    case paymentMethodNotAvailable(paymentMethod: PaymentMethodModel.Type)
    
    internal var errorDescription: String? {
        switch self {
        case let .paymentMethodNotAvailable(paymentMethodType):
            return "\(String(describing: paymentMethodType)) is not available in payment methods response."
        }
    }
}
