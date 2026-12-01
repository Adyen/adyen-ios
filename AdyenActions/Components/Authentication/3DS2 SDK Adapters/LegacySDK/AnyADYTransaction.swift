//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@preconcurrency import Adyen3DS2
import Foundation

@MainActor
internal protocol AnyADYTransaction {

    var authenticationParameters: AnyAuthenticationRequestParameters { get }

    func performChallenge(with parameters: ADYChallengeParameters, completionHandler: @escaping @MainActor (AnyChallengeResult?, Error?) -> Void)
}

extension ADYTransaction: @preconcurrency AnyADYTransaction {

    internal var authenticationParameters: AnyAuthenticationRequestParameters {
        authenticationRequestParameters
    }

    internal func performChallenge(
        with parameters: ADYChallengeParameters,
        completionHandler: @escaping @MainActor (AnyChallengeResult?, Error?) -> Void
    ) {
        performChallenge(
            with: parameters,
            completionHandler: { (result: ADYChallengeResult?, error: Error?) in
                // The 3DS2 SDK delivers its callbacks on the main thread.
                let snapshot = result.map { ChallengeResultSnapshot(transactionStatus: $0.transactionStatus) }
                Task { @MainActor in
                    completionHandler(snapshot, error)
                }
            }
        )
    }
}

private struct ChallengeResultSnapshot: AnyChallengeResult {

    let transactionStatus: String
}
