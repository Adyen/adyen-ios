//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// Formats a card's security code (CVC/CVV).
public final class CardSecurityCodeFormatter: NumericFormatter {

    private var cardBrand: CardBrand?
    private var expectedLength: Int {
        cardBrand.expectedSecurityCodeLength
    }
    
    /// Creates a security code formatter.
    override public init() {
        super.init()
    }
    
    /// Creates a security code formatter that follows the card brand of an observable.
    ///
    /// - Parameter publisher: The observable card brand.
    public init(publisher: AdyenObservable<CardBrand?>) {
        super.init()
        bind(publisher, to: self, at: \.cardBrand)
    }
    
    /// Creates a security code formatter for a fixed card brand.
    ///
    /// - Parameter cardBrand: The card brand to format the security code for.
    public init(cardBrand: CardBrand) {
        super.init()
        self.cardBrand = cardBrand
    }
    
    /// Returns the sanitized value, because security codes have no formatting.
    ///
    /// - Parameter value: The value to format.
    /// - Returns: The security code.
    override public func formattedValue(for value: String) -> String {
        sanitizedValue(for: value)
    }
    
    /// Removes all characters that aren't digits and limits the result to the security code length of the card brand.
    ///
    /// - Parameter value: The value to sanitize.
    /// - Returns: The security code.
    override public func sanitizedValue(for value: String) -> String {
        let value = super.sanitizedValue(for: value)
        
        if value.count > expectedLength {
            return String(value.prefix(expectedLength))
        }
        
        return value
    }
    
}

@_spi(AdyenInternal)
extension CardSecurityCodeFormatter: AdyenObserver {}
