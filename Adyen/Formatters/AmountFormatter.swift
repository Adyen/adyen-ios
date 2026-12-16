//
// Copyright (c) 2017 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Helper class to format money amounts and to convert between money amounts in major currency units and amounts in minor currency units.
public final class AmountFormatter {
    
    private init() {}
    
    /// Format money amounts.
    ///
    /// - Parameters:
    ///   - amount: The amount in minor units.
    ///   - currencyCode: The code of the currency.
    ///   - localeIdentifier: The identifier of the locale. If nil, device's current locale is used.
    /// - Returns: The formatted text formatted as currency amount.
    public static func formatted(amount: Int, currencyCode: String, localeIdentifier: String? = nil) -> String? {
        let decimalAmount = AmountFormatter.decimalAmount(amount, currencyCode: currencyCode, localeIdentifier: localeIdentifier)
        let formatter = defaultFormatter(currencyCode: currencyCode, localeIdentifier: localeIdentifier)
        return formatter.string(from: decimalAmount)
    }
    
    /// Converts an amount in major currency unit to an amount in minor currency units.
    ///
    /// - Parameters:
    ///   - majorUnitAmount: The amount in major currency units.
    ///   - currencyCode: The code of the currency.
    ///   - localeIdentifier: Unused. Minor unit digits depend only on the currency code. Kept for API compatibility.
    public static func minorUnitAmount(from majorUnitAmount: Double, currencyCode: String, localeIdentifier: String? = nil) -> Int {
        // Multiplying the binary `Double` and truncating loses a minor unit for values that
        // have no exact binary representation (e.g. 19.99 * 100 = 1998.9999999999998).
        // Going through the shortest decimal representation of the `Double` keeps the value
        // the caller wrote and then applies the same truncation as the `Decimal` variant.
        let posixLocale = Locale(identifier: "en_US_POSIX")
        let decimalAmount = Decimal(string: String(majorUnitAmount), locale: posixLocale) ?? Decimal(majorUnitAmount)
        return minorUnitAmount(from: decimalAmount, currencyCode: currencyCode)
    }
    
    /// Converts an amount in major currency unit to an amount in minor currency units.
    ///
    /// - Parameters:
    ///   - majorUnitAmount: The amount in major currency units.
    ///   - currencyCode: The code of the currency.
    ///   - localeIdentifier: Unused. Minor unit digits depend only on the currency code. Kept for API compatibility.
    public static func minorUnitAmount(from majorUnitAmount: Decimal, currencyCode: String, localeIdentifier: String? = nil) -> Int {
        let maximumFractionDigits = minorDigits(for: currencyCode)
        
        let roundTowardsZero = NSDecimalNumberHandler(
            roundingMode: majorUnitAmount.isSignMinus ? .up : .down,
            scale: 0,
            raiseOnExactness: false,
            raiseOnOverflow: false,
            raiseOnUnderflow: false,
            raiseOnDivideByZero: false
        )
        
        return (majorUnitAmount as NSDecimalNumber)
            .multiplying(byPowerOf10: Int16(maximumFractionDigits))
            .rounding(accordingToBehavior: roundTowardsZero).intValue
    }
    
    /// Converts an amount in minor currency unit to a decimal amount in major currency units.
    ///
    /// - Parameters:
    ///   - amount: The amount in minor currency units.
    ///   - currencyCode: The code of the currency.
    ///   - localeIdentifier: Unused. Minor unit digits depend only on the currency code. Kept for API compatibility.
    public static func decimalAmount(_ amount: Int, currencyCode: String, localeIdentifier: String? = nil) -> NSDecimalNumber {
        let maximumFractionDigits = minorDigits(for: currencyCode)
        let decimalMinorAmount = NSDecimalNumber(value: amount)
        return decimalMinorAmount.multiplying(byPowerOf10: Int16(-maximumFractionDigits))
    }
    
    private static func defaultFormatter(currencyCode: String, localeIdentifier: String?) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        if let localeIdentifier {
            formatter.locale = Locale(identifier: localeIdentifier)
        }
        formatter.maximumFractionDigits = minorDigits(for: currencyCode)
        return formatter
    }
    
    private static func minorDigits(for currencyCode: String) -> Int {
        CurrencyMinorDigitsProvider().minorDigits(for: currencyCode)
    }

}
