//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

internal enum AnyPaymentMethod: Codable {
    case storedGeneric(StoredGenericPaymentMethodModel)
    case storedCard(StoredCardPaymentMethodModel)
    case storedPayPal(StoredPayPalPaymentMethodModel)
    case storedBCMC(StoredBCMCPaymentMethodModel)
    case storedBlik(StoredBLIKPaymentMethodModel)
    case storedPayByBankUS(StoredPayByBankUSPaymentMethodModel)
    case storedAchDirectDebit(StoredACHDirectDebitPaymentMethodModel)
    case storedCashAppPay(StoredCashAppPayPaymentMethodModel)
    case storedTwint(StoredTwintPaymentMethodModel)
    case storedPayTo(StoredPayToPaymentMethodModel)

    case generic(PaymentMethodModel)
    case card(AnyCardPaymentMethodModel)
    case issuerList(IssuerListPaymentMethodModel)
    case sepaDirectDebit(SEPADirectDebitPaymentMethodModel)
    case bacsDirectDebit(BACSDirectDebitPaymentMethodModel)
    case achDirectDebit(ACHDirectDebitPaymentMethodModel)
    case applePay(ApplePayPaymentMethodModel)
    case qiwiWallet(QiwiWalletPaymentMethodModel)
    case weChatPay(WeChatPayPaymentMethodModel)
    case mbWay(MBWayPaymentMethodModel)
    case blik(BLIKPaymentMethodModel)
    case giftcard(GiftCardPaymentMethodModel)
    case mealVoucher(MealVoucherPaymentMethodModel)
    case doku(DokuPaymentMethodModel)
    case sevenEleven(SevenElevenPaymentMethodModel)
    case econtextStores(EContextPaymentMethodModel)
    case econtextATM(EContextPaymentMethodModel)
    case econtextOnline(EContextPaymentMethodModel)
    case boletoBancario(BoletoPaymentMethodModel)
    case boletoBancarioSantander(BoletoPaymentMethodModel)
    case boletoBancarioItau(BoletoPaymentMethodModel)
    case primeiroPayBoleto(BoletoPaymentMethodModel)
    case affirm(AffirmPaymentMethodModel)
    case atome(AtomePaymentMethodModel)
    case onlineBanking(OnlineBankingPaymentMethodModel)
    case upi(UPIPaymentMethodModel)
    case cashAppPay(CashAppPayPaymentMethodModel)
    case twint(TwintPaymentMethodModel)
    case payByBankUS(PayByBankUSPaymentMethodModel)
    case payTo(PayToPaymentMethodModel)

    case none
    
    internal var value: PaymentMethodModel? {
        switch self {
        case let .storedCard(paymentMethod): return paymentMethod
        case let .storedPayPal(paymentMethod): return paymentMethod
        case let .storedBCMC(paymentMethod): return paymentMethod
        case let .generic(paymentMethod): return paymentMethod
        case let .storedGeneric(paymentMethod): return paymentMethod
        case let .storedAchDirectDebit(paymentMethod): return paymentMethod
        case let .storedCashAppPay(paymentMethod): return paymentMethod
        case let .storedTwint(paymentMethod): return paymentMethod
        case let .card(paymentMethod): return paymentMethod
        case let .issuerList(paymentMethod): return paymentMethod
        case let .sepaDirectDebit(paymentMethod): return paymentMethod
        case let .bacsDirectDebit(paymentMethod): return paymentMethod
        case let .achDirectDebit(paymentMethod): return paymentMethod
        case let .applePay(paymentMethod): return paymentMethod
        case let .qiwiWallet(paymentMethod): return paymentMethod
        case let .weChatPay(paymentMethod): return paymentMethod
        case let .mbWay(paymentMethod): return paymentMethod
        case let .blik(paymentMethod): return paymentMethod
        case let .storedBlik(paymentMethod): return paymentMethod
        case let .doku(paymentMethod): return paymentMethod
        case let .giftcard(paymentMethod): return paymentMethod
        case let .mealVoucher(paymentMethod): return paymentMethod
        case let .sevenEleven(paymentMethod): return paymentMethod
        case let .econtextStores(paymentMethod): return paymentMethod
        case let .econtextATM(paymentMethod): return paymentMethod
        case let .econtextOnline(paymentMethod): return paymentMethod
        case let .boletoBancario(paymentMethod): return paymentMethod
        case let .boletoBancarioSantander(paymentMethod): return paymentMethod
        case let .boletoBancarioItau(paymentMethod): return paymentMethod
        case let .primeiroPayBoleto(paymentMethod): return paymentMethod
        case let .affirm(paymentMethod): return paymentMethod
        case let .atome(paymentMethod): return paymentMethod
        case let .onlineBanking(paymentMethod): return paymentMethod
        case let .upi(paymentMethod): return paymentMethod
        case let .cashAppPay(paymentMethod): return paymentMethod
        case let .twint(paymentMethod): return paymentMethod
        case let .storedPayByBankUS(paymentMethod): return paymentMethod
        case let .payByBankUS(paymentMethod): return paymentMethod
        case let .payTo(paymentMethod): return paymentMethod
        case let .storedPayTo(paymentMethod): return paymentMethod
        case .none: return nil
        }
    }

    // MARK: - Decoding
    
    internal init(from decoder: Decoder) throws {
        self = AnyPaymentMethodDecoder.decode(from: decoder)
    }

    internal func encode(to encoder: Encoder) throws {
        try value?.encode(to: encoder)
    }

    internal enum CodingKeys: String, CodingKey {
        case type
        case details
        case brand
        case issuers
    }
}

extension AnyPaymentMethod {
    
    internal init(_ paymentMethod: PaymentMethodModel) {
        self = AnyPaymentMethodDecoder.anyPaymentMethod(from: paymentMethod)
    }
}

extension PaymentMethodModel {
    
    internal var toAnyPaymentMethod: AnyPaymentMethod {
        .init(self)
    }
}
