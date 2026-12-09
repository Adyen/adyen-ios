//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import Foundation
import Testing

struct CardFundingSourceTests {

    @Test
    func coding_givenKnownValue_shouldRoundTripAsString() throws {
        for (fundingSource, rawValue) in [(CardFundingSource.debit, "debit"), (.credit, "credit")] {
            let data = try JSONEncoder().encode(fundingSource)

            #expect(fundingSource.rawValue == rawValue)
            #expect(String(data: data, encoding: .utf8) == "\"\(rawValue)\"")
            #expect(try JSONDecoder().decode(CardFundingSource.self, from: data) == fundingSource)
        }
    }

    @Test
    func decoding_givenUnknownValue_shouldKeepRawValue() throws {
        let fundingSource = try JSONDecoder().decode(CardFundingSource.self, from: Data("\"prepaid\"".utf8))

        #expect(fundingSource.rawValue == "prepaid")
        #expect(fundingSource != .debit)
        #expect(fundingSource != .credit)
    }

    @Test
    func cardPaymentMethod_givenUnknownFundingSource_shouldDecode() throws {
        var dictionary = creditCardDictionary
        dictionary["fundingSource"] = "prepaid"

        let paymentMethod = try AdyenCoder.decode(dictionary) as CardPaymentMethodModel

        #expect(paymentMethod.fundingSource?.rawValue == "prepaid")
        #expect(paymentMethod.brands == [.masterCard, .visa, .americanExpress])
    }
}
