//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

package final class PostalCodeValidator: LengthValidator, StatusValidator {
    
    package func validate(_ value: String) -> ValidationStatus {
        if super.isValid(value) {
            return .valid
        }
        
        if value.isEmpty {
            return .invalid(AddressAnalyticsValidationError.postalCodeEmpty)
        }
        
        return .invalid(AddressAnalyticsValidationError.postalCodePartial)
    }
    
    override package func isValid(_ value: String) -> Bool {
        validate(value).isValid
    }
    
}
