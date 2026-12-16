//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Represents any numeric field formatter. intended to be subclassed.
open class NumericFormatter: Formatter {
    
    /// Creates a numeric formatter.
    public init() { /* empty init */ }
    
    /// Formats the given value.
    ///
    /// By default, returns the value from ``sanitizedValue(for:)``. Subclasses add their own formatting.
    ///
    /// - Parameter value: The value to format.
    /// - Returns: The formatted value.
    open func formattedValue(for value: String) -> String {
        sanitizedValue(for: value)
    }
    
    /// Removes all characters that aren't digits and converts non-Latin digits to Latin digits.
    ///
    /// - Parameter value: The value to sanitize.
    /// - Returns: The digits of the value.
    open func sanitizedValue(for value: String) -> String {
        let sanitizedString = value.filter(\.isNumber)
        
        // Converts all non-latin digits to latin digits
        let latinString = sanitizedString.applyingTransform(StringTransform.toLatin, reverse: false) ?? sanitizedString
        
        // Filters out non-ASCII digits
        return latinString.filter { $0.isASCII && $0.isNumber }
    }
}
