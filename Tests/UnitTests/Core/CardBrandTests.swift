//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
import Foundation
import Testing

struct CardBrandTests {

    private static let knownBrands: [(brand: CardBrand, rawValue: String)] = [
        (.accel, "accel"),
        (.alphaBankBonusMasterCard, "mcalphabankbonus"),
        (.alphaBankBonusVISA, "visaalphabankbonus"),
        (.argencard, "argencard"),
        (.americanExpress, "amex"),
        (.bcmc, "bcmc"),
        (.bijenkorfCard, "bijcard"),
        (.cabal, "cabal"),
        (.carteBancaire, "cartebancaire"),
        (.cencosud, "cencosud"),
        (.chequeDejeneur, "chequeDejeneur"),
        (.chinaUnionPay, "cup"),
        (.codensa, "codensa"),
        (.creditUnion24, "cu24"),
        (.dankort, "dankort"),
        (.dankortVISA, "visadankort"),
        (.diners, "diners"),
        (.discover, "discover"),
        (.elo, "elo"),
        (.forbrugsforeningen, "forbrugsforeningen"),
        (.hiper, "hiper"),
        (.hipercard, "hipercard"),
        (.jcb, "jcb"),
        (.karenMillen, "karenmillen"),
        (.kcp, "kcp_creditcard"),
        (.koreanLocalCard, "korean_local_card"),
        (.laser, "laser"),
        (.maestro, "maestro"),
        (.maestroUK, "maestrouk"),
        (.masterCard, "mc"),
        (.mir, "mir"),
        (.naranja, "naranja"),
        (.netplus, "netplus"),
        (.nyce, "nyce"),
        (.oasis, "oasis"),
        (.pulse, "pulse"),
        (.shopping, "shopping"),
        (.solo, "solo"),
        (.star, "star"),
        (.troy, "troy"),
        (.uatp, "uatp"),
        (.visa, "visa"),
        (.warehouse, "warehouse")
    ]

    @Test(arguments: [CardBrand.accel, .pulse, .star, .nyce])
    func isLogoHidden_givenUSDebitBrand_shouldReturnTrue(brand: CardBrand) {
        #expect(brand.isLogoHidden)
    }

    @Test(arguments: [CardBrand.visa, .masterCard, .americanExpress, .carteBancaire, .bcmc, CardBrand(rawValue: "star_debit")])
    func isLogoHidden_givenOtherBrand_shouldReturnFalse(brand: CardBrand) {
        #expect(!brand.isLogoHidden)
    }

    @Test
    func rawValue_givenKnownBrand_shouldMatchAPIValue() {
        for (brand, rawValue) in Self.knownBrands {
            #expect(brand.rawValue == rawValue)
            #expect(CardBrand(rawValue: rawValue) == brand)
        }
    }

    @Test
    func init_givenUnknownRawValue_shouldKeepRawValue() {
        let brand = CardBrand(rawValue: "eftpos_australia")

        #expect(brand.rawValue == "eftpos_australia")
        #expect(brand.name == "eftpos australia")
        #expect(!Self.knownBrands.map(\.brand).contains(brand))
    }

    @Test
    func coding_givenAnyBrand_shouldRoundTripAsString() throws {
        let brands = Self.knownBrands + [(CardBrand(rawValue: "eftpos_australia"), "eftpos_australia")]

        for (brand, rawValue) in brands {
            let data = try JSONEncoder().encode(brand)

            #expect(String(data: data, encoding: .utf8) == "\"\(rawValue)\"")
            #expect(try JSONDecoder().decode(CardBrand.self, from: data) == brand)
        }
    }
}
