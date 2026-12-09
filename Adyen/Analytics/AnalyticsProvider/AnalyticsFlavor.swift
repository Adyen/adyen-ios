//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

package enum AnalyticsFlavor {
    case components(type: PaymentMethodType)
    case dropIn(type: String = "dropin", paymentMethods: [String])

    package var value: String {
        switch self {
        case .components:
            return "components"
        case .dropIn:
            return "dropin"
        }
    }
}
