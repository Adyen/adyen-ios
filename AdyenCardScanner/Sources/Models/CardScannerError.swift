//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// An error that occurs while scanning a card.
package struct CardScannerError: LocalizedError {

    /// The kind of card scanner error.
    package enum Kind {
        /// The camera couldn't be set up.
        case cameraSetup
        /// The captured image couldn't be processed.
        case photoProcessing
        /// The shopper denied camera access.
        case authorizationDenied
        /// The capture session couldn't be configured.
        case capture
    }

    // MARK: - Properties

    /// The kind of error.
    package var kind: Kind
    /// The system error that caused this error, if any.
    package var underlyingError: Error?
    package var errorDescription: String? {
        (underlyingError as? LocalizedError)?.errorDescription
    }
}
