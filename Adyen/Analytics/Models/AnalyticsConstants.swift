//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

package enum AnalyticsConstants {
    
    /// A constant to pass into the payment data object in the case where fetching the checkout attempt Id fails.
    package static let fetchCheckoutAttemptIdFailed = "fetch-checkoutAttemptId-failed"

    package static let analyticsRequestPath = "checkoutanalytics/v3/analytics"
    
    package static let dropInComponentIdentifier = "dropin"

    /// Struct to hold error codes as type-safe static variables.
    package struct ErrorCode {
        
        package static let redirectFailed = ErrorCode(600)
        package static let redirectParseFailed = ErrorCode(601)
        package static let encryptionError = ErrorCode(610)
        package static let thirdPartyError = ErrorCode(611)
        package static let apiErrorPayments = ErrorCode(620)
        package static let apiErrorDetails = ErrorCode(621)
        package static let apiErrorThreeDS2 = ErrorCode(622)
        package static let apiErrorOrder = ErrorCode(624)
        package static let apiErrorPublicKeyFetch = ErrorCode(625)
        package static let apiErrorNativeRedirect = ErrorCode(626)
        package static let threeDS2PaymentDataMissing = ErrorCode(700)
        package static let threeDS2TokenMissing = ErrorCode(701)
        package static let threeDS2DecodingFailed = ErrorCode(704)
        package static let threeDS2FingerprintCreationFailed = ErrorCode(705)
        package static let threeDS2TransactionCreationFailed = ErrorCode(706)
        package static let threeDS2TransactionMissing = ErrorCode(707)
        package static let threeDS2FingerprintHandlingFailed = ErrorCode(708)
        package static let threeDS2ChallengeHandlingFailed = ErrorCode(709)
        
        package init(_ rawValue: Int) {
            self.rawValue = rawValue
        }
        
        private var rawValue: Int
        
        package var stringValue: String {
            String(rawValue)
        }
    }
    
    package enum ValidationErrorCodes {
        
        package static let cardNumberEmpty = 900
        package static let cardNumberPartial = 901
        package static let cardLuhnCheckFailed = 902
        package static let cardUnsupported = 903
        package static let expiryDateEmpty = 910
        package static let expiryDatePartial = 911
        package static let cardExpired = 912
        package static let expiryDateTooFar = 913
        package static let securityCodeEmpty = 920
        package static let securityCodePartial = 921
        package static let holderNameEmpty = 925
        package static let brazilSSNEmpty = 926
        package static let brazilSSNPartial = 927
        package static let postalCodeEmpty = 934
        package static let postalCodePartial = 935
        package static let kcpPasswordEmpty = 940
        package static let kcpPasswordPartial = 941
        package static let kcpFieldEmpty = 942
        package static let kcpFieldPartial = 943
    }
}
