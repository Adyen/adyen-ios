//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Builds a certain `PaymentComponent` based on the concrete `PaymentMethodModel`.
package protocol PaymentComponentBuilder: AdyenContextAware {
    
    /// Builds a certain `PaymentComponent` based on a `StoredCardPaymentMethodModel`.
    func build(paymentMethod: StoredCardPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `StoredPaymentMethodModel`.
    func build(paymentMethod: StoredPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `StoredBCMCPaymentMethodModel`.
    func build(paymentMethod: StoredBCMCPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `StoredACHDirectDebitPaymentMethodModel`.
    func build(paymentMethod: StoredACHDirectDebitPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `CardPaymentMethodModel`.
    func build(paymentMethod: CardPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `BCMCPaymentMethodModel`.
    func build(paymentMethod: BCMCPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `IssuerListPaymentMethodModel`.
    func build(paymentMethod: IssuerListPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `SEPADirectDebitPaymentMethodModel`.
    func build(paymentMethod: SEPADirectDebitPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `BACSDirectDebitPaymentMethodModel`.
    func build(paymentMethod: BACSDirectDebitPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `ACHDirectDebitPaymentMethodModel`.
    func build(paymentMethod: ACHDirectDebitPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `ApplePayPaymentMethodModel`.
    func build(paymentMethod: ApplePayPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `WeChatPayPaymentMethodModel`.
    func build(paymentMethod: WeChatPayPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `QiwiWalletPaymentMethodModel`.
    func build(paymentMethod: QiwiWalletPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `MBWayPaymentMethodModel`.
    func build(paymentMethod: MBWayPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `BLIKPaymentMethodModel`.
    func build(paymentMethod: BLIKPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `DokuPaymentMethodModel`.
    func build(paymentMethod: DokuPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `EContextPaymentMethodModel`.
    func build(paymentMethod: EContextPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `GiftCardPaymentMethodModel`.
    func build(paymentMethod: GiftCardPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `MealVoucherPaymentMethodModel`.
    func build(paymentMethod: MealVoucherPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `BoletoPaymentMethodModel`.
    func build(paymentMethod: BoletoPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `AffirmPaymentMethodModel`.
    func build(paymentMethod: AffirmPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `AtomePaymentMethodModel`.
    func build(paymentMethod: AtomePaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on  `OnlineBankingPaymentMethodModel`
    func build(paymentMethod: OnlineBankingPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `UPIPaymentMethodModel`.
    func build(paymentMethod: UPIPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `PayToPaymentMethodModel`.
    func build(paymentMethod: PayToPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `StoredPayToPaymentMethodModel`.
    func build(paymentMethod: StoredPayToPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `CashAppPayPaymentMethodModel`.
    func build(paymentMethod: CashAppPayPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `StoredCashAppPayPaymentMethodModel`.
    func build(paymentMethod: StoredCashAppPayPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `TwintPaymentMethodModel`.
    func build(paymentMethod: TwintPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on a `StoredTwintPaymentMethodModel`.
    func build(paymentMethod: StoredTwintPaymentMethodModel) -> PaymentComponent?
    
    /// Builds a certain `PaymentComponent` based on a `PayByBankUSPaymentMethodModel`.
    func build(paymentMethod: PayByBankUSPaymentMethodModel) -> PaymentComponent?

    /// Builds a certain `PaymentComponent` based on any `PaymentMethodModel`, as a default case.
    func build(paymentMethod: PaymentMethodModel) -> PaymentComponent?
    
}
