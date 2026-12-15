//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A generic validator that validates the length of a string.
open class LengthValidator: Validator {
    
    /// The minimum length of the string.
    open var minimumLength: Int?
    
    /// The maximum length of the string.
    open var maximumLength: Int?
    
    /// Initializes the length validator.
    ///
    /// - Parameters:
    ///   - minimumLength: The minimum length of the string.
    ///   - maximumLength: The maximum length of the string.
    public init(minimumLength: Int? = nil, maximumLength: Int? = nil) {
        self.minimumLength = minimumLength
        self.maximumLength = maximumLength
    }

    /// Initializes the length validator.
    ///
    /// - Parameters:
    ///   - exactLength: The required length.
    public init(exactLength: Int) {
        self.minimumLength = exactLength
        self.maximumLength = exactLength
    }
    
    /// Returns whether the length of the value is within the minimum and maximum length.
    ///
    /// - Parameter value: The value to validate.
    /// - Returns: `true` if the length is valid.
    open func isValid(_ value: String) -> Bool {
        let length = value.count
        
        if let minimumLength, length < minimumLength {
            return false
        }
        
        if let maximumLength, length > maximumLength {
            return false
        }
        
        return true
    }
    
    /// Returns the maximum length, or `Int.max` when no maximum length is set.
    ///
    /// - Parameter value: The value to validate.
    /// - Returns: The maximum length.
    public func maximumLength(for value: String) -> Int {
        maximumLength ?? .max
    }
    
}
