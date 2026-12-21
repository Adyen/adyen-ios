//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import enum Adyen.ValidationStatus
import Foundation

/// Validates a card's security code.
public final class CardSecurityCodeValidator: NumericStringValidator, AdyenObserver {

    private var cardBrandPublisher: AdyenObservable<CardBrand?>?
    
    /// Creates a security code validator.
    public init() {
        super.init(minimumLength: 3, maximumLength: 4)
    }
    
    /// Creates a security code validator that follows the card brand of an observable.
    ///
    /// - Parameter publisher: The observable card brand.
    public init(publisher: AdyenObservable<CardBrand?>) {
        super.init(minimumLength: 3, maximumLength: 4)
        
        cardBrandPublisher = publisher
        updateExpectedLength(from: publisher.wrappedValue)
        
        observe(publisher) { [weak self] cardBrand in
            self?.updateExpectedLength(from: cardBrand)
        }
    }
    
    /// Creates a security code validator for a fixed card brand.
    ///
    /// - Parameter cardBrand: The card brand to validate the security code for.
    public init(cardBrand: CardBrand) {
        super.init(minimumLength: 3, maximumLength: 4)
        
        updateExpectedLength(from: cardBrand)
    }
    
    private func updateExpectedLength(from cardBrand: CardBrand?) {
        let length = cardBrand.expectedSecurityCodeLength
        maximumLength = length
        minimumLength = length
    }
    
    /// Returns whether the value only contains digits and matches the security code length of the card brand.
    ///
    /// - Parameter value: The security code to validate.
    /// - Returns: `true` if the security code is valid.
    override public func isValid(_ value: String) -> Bool {
        validate(value).isValid
    }
    
}

@_spi(AdyenInternal)
extension CardSecurityCodeValidator: StatusValidator {
    
    public func validate(_ value: String) -> ValidationStatus {
        if let cardBrandPublisher {
            updateExpectedLength(from: cardBrandPublisher.wrappedValue)
        }
        
        if super.isValid(value) {
            return .valid
        }
        
        if value.isEmpty {
            return .invalid(CardValidationError.securityCodeEmpty)
        }
        
        return .invalid(CardValidationError.securityCodePartial)
    }
}
