//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A generic validator for dates.
package final class DateValidator: Validator {

    private let formatter: DateFormatter

    /// Initializes the date validator.
    ///
    /// - Parameters:
    ///   - format: Date format.
    ///   See [Apple docs](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/DataFormatting/Articles/dfDateFormatting10_4.html)
    package init(format: Format) {
        formatter = DateFormatter()
        formatter.dateFormat = format.rawValue
    }

    internal init(format: String) {
        formatter = DateFormatter()
        formatter.dateFormat = format
    }

    package func isValid(_ value: String) -> Bool {
        value.count == formatter.dateFormat.count && formatter.date(from: value) != nil
    }

    package func maximumLength(for _: String) -> Int {
        formatter.dateFormat.count
    }

}

extension DateValidator {

    /// Standard date formats.
    package enum Format: String {
        /// Date format for Korean Card Payment
        case kcpFormat = "yyMMdd"
    }

}
