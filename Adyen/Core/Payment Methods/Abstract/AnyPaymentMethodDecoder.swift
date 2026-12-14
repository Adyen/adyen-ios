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
        .weChatPayMiniProgram: UnsupportedPaymentMethodDecoder(),
        .weChatPayQR: UnsupportedPaymentMethodDecoder(),
        .weChatPayWeb: UnsupportedPaymentMethodDecoder(),
        .googlePay: UnsupportedPaymentMethodDecoder(),
        .googlePayLegacy: UnsupportedPaymentMethodDecoder(),
        .afterpay: UnsupportedPaymentMethodDecoder(),
        .androidPay: UnsupportedPaymentMethodDecoder(),
        .amazonPay: UnsupportedPaymentMethodDecoder(),
        .upiQR: UnsupportedPaymentMethodDecoder(),
        .upiIntent: UnsupportedPaymentMethodDecoder(),
        .upiCollect: UnsupportedPaymentMethodDecoder(),
                                                                              
        // Supported payment methods
        .scheme: CardPaymentMethodDecoder(),
        .entercash: IssuerListPaymentMethodDecoder(),
        .eps: IssuerListPaymentMethodDecoder(),
        .dotpay: IssuerListPaymentMethodDecoder(),
        .onlineBankingPL: IssuerListPaymentMethodDecoder(),
        .openBankingUK: IssuerListPaymentMethodDecoder(),
        .molPayEBankingFPXMY: IssuerListPaymentMethodDecoder(),
        .molPayEBankingTH: IssuerListPaymentMethodDecoder(),
        .molPayEBankingVN: IssuerListPaymentMethodDecoder(),
        .sepaDirectDebit: SEPADirectDebitPaymentMethodDecoder(),
        .bacsDirectDebit: BACSDirectDebitPaymentMethodDecoder(),
        .achDirectDebit: ACHDirectDebitPaymentMethodDecoder(),
        .applePay: ApplePayPaymentMethodDecoder(),
        .payPal: PayPalPaymentMethodDecoder(),
        .bcmc: BCMCCardPaymentMethodDecoder(),
        .weChatPaySDK: WeChatPayPaymentMethodDecoder(),
        .qiwiWallet: QiwiWalletPaymentMethodDecoder(),
        .mbWay: MBWayPaymentMethodDecoder(),
        .blik: BLIKPaymentMethodDecoder(),
        .dokuWallet: DokuPaymentMethodDecoder(),
        .dokuAlfamart: DokuPaymentMethodDecoder(),
        .dokuIndomaret: DokuPaymentMethodDecoder(),
        .giftCard: GiftCardPaymentMethodDecoder(),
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
        .payByBank: PayByBankPaymentMethodDecoder(),
        .payByBankAISDD: PayByBankUSPaymentMethodDecoder(),
        .payTo: PayToPaymentMethodDecoder()
    ]
    
    private static var defaultDecoder: PaymentMethodDecoder = GenericPaymentMethodDecoder()
    
    internal static func decode(from decoder: Decoder) -> AnyPaymentMethod {
        do {
            let container = try decoder.container(keyedBy: AnyPaymentMethod.CodingKeys.self)
            let type = try PaymentMethodType(rawValue: container.decode(String.self, forKey: .type))
            let isStored = decoder.codingPath.contains { $0.stringValue == PaymentMethodsModel.CodingKeys.stored.stringValue }
            let brand = try? container.decode(String.self, forKey: .brand)

            // Handle stored Bancontact separately - it's a card scheme that doesn't require CVC
            if isStored, brand == "bcmc", type == .scheme {
                return try decoders[.bcmc, default: defaultDecoder].decode(from: decoder, isStored: true)
            }

            // Use type-specific decoder, falling back to default for unknown types
            let paymentDecoder = decoders[type] ?? defaultDecoder
            return try paymentDecoder.decode(from: decoder, isStored: isStored)
        } catch {
            return .none
        }
    }

    internal static func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod {
        let paymentDecoder = decoders[paymentMethod.type] ?? defaultDecoder
        return paymentDecoder.anyPaymentMethod(from: paymentMethod) ?? .generic(paymentMethod)
    }
}

private protocol PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod
    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod?
}

private struct CardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedCard(StoredCardPaymentMethodModel(from: decoder))
        } else {
            return try .card(CardPaymentMethodModel(from: decoder))
        }
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredCardPaymentMethodModel {
            return .storedCard(method)
        }
        if let method = paymentMethod as? CardPaymentMethodModel {
            return .card(method)
        }
        return nil
    }
}

private struct BCMCCardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedBCMC(StoredBCMCPaymentMethodModel(from: decoder))
        } else {
            return try .card(BCMCPaymentMethodModel(from: decoder))
        }
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredBCMCPaymentMethodModel {
            return .storedBCMC(method)
        }
        if let method = paymentMethod as? BCMCPaymentMethodModel {
            return .card(method)
        }
        return nil
    }
}

private struct IssuerListPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .issuerList(IssuerListPaymentMethodModel(from: decoder))
    }
    
    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? IssuerListPaymentMethodModel).map { .issuerList($0) }
    }
}

private struct SEPADirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .sepaDirectDebit(SEPADirectDebitPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? SEPADirectDebitPaymentMethodModel).map { .sepaDirectDebit($0) }
    }
}

private struct BACSDirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .bacsDirectDebit(BACSDirectDebitPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? BACSDirectDebitPaymentMethodModel).map { .bacsDirectDebit($0) }
    }
}

private struct ACHDirectDebitPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedAchDirectDebit(StoredACHDirectDebitPaymentMethodModel(from: decoder))
        } else {
            return try .achDirectDebit(ACHDirectDebitPaymentMethodModel(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredACHDirectDebitPaymentMethodModel {
            return .storedAchDirectDebit(method)
        }
        if let method = paymentMethod as? ACHDirectDebitPaymentMethodModel {
            return .achDirectDebit(method)
        }
        return nil
    }
}

private struct ApplePayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .applePay(ApplePayPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? ApplePayPaymentMethodModel).map { .applePay($0) }
    }
}

private struct PayPalPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayPal(StoredPayPalPaymentMethodModel(from: decoder))
        } else {
            return try .generic(GenericPaymentMethodModel(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredPayPalPaymentMethodModel {
            return .storedPayPal(method)
        }
        if let method = paymentMethod as? GenericPaymentMethodModel {
            return .generic(method)
        }
        return nil
    }
}

private struct GenericPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedGeneric(StoredGenericPaymentMethodModel(from: decoder))
        } else {
            return try .generic(GenericPaymentMethodModel(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredGenericPaymentMethodModel {
            return .storedGeneric(method)
        }
        if let method = paymentMethod as? GenericPaymentMethodModel {
            return .generic(method)
        }
        return nil
    }
}

private struct WeChatPayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .weChatPay(WeChatPayPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? WeChatPayPaymentMethodModel).map { .weChatPay($0) }
    }
}

private struct UnsupportedPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        .none
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        nil
    }
}

private struct QiwiWalletPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .qiwiWallet(QiwiWalletPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? QiwiWalletPaymentMethodModel).map { .qiwiWallet($0) }
    }
}

private struct MBWayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .mbWay(MBWayPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? MBWayPaymentMethodModel).map { .mbWay($0) }
    }
}

private struct BLIKPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedBlik(StoredBLIKPaymentMethodModel(from: decoder))
        } else {
            return try .blik(BLIKPaymentMethodModel(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredBLIKPaymentMethodModel {
            return .storedBlik(method)
        }
        if let method = paymentMethod as? BLIKPaymentMethodModel {
            return .blik(method)
        }
        return nil
    }
}

private struct PayByBankPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        let container = try decoder.container(keyedBy: AnyPaymentMethod.CodingKeys.self)
        let isIssuersList = container.contains(.issuers)

        if isIssuersList {
            return try IssuerListPaymentMethodDecoder().decode(from: decoder, isStored: isStored)
        }

        return try GenericPaymentMethodDecoder().decode(from: decoder, isStored: isStored)
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? IssuerListPaymentMethodModel {
            return .issuerList(method)
        } else {
            return GenericPaymentMethodDecoder().anyPaymentMethod(from: paymentMethod)
        }
    }
}

private struct PayByBankUSPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayByBankUS(.init(from: decoder))
        } else {
            return try .payByBankUS(.init(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        if let method = paymentMethod as? StoredPayByBankUSPaymentMethodModel {
            return .storedPayByBankUS(method)
        }
        if let method = paymentMethod as? PayByBankUSPaymentMethodModel {
            return .payByBankUS(method)
        }
        return nil
    }
}

private struct DokuPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .doku(DokuPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? DokuPaymentMethodModel).map { .doku($0) }
    }
}

private struct GiftCardPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .giftcard(GiftCardPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? GiftCardPaymentMethodModel).map { .giftcard($0) }
    }
}

private struct MealVoucherPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .mealVoucher(MealVoucherPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? MealVoucherPaymentMethodModel).map { .mealVoucher($0) }
    }
}

private struct SevenElevenPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .sevenEleven(SevenElevenPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? SevenElevenPaymentMethodModel).map { .sevenEleven($0) }
    }
}

private struct EContextStoresPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextStores(EContextPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethodModel).map { .econtextStores($0) }
    }
}

private struct EContextATMPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextATM(EContextPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethodModel).map { .econtextATM($0) }
    }
}

private struct EContextOnlinePaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .econtextOnline(EContextPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? EContextPaymentMethodModel).map { .econtextOnline($0) }
    }
}

private struct BoletoPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .boletoBancarioSantander(BoletoPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? BoletoPaymentMethodModel).map { .boletoBancarioSantander($0) }
    }
}

private struct AffirmPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .affirm(AffirmPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? AffirmPaymentMethodModel).map { .affirm($0) }
    }
}

private struct AtomePaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .atome(AtomePaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? AtomePaymentMethodModel).map { .atome($0) }
    }
}

private struct OnlineBankingPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .onlineBanking(OnlineBankingPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? OnlineBankingPaymentMethodModel).map { .onlineBanking($0) }
    }
}

private struct UPIPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        try .upi(UPIPaymentMethodModel(from: decoder))
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        (paymentMethod as? UPIPaymentMethodModel).map { .upi($0) }
    }
}

private struct CashAppPayPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        #if canImport(PayKit)
            if isStored {
                return try .storedCashAppPay(StoredCashAppPayPaymentMethodModel(from: decoder))
            } else {
                return try .cashAppPay(CashAppPayPaymentMethodModel(from: decoder))
            }
        #else
            return .none
        #endif
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        #if canImport(PayKit)
            if let method = paymentMethod as? StoredCashAppPayPaymentMethodModel {
                return .storedCashAppPay(method)
            }
            if let method = paymentMethod as? CashAppPayPaymentMethodModel {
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
                return try .storedTwint(StoredTwintPaymentMethodModel(from: decoder))
            } else {
                return try .twint(TwintPaymentMethodModel(from: decoder))
            }
        #else
            return AnyPaymentMethod(GenericPaymentMethodModel(type: .twint, name: "Twint"))
        #endif
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        #if canImport(TwintSDK)
            if let method = paymentMethod as? TwintPaymentMethodModel {
                return .twint(method)
            }
            if let method = paymentMethod as? StoredTwintPaymentMethodModel {
                return .storedTwint(method)
            }
        #endif
            
        return nil
    }
}

private struct PayToPaymentMethodDecoder: PaymentMethodDecoder {
    func decode(from decoder: Decoder, isStored: Bool) throws -> AnyPaymentMethod {
        if isStored {
            return try .storedPayTo(StoredPayToPaymentMethodModel(from: decoder))
        } else {
            return try .payTo(PayToPaymentMethodModel(from: decoder))
        }
    }

    func anyPaymentMethod(from paymentMethod: any PaymentMethodModel) -> AnyPaymentMethod? {
        switch paymentMethod {
        case let regular as PayToPaymentMethodModel:
            return .payTo(regular)
        case let stored as StoredPayToPaymentMethodModel:
            return .storedPayTo(stored)
        default:
            return nil
        }
    }
}

// swiftlint:enable file_length
