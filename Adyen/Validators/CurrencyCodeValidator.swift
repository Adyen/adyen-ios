//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Validates three-character ISO standard 4217 currency codes.
package struct CurrencyCodeValidator: Validator {

    private static let allCurrencyCodes = Set(Locale.isoCurrencyCodes)

    package init() {}

    package func isValid(_ value: String) -> Bool {
        CurrencyCodeValidator.allCurrencyCodes.contains(value)
    }

    package func maximumLength(for value: String) -> Int {
        3
    }
}
