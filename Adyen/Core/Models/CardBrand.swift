//
// Copyright (c) 2017 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A card brand, such as Visa or Mastercard.
///
/// Use the static properties to refer to known brands, for example to limit the brands a card component accepts
/// with `CardConfiguration.supportedCardBrands(_:)`. To refer to a brand without a static property,
/// create it from its raw value with ``init(rawValue:)``.
public struct CardBrand: RawRepresentable, Hashable, Codable, Sendable {

    /// The raw value as returned in the `/paymentMethods` response, such as `"mc"` or `"visa"`.
    public let rawValue: String

    /// Creates a card brand with the given raw value.
    /// - Parameter rawValue: The raw value as returned in the `/paymentMethods` response.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    // MARK: - Coding

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    // MARK: - Known brands
    
    /// Accel
    public static let accel = CardBrand(rawValue: "accel")
    
    /// Alpha Bank Bonus MasterCard
    public static let alphaBankBonusMasterCard = CardBrand(rawValue: "mcalphabankbonus")
    
    /// Alpha Bank Bonus VISA
    public static let alphaBankBonusVISA = CardBrand(rawValue: "visaalphabankbonus")
    
    /// Argencard
    public static let argencard = CardBrand(rawValue: "argencard")
    
    /// American Express
    public static let americanExpress = CardBrand(rawValue: "amex")
    
    /// BCMC
    public static let bcmc = CardBrand(rawValue: "bcmc")
    
    /// de Bijenkorf Card
    public static let bijenkorfCard = CardBrand(rawValue: "bijcard")
    
    /// Cabal
    public static let cabal = CardBrand(rawValue: "cabal")
    
    /// Carte Bancaire
    public static let carteBancaire = CardBrand(rawValue: "cartebancaire")
    
    /// Cencosud
    public static let cencosud = CardBrand(rawValue: "cencosud")
    
    /// Chèque Déjeuner
    public static let chequeDejeneur = CardBrand(rawValue: "chequeDejeneur")
    
    /// China UnionPay
    public static let chinaUnionPay = CardBrand(rawValue: "cup")
    
    /// Codensa
    public static let codensa = CardBrand(rawValue: "codensa")
    
    /// Credit Union 24
    public static let creditUnion24 = CardBrand(rawValue: "cu24")
    
    /// Dankort
    public static let dankort = CardBrand(rawValue: "dankort")
    
    /// Dankort VISA
    public static let dankortVISA = CardBrand(rawValue: "visadankort")
    
    /// Diners Club
    public static let diners = CardBrand(rawValue: "diners")
    
    /// Discover
    public static let discover = CardBrand(rawValue: "discover")
    
    /// Elo
    public static let elo = CardBrand(rawValue: "elo")
    
    /// Forbrugsforeningen
    public static let forbrugsforeningen = CardBrand(rawValue: "forbrugsforeningen")
    
    /// Hiper
    public static let hiper = CardBrand(rawValue: "hiper")
    
    /// Hipercard
    public static let hipercard = CardBrand(rawValue: "hipercard")
    
    /// JCB
    public static let jcb = CardBrand(rawValue: "jcb")
    
    /// KarenMillen
    public static let karenMillen = CardBrand(rawValue: "karenmillen")
    
    /// Korea Cyber Payment
    public static let kcp = CardBrand(rawValue: "kcp_creditcard")
    
    /// Korean local card
    public static let koreanLocalCard = CardBrand(rawValue: "korean_local_card")
    
    /// Laser (Discontinued in 2014)
    public static let laser = CardBrand(rawValue: "laser")
    
    /// Maestro
    public static let maestro = CardBrand(rawValue: "maestro")
    
    /// Maestro UK
    public static let maestroUK = CardBrand(rawValue: "maestrouk")
    
    /// MasterCard
    public static let masterCard = CardBrand(rawValue: "mc")
    
    /// Mir
    public static let mir = CardBrand(rawValue: "mir")
    
    /// Naranja
    public static let naranja = CardBrand(rawValue: "naranja")
    
    /// Net+
    public static let netplus = CardBrand(rawValue: "netplus")
    
    /// NYCE
    public static let nyce = CardBrand(rawValue: "nyce")
    
    /// Oasis
    public static let oasis = CardBrand(rawValue: "oasis")
    
    /// Pulse
    public static let pulse = CardBrand(rawValue: "pulse")
    
    /// Shopping
    public static let shopping = CardBrand(rawValue: "shopping")
    
    /// Solo
    public static let solo = CardBrand(rawValue: "solo")
    
    /// STAR
    public static let star = CardBrand(rawValue: "star")
    
    /// Troy
    public static let troy = CardBrand(rawValue: "troy")
    
    /// Universal Air Travel Plan
    public static let uatp = CardBrand(rawValue: "uatp")
    
    /// VISA
    public static let visa = CardBrand(rawValue: "visa")
    
    /// The Warehouse
    public static let warehouse = CardBrand(rawValue: "warehouse")

    /// The brand name of the card type
    ///
    /// - Warning: Currently only intended to be used as `accessibilityLabel` as it's not localized
    package var name: String {
        switch self {
        case .accel: return "Accel"
        case .alphaBankBonusMasterCard: return "Alpha Bank Bonus MasterCard"
        case .alphaBankBonusVISA: return "Alpha Bank Bonus VISA"
        case .argencard: return "Argencard"
        case .americanExpress: return "American Express"
        case .bcmc: return "BCMC"
        case .bijenkorfCard: return "de Bijenkorf Card"
        case .cabal: return "Cabal"
        case .carteBancaire: return "Carte Bancaire"
        case .cencosud: return "Cencosud"
        case .chequeDejeneur: return "Chèque Déjeuner"
        case .chinaUnionPay: return "China UnionPay"
        case .codensa: return "Codensa"
        case .creditUnion24: return "Credit Union 24"
        case .dankort: return "Dankort"
        case .dankortVISA: return "Dankort VISA"
        case .diners: return "Diners Club"
        case .discover: return "Discover"
        case .elo: return "Elo"
        case .forbrugsforeningen: return "Forbrugsforeningen"
        case .hiper: return "Hiper"
        case .hipercard: return "Hipercard"
        case .jcb: return "JCB"
        case .karenMillen: return "KarenMillen"
        case .kcp: return "Korea Cyber Payment"
        case .koreanLocalCard: return "Korean local card"
        case .laser: return "Laser"
        case .maestro: return "Maestro"
        case .maestroUK: return "Maestro UK"
        case .masterCard: return "MasterCard"
        case .mir: return "Mir"
        case .naranja: return "Naranja"
        case .netplus: return "Net+"
        case .nyce: return "NYCE"
        case .oasis: return "Oasis"
        case .pulse: return "Pulse"
        case .shopping: return "Shopping"
        case .solo: return "Solo"
        case .star: return "STAR"
        case .troy: return "Troy"
        case .uatp: return "Universal Air Travel Plan"
        case .visa: return "VISA"
        case .warehouse: return "The Warehouse"
        default: return rawValue.replacingOccurrences(of: "_", with: " ")
        }
    }
}

extension CardBrand {
    
    internal var pattern: String? {
        switch self { // NOSONAR
        case .alphaBankBonusMasterCard:
            return "^(510099)[0-9]{0,10}$"
        case .alphaBankBonusVISA:
            return "^(450903)[0-9]{0,10}$"
        case .americanExpress:
            return "^3[47][0-9]{0,13}$"
        case .argencard:
            return "^(50)(1)\\d*$"
        case .bcmc:
            return "^((6703)[0-9]{0,15}|(479658|606005)[0-9]{0,13})$"
        case .bijenkorfCard:
            return "^(5100081)[0-9]{0,9}$"
        case .cabal:
            return "^(58|6[03])([03469])\\d*$"
        case .carteBancaire:
            return "^[4-6][0-9]{0,15}$"
        case .codensa:
            return "^(590712)[0-9]{0,10}$"
        case .chinaUnionPay:
            return "^(62|81)[0-9]{0,17}$"
        case .dankort:
            return "^(5|50|501|5019[0-9]{0,12}|4|45|457|4571[0-9]{0,12}|3|35|357|3571[0-9]{0,12})$"
        case .dankortVISA:
            return "^(4571)[0-9]{0,12}$"
        case .diners:
            return "^(3[60])[0-9]{0,12}$"
        case .discover:
            return "^(6011[0-9]{0,12}|(644|645|646|647|648|649)[0-9]{0,13}|65[0-9]{0,14})$"
        case .elo:
            return "^((((506699)|(506770)|(506771)|(506772)|(506773)|(506774)|(506775)|(506776)|(506777)|(506778)"
                + "|(401178)|(438935)|(451416)|(457631)|(457632)|(504175)|(627780)|(636368)|(636297))[0-9]"
                + "{0,10})|((50676)|(50675)|(50674)|(50673)|(50672)|(50671)|(50670))[0-9]{0,11})$"
        case .forbrugsforeningen:
            return "^(60)(0)\\d*$"
        case .hiper:
            return "^(637095|637599|637609|637612)[0-9]{0,10}$"
        case .hipercard:
            return "^(606282)[0-9]{0,10}$"
        case .jcb:
            return "^(352[8,9]{1}[0-9]{0,15}|35[4-8]{1}[0-9]{0,16})$"
        case .karenMillen:
            return "^(98261465)[0-9]{0,8}$"
        case .laser:
            return "^(6304|6706|6709|6771)[0-9]{0,15}$"
        case .maestro:
            return "^(5[0|6-8][0-9]{0,17}|6[0-9]{0,18})$"
        case .maestroUK:
            return "^(6759)[0-9]{0,15}$"
        case .masterCard:
            return "^(5[1-5][0-9]{0,14}|2[2-7][0-9]{0,14})$"
        case .mir:
            return "^(220)[0-9]{0,16}$"
        case .naranja:
            return "^(37|40|5[28])([279])\\d*$"
        case .oasis:
            return "^(982616)[0-9]{0,10}$"
        case .shopping:
            return "^(27|58|60)([39])\\d*$"
        case .solo:
            return "^(6767)[0-9]{0,15}$"
        case .troy:
            return "^(97)(9)\\d*$"
        case .uatp:
            return "^1[0-9]{0,14}$"
        case .visa:
            return "^4[0-9]{0,19}$"
        case .warehouse:
            return "^(982633)[0-9]{0,10}$"
        case .koreanLocalCard:
            return "^94[0-9]{0,18}$"
        default:
            return nil
        }
    }
}

extension CardBrand {

    package func matches(cardNumber: String) -> Bool {
        guard let pattern else {
            return false
        }
        
        do {
            let regularExpression = try NSRegularExpression(pattern: pattern, options: [])
            let range = NSRange(location: 0, length: cardNumber.count)
            
            return regularExpression.firstMatch(in: cardNumber, options: [], range: range) != nil
        } catch {
            return false
        }
    }
}

extension CardBrand {

    /// US debit brands are sent in the bin lookup, but their logos are not shown.
    package var isLogoHidden: Bool {
        [.accel, .pulse, .star, .nyce].contains(self)
    }
}
