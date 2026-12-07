//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
import Foundation
import Testing

struct CheckoutResultCodeTests {

    private static let knownCodes: [(code: CheckoutResultCode, rawValue: String)] = [
        (.authenticationFinished, "AuthenticationFinished"),
        (.authenticationNotRequired, "AuthenticationNotRequired"),
        (.authorised, "Authorised"),
        (.refused, "Refused"),
        (.pending, "Pending"),
        (.cancelled, "Cancelled"),
        (.error, "Error"),
        (.received, "Received"),
        (.redirectShopper, "RedirectShopper"),
        (.identifyShopper, "IdentifyShopper"),
        (.challengeShopper, "ChallengeShopper"),
        (.presentToShopper, "PresentToShopper")
    ]

    @Test
    func rawValue_givenKnownCode_shouldMatchAPIValue() {
        for (code, rawValue) in Self.knownCodes {
            #expect(code.rawValue == rawValue)
            #expect(CheckoutResultCode(rawValue: rawValue) == code)
        }
    }

    @Test
    func decoding_givenKnownCode_shouldReturnKnownValue() throws {
        for (code, rawValue) in Self.knownCodes {
            #expect(try decode(rawValue) == code)
        }
    }

    @Test
    func decoding_givenUnknownCode_shouldKeepRawValue() throws {
        let code = try decode("SomeFutureCode")

        #expect(code.rawValue == "SomeFutureCode")
        #expect(!Self.knownCodes.map(\.code).contains(code))
    }

    @Test(arguments: ["Authorised", "Received", "Pending"])
    func isSuccessful_givenSuccessfulCode_shouldReturnTrue(rawValue: String) {
        #expect(CheckoutResultCode(rawValue: rawValue).isSuccessful)
    }

    @Test(arguments: [
        "AuthenticationFinished",
        "AuthenticationNotRequired",
        "Refused",
        "Cancelled",
        "Error",
        "RedirectShopper",
        "IdentifyShopper",
        "ChallengeShopper",
        "PresentToShopper",
        "SomeFutureCode"
    ])
    func isSuccessful_givenOtherCode_shouldReturnFalse(rawValue: String) {
        #expect(!CheckoutResultCode(rawValue: rawValue).isSuccessful)
    }

    private func decode(_ rawValue: String) throws -> CheckoutResultCode {
        try JSONDecoder().decode(CheckoutResultCode.self, from: Data("\"\(rawValue)\"".utf8))
    }
}
