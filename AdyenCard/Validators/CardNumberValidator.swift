//
// Copyright (c) 2018 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import enum Adyen.ValidationStatus
import Foundation

/// Validates a card's number.
/// The input is expected to be sanitized.
public final class CardNumberValidator: Validator {
    
    private enum Constants {
        static let maxPanLength = 19
        static let minLength = 12
    }
    
    /// Indicates whether to validate for luhn check
    private let isLuhnCheckEnabled: Bool
    
    /// Indicates whether the detected brand is supported or not.
    private let isEnteredBrandSupported: Bool
    
    /// Length of the card number if available.
    private let panLength: Int?
    
    /// Initializes a new instance of `CardNumberValidator`
    ///
    /// - Parameters:
    ///   - isLuhnCheckEnabled: Indicates whether luhn check is enabled.
    ///   - isEnteredBrandSupported: Is the brand being validated supported.
    ///   - panLength: The PAN length.
    public init(
        isLuhnCheckEnabled: Bool,
        isEnteredBrandSupported: Bool,
        panLength: Int? = nil
    ) {
        self.isLuhnCheckEnabled = isLuhnCheckEnabled
        self.isEnteredBrandSupported = isEnteredBrandSupported
        self.panLength = panLength
    }
    
    /// Returns whether the value is a valid card number.
    ///
    /// A valid card number has at least 12 digits, belongs to a supported brand,
    /// and passes the Luhn check when the check is enabled.
    ///
    /// - Parameter value: The card number to validate.
    /// - Returns: `true` if the card number is valid.
    public func isValid(_ value: String) -> Bool {
        validate(value).isValid
    }
    
    /// Returns the PAN length when it's known, or `19` otherwise.
    ///
    /// - Parameter value: The value to validate.
    /// - Returns: The maximum length of the card number.
    public func maximumLength(for value: String) -> Int {
        panLength ?? Constants.maxPanLength
    }
    
    // MARK: - Private
    
    /// Performs Luhn Check in a given card number.
    private func luhnCheck(_ cardNumber: String) -> Bool {
        let reversedCardNumberDigits = cardNumber.reversed().compactMap { Int(String($0)) }
        
        var sum = 0
        for (index, digit) in reversedCardNumberDigits.enumerated() {
            let isOdd = index % 2 == 1
            
            switch (isOdd, digit) {
            case (true, 9):
                sum += 9
            case (true, 0...8):
                sum += (digit * 2) % 9
            default:
                sum += digit
            }
        }
        
        return sum % 10 == 0
    }
}

extension CardNumberValidator: StatusValidator {
    
    package func validate(_ value: String) -> ValidationStatus {
        // order of checks are important to return the correct error.
        
        if value.isEmpty {
            return .invalid(CardValidationError.cardNumberEmpty)
        }
        
        if !isEnteredBrandSupported {
            return .invalid(CardValidationError.cardUnsupported)
        }
        
        if value.count < Constants.minLength {
            return .invalid(CardValidationError.cardNumberPartial)
        }
        
        if isLuhnCheckEnabled, !luhnCheck(value) {
            return .invalid(CardValidationError.cardLuhnCheckFailed)
        }
        
        return .valid
    }
}
