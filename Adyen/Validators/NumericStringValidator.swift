//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Validates a numeric string.
open class NumericStringValidator: LengthValidator {
    
    /// Returns whether the value only contains ASCII digits and its length is within the minimum and maximum length.
    ///
    /// - Parameter value: The value to validate.
    /// - Returns: `true` if the value is valid.
    override open func isValid(_ value: String) -> Bool {
        guard super.isValid(value) else { return false }
        return !value.contains(where: { !$0.isNumber || !$0.isASCII })
    }
    
}
