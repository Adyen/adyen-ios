//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

private extension [PaymentMethodField] {
    var isAnyFieldRequired: Bool {
        contains { $0.isRequired }
    }
}

private struct PaymentMethodField: Decodable {
    
    fileprivate var key: String
    
    fileprivate var type: String
    
    fileprivate var isOptional: Bool?
    
    fileprivate var isRequired: Bool {
        isOptional.map { !$0 } ?? true
    }
    
    private enum CodingKeys: String, CodingKey {
        case key, type, isOptional = "optional"
    }
}

// swiftlint:disable file_length
internal enum AnyPaymentMethodDecoder {
    
    private static var decoders: [PaymentMethodType: PaymentMethodDecoder] = [
        // Unsupported payment methods
        .bcmcMobileQR: UnsupportedPaymentMethodDecoder(),
        .weChatMiniProgram: UnsupportedPaymentMethodDecoder(),
        .weChatQR: UnsupportedPaymentMethodDecoder(),
        .weChatPayWeb: UnsupportedPaymentMethodDecoder(),
        .googlePay: UnsupportedPaymentMethodDecoder(),
        .afterpay: UnsupportedPaymentMethodDecoder(),
        .androidPay: UnsupportedPaymentMethodDecoder(),
        .amazonPay: UnsupportedPaymentMethodDecoder(),
        .upiQr: UnsupportedPaymentMethodDecoder(),
        .upiIntent: UnsupportedPaymentMethodDecoder(),
        .upiCollect: UnsupportedPaymentMethodDecoder(),
                                                                              
        // Supported payment methods
        .card: CardPaymentMethodDecoder(),
        .scheme: CardPaymentMethodDecoder(),
        .entercash: IssuerListPaymentMethodDecoder(),
        .eps: IssuerListPaymentMethodDecoder(),
        .dotpay: IssuerListPaymentMethodDecoder(),
        .onlineBankingPoland: IssuerListPaymentMethodDecoder(),
        .openBankingUK: IssuerListPaymentMethodDecoder(),
        .molPayEBankingFPXMY: IssuerListPaymentMethodDecoder(),
        .molPayEBankingTH: IssuerListPaymentMethodDecoder(),
        .molPayEBankingVN: IssuerListPaymentMethodDecoder(),
        .sepaDirectDebit: SEPADirectDebitPaymentMethodDecoder(),
        .bacsDirectDebit: BACSDirectDebitPaymentMethodDecoder(),
        .achDirectDebit: ACHDirectDebitPaymentMethodDecoder(),
        .applePay: ApplePayPaymentMethodDecoder(),
        .payPal: PayPalPaymentMethodDecoder(),
        .bizum: InstantPaymentMethodDecoder(),
        .bcmc: BCMCCardPaymentMethodDecoder(),
        .weChatPaySDK: WeChatPayPaymentMethodDecoder(),
        .qiwiWallet: QiwiWalletPaymentMethodDecoder(),
        .mbWay: MBWayPaymentMethodDecoder(),
        .blik: BLIKPaymentMethodDecoder(),
        .dokuWallet: DokuPaymentMethodDecoder(),
        .dokuAlfamart: DokuPaymentMethodDecoder(),
        .dokuIndomaret: DokuPaymentMethodDecoder(),
        .giftcard: GiftCardPaymentMethodDecoder(),
        .mealVoucherSodexo: MealVoucherPaymentMethodDecoder(),
        .mealVoucherNatixis: MealVoucherPaymentMethodDecoder(),
        .mealVoucherGroupeUp: MealVoucherPaymentMethodDecoder(),
        .econtextSevenEleven: SevenElevenPaymentMethodDecoder(),
        .econtextStores: EContextStoresPaymentMethodDecoder(),
        .econtextATM: EContextATMPaymentMethodDecoder(),
        .econtextOnline: EContextOnlinePaymentMethodDecoder(),
        .boletoBancario: BoletoPaymentMethodDecoder(),
        .boletoBancarioSantander: BoletoPaymentMethodDecoder(),
        .boletoBancarioItau: BoletoPaymentMethodDecoder(),
        .primeiroPayBoleto: BoletoPaymentMethodDecoder(),
        .affirm: AffirmPaymentMethodDecoder(),
        .atome: AtomePaymentMethodDecoder(),
        .onlineBankingCZ: OnlineBankingPaymentMethodDecoder(),
        .onlineBankingSK: OnlineBankingPaymentMethodDecoder(),
        .upi: UPIPaymentMethodDecoder(),
        .cashAppPay: CashAppPayPaymentMethodDecoder(),
        .twint: TwintPaymentMethodDecoder(),
        .payByBankAISDD: PayByBankUSPaymentMethodDecoder(),
        .payTo: PayToPaymentMethodDecoder(),
        .iris: InstantPaymentMethodDecoder(),
        .ideal: InstantPaymentMethodDecoder()
    ]
    
    private static var defaultDecoder: PaymentMethodDecoder = InstantPaymentMethodDecoder()
    
    internal static func decode(from decoder: Decoder) -> AnyPaymentMethod {
        do {
            let container = try decoder.container(keyedBy: AnyPaymentMethod.CodingKeys.self)
            let type = try PaymentMethodType(rawValue: container.decode(String.self, forKey: .type))
            let isStored = decoder.codingPath.contains { $0.stringValue == PaymentMethods.CodingKeys.stored.stringValue }
            let brand = try? container.decode(String.self, forKey: .brand)
            let isIssuersList = try container.containsValue(.issuers)
            
            // This is a hack to handle stored Bancontact as a separate
            // payment method, even though Bancontact is just another
            // scheme of a card payment method,
            // Since Bancontact doesn't need CVC.
            // Please consider using a composite matching hashable struct,
            // That includes brand, type, isStored, and requiresDetails,
            // This matching struct will be used as the key to the decoders
            // dictionary.
            if isStored, brand == "bcmc", type == .scheme {
                return try decoders[.bcmc, default: defaultDecoder].decode(from: decoder, isStored: true)
            }
            
            // Use type-specific decoder if available
            if let type, let paymentDecoder = decoders[type] {
                return try paymentDecoder.decode(from: decoder, isStored: isStored)
            }
            
            // Fallback: decode unknown payment methods with issuers as IssuerListPaymentMethod
            if isIssuersList {
                return try IssuerListPaymentMethodDecoder().decode(from: decoder, isStored: isStored)
            }
            
            return try defaultDecoder.decode(from: decoder, isStored: isStored)
        } catch {
            return .none
        }
    }
    
    internal static func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod {
        let paymentDecoder = decoders[paymentMethod.type] ?? defaultDecoder
        return paymentDecoder.anyPaymentMethod(from: paymentMethod) ?? .instant(paymentMethod)
    }
}

private protocol PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod
    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod?
}

private extension PaymentMethodDecoder {

    /// Decodes a payment method together with the values in its `configuration` that apply to any payment method.
    func decodePaymentMethod<T: PaymentMethod & PaymentMethodConfigurationProviding>(
        _ type: T.Type,
        from decoder: Decoder
    ) throws -> T {
        var paymentMethod = try T(from: decoder)
        paymentMethod.sharedConfiguration = PaymentMethodConfiguration(from: decoder)
        return paymentMethod
    }
}

private struct CardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedCard(decodePaymentMethod(StoredCardPaymentMethod.self, from: decoder))
        } else {
            return try .card(decodePaymentMethod(CardPaymentMethod.self, from: decoder))
        }
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredCardPaymentMethod {
            return .storedCard(method)
        }
        if let method = paymentMethod as? CardPaymentMethod {
            return .card(method)
        }
        return nil
    }
}

private struct BCMCCardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedBCMC(decodePaymentMethod(StoredBCMCPaymentMethod.self, from: decoder))
        } else {
            return try .card(decodePaymentMethod(BCMCPaymentMethod.self, from: decoder))
        }
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredBCMCPaymentMethod {
            return .storedBCMC(method)
        }
        if let method = paymentMethod as? BCMCPaymentMethod {
            return .card(method)
        }
        return nil
    }
}

private struct IssuerListPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .issuerList(decodePaymentMethod(IssuerListPaymentMethod.self, from: decoder))
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? IssuerListPaymentMethod).map { .issuerList($0) }
    }
}

private struct SEPADirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .sepaDirectDebit(decodePaymentMethod(SEPADirectDebitPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? SEPADirectDebitPaymentMethod).map { .sepaDirectDebit($0) }
    }
}

private struct BACSDirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .bacsDirectDebit(decodePaymentMethod(BACSDirectDebitPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? BACSDirectDebitPaymentMethod).map { .bacsDirectDebit($0) }
    }
}

private struct ACHDirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedAchDirectDebit(decodePaymentMethod(StoredACHDirectDebitPaymentMethod.self, from: decoder))
        } else {
            return try .achDirectDebit(decodePaymentMethod(ACHDirectDebitPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredACHDirectDebitPaymentMethod {
            return .storedAchDirectDebit(method)
        }
        if let method = paymentMethod as? ACHDirectDebitPaymentMethod {
            return .achDirectDebit(method)
        }
        return nil
    }
}

private struct ApplePayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .applePay(decodePaymentMethod(ApplePayPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? ApplePayPaymentMethod).map { .applePay($0) }
    }
}

private struct PayPalPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayPal(decodePaymentMethod(StoredPayPalPaymentMethod.self, from: decoder))
        } else {
            return try .instant(decodePaymentMethod(InstantPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredPayPalPaymentMethod {
            return .storedPayPal(method)
        }
        if let method = paymentMethod as? InstantPaymentMethod {
            return .instant(method)
        }
        return nil
    }
}

private struct InstantPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedInstant(decodePaymentMethod(StoredInstantPaymentMethod.self, from: decoder))
        } else {
            return try .instant(decodePaymentMethod(InstantPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredInstantPaymentMethod {
            return .storedInstant(method)
        }
        if let method = paymentMethod as? InstantPaymentMethod {
            return .instant(method)
        }
        return nil
    }
}

private struct WeChatPayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .weChatPay(decodePaymentMethod(WeChatPayPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? WeChatPayPaymentMethod).map { .weChatPay($0) }
    }
}

private struct UnsupportedPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        .none
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        nil
    }
}

private struct QiwiWalletPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .qiwiWallet(decodePaymentMethod(QiwiWalletPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? QiwiWalletPaymentMethod).map { .qiwiWallet($0) }
    }
}

private struct MBWayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .mbWay(decodePaymentMethod(MBWayPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? MBWayPaymentMethod).map { .mbWay($0) }
    }
}

private struct BLIKPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedBlik(decodePaymentMethod(StoredBLIKPaymentMethod.self, from: decoder))
        } else {
            return try .blik(decodePaymentMethod(BLIKPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredBLIKPaymentMethod {
            return .storedBlik(method)
        }
        if let method = paymentMethod as? BLIKPaymentMethod {
            return .blik(method)
        }
        return nil
    }
}

private struct PayByBankUSPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayByBankUS(decodePaymentMethod(StoredPayByBankUSPaymentMethod.self, from: decoder))
        } else {
            return try .payByBankUS(decodePaymentMethod(PayByBankUSPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredPayByBankUSPaymentMethod {
            return .storedPayByBankUS(method)
        }
        if let method = paymentMethod as? PayByBankUSPaymentMethod {
            return .payByBankUS(method)
        }
        return nil
    }
}

private struct DokuPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .doku(decodePaymentMethod(DokuPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? DokuPaymentMethod).map { .doku($0) }
    }
}

private struct GiftCardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .giftcard(decodePaymentMethod(GiftCardPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? GiftCardPaymentMethod).map { .giftcard($0) }
    }
}

private struct MealVoucherPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .mealVoucher(decodePaymentMethod(MealVoucherPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? MealVoucherPaymentMethod).map { .mealVoucher($0) }
    }
}

private struct SevenElevenPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .sevenEleven(decodePaymentMethod(SevenElevenPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? SevenElevenPaymentMethod).map { .sevenEleven($0) }
    }
}

private struct EContextStoresPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextStores(decodePaymentMethod(EContextPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethod).map { .econtextStores($0) }
    }
}

private struct EContextATMPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextATM(decodePaymentMethod(EContextPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethod).map { .econtextATM($0) }
    }
}

private struct EContextOnlinePaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextOnline(decodePaymentMethod(EContextPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethod).map { .econtextOnline($0) }
    }
}

private struct BoletoPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .boletoBancarioSantander(decodePaymentMethod(BoletoPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? BoletoPaymentMethod).map { .boletoBancarioSantander($0) }
    }
}

private struct AffirmPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .affirm(decodePaymentMethod(AffirmPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? AffirmPaymentMethod).map { .affirm($0) }
    }
}

private struct AtomePaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .atome(decodePaymentMethod(AtomePaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? AtomePaymentMethod).map { .atome($0) }
    }
}

private struct OnlineBankingPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .onlineBanking(decodePaymentMethod(OnlineBankingPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? OnlineBankingPaymentMethod).map { .onlineBanking($0) }
    }
}

private struct UPIPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .upi(decodePaymentMethod(UPIPaymentMethod.self, from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        (paymentMethod as? UPIPaymentMethod).map { .upi($0) }
    }
}

private struct CashAppPayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        #if canImport(PayKit)
            if isStored {
                return try .storedCashAppPay(decodePaymentMethod(StoredCashAppPayPaymentMethod.self, from: decoder))
            } else {
                return try .cashAppPay(decodePaymentMethod(CashAppPayPaymentMethod.self, from: decoder))
            }
        #else
            return .none
        #endif
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        #if canImport(PayKit)
            if let method = paymentMethod as? StoredCashAppPayPaymentMethod {
                return .storedCashAppPay(method)
            }
            if let method = paymentMethod as? CashAppPayPaymentMethod {
                return .cashAppPay(method)
            }
        #endif
        
        return nil
    }
}

private struct TwintPaymentMethodDecoder: PaymentMethodDecoder {

    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        #if canImport(TwintSDK)
            if isStored {
                return try .storedTwint(decodePaymentMethod(StoredTwintPaymentMethod.self, from: decoder))
            } else {
                return try .twint(decodePaymentMethod(TwintPaymentMethod.self, from: decoder))
            }
        #else
            var paymentMethod = InstantPaymentMethod(type: .twint, name: "Twint")
            paymentMethod.sharedConfiguration = PaymentMethodConfiguration(from: decoder)
            return AnyPaymentMethod(paymentMethod)
        #endif
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        #if canImport(TwintSDK)
            if let method = paymentMethod as? TwintPaymentMethod {
                return .twint(method)
            }
            if let method = paymentMethod as? StoredTwintPaymentMethod {
                return .storedTwint(method)
            }
        #endif
            
        return nil
    }
}

private struct PayToPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayTo(decodePaymentMethod(StoredPayToPaymentMethod.self, from: decoder))
        } else {
            return try .payTo(decodePaymentMethod(PayToPaymentMethod.self, from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethod) -> AnyPaymentMethod? {
        switch paymentMethod {
        case let regular as PayToPaymentMethod:
            return .payTo(regular)
        case let stored as StoredPayToPaymentMethod:
            return .storedPayTo(stored)
        default:
            return nil
        }
    }
}

// swiftlint:enable file_length
