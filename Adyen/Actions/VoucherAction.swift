//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Describes any Voucher action.
package enum VoucherAction: Decodable {

    /// Indicates Doku Indomaret Voucher type.
    case dokuIndomaret(DokuVoucherAction)

    /// Indicates Doku Alfamart Voucher type.
    case dokuAlfamart(DokuVoucherAction)

    /// Indicates an EContext Stores Voucher type.
    case econtextStores(EContextStoresVoucherAction)

    /// Indicates an EContext ATM Voucher type.
    case econtextATM(EContextATMVoucherAction)
    
    /// Indicates a Boleto Bancario Santander Voucher type.
    case boletoBancarioSantander(BoletoVoucherAction)

    /// Indicates a Boleto Bancario Voucher type.
    case boletoBancario(BoletoVoucherAction)

    /// Indicates a Boleto Bancario Itau Voucher type.
    case boletoBancarioItau(BoletoVoucherAction)

    /// Indicates a Primeiro Pay Boleto Voucher type.
    case primeiroPayBoleto(BoletoVoucherAction)

    /// Indicates an OXXO voucher type
    case oxxo(OXXOVoucherAction)
    
    /// Indicates an Multibanco voucher type
    case multibanco(MultibancoVoucherAction)

    // swiftlint:disable:next cyclomatic_complexity
    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(PaymentMethodType.self, forKey: .paymentMethodType)

        switch type {
        case .dokuIndomaret:
            self = try .dokuIndomaret(DokuVoucherAction(from: decoder))
        case .dokuAlfamart:
            self = try .dokuAlfamart(DokuVoucherAction(from: decoder))
        case .econtextStores:
            self = try .econtextStores(EContextStoresVoucherAction(from: decoder))
        case .econtextATM:
            self = try .econtextATM(EContextATMVoucherAction(from: decoder))
        case .boletoBancarioSantander:
            self = try .boletoBancarioSantander(BoletoVoucherAction(from: decoder))
        case .boletoBancario:
            self = try .boletoBancario(BoletoVoucherAction(from: decoder))
        case .boletoBancarioItau:
            self = try .boletoBancarioItau(BoletoVoucherAction(from: decoder))
        case .primeiroPayBoleto:
            self = try .primeiroPayBoleto(BoletoVoucherAction(from: decoder))
        case .oxxo:
            self = try .oxxo(OXXOVoucherAction(from: decoder))
        case .multibanco:
            self = try .multibanco(MultibancoVoucherAction(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .paymentMethodType,
                in: container,
                debugDescription: "Unknown voucher payment method type \(type.rawValue)."
            )
        }
    }

    private enum CodingKeys: String, CodingKey {
        case paymentMethodType
    }

    package var anyAction: AnyVoucherAction {
        switch self {
        case let .boletoBancarioSantander(action):
            return action
        case let .boletoBancario(action):
            return action
        case let .boletoBancarioItau(action):
            return action
        case let .primeiroPayBoleto(action):
            return action
        case let .dokuAlfamart(action):
            return action
        case let .dokuIndomaret(action):
            return action
        case let .econtextATM(action):
            return action
        case let .econtextStores(action):
            return action
        case let .oxxo(action):
            return action
        case let .multibanco(action):
            return action
        }
    }
}

/// Describes a voucher that has an instructions url.
package protocol InstructionAwareVoucherAction {
    
    /// The instruction url.
    var instructionsURL: URL { get }
}

/// Describes an action in which a voucher is presented to the shopper.
package struct GenericVoucherAction: Decodable, AnyVoucherAction {

    /// The `paymentMethodType` for which the voucher is presented.
    package let paymentMethodType: PaymentMethodType

    /// The initial  amount.
    package let initialAmount: Amount

    /// The totalAmount  amount.
    package let totalAmount: Amount

    /// The payment reference.
    package let reference: String

    /// Expiry Date.
    package let expiresAt: Date

    /// Merchant Name.
    package let merchantName: String

    package let passCreationToken: String?

    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        paymentMethodType = try container.decode(PaymentMethodType.self, forKey: .paymentMethodType)
        initialAmount = try container.decode(Amount.self, forKey: .initialAmount)
        totalAmount = try container.decode(Amount.self, forKey: .totalAmount)
        reference = try container.decode(String.self, forKey: .reference)
        merchantName = try container.decode(String.self, forKey: .merchantName)
        passCreationToken = try container.decodeIfPresent(String.self, forKey: .passCreationToken)

        let expiresAtString = try container.decode(String.self, forKey: .expiresAt)
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [
            .withYear,
            .withMonth,
            .withDay,
            .withTime,
            .withDashSeparatorInDate,
            .withColonSeparatorInTime
        ]

        if let date = dateFormatter.date(from: expiresAtString) {
            expiresAt = date
        } else {
            let codingPath = [CodingKeys.expiresAt]
            let context = DecodingError.Context(codingPath: codingPath, debugDescription: "expiresAt is in the wrong format")
            throw DecodingError.dataCorrupted(context)
        }
    }

    internal init(
        paymentMethodType: PaymentMethodType,
        initialAmount: Amount,
        totalAmount: Amount,
        reference: String,
        expiresAt: Date,
        merchantName: String,
        passCreationToken: String? = nil
    ) {
        self.paymentMethodType = paymentMethodType
        self.initialAmount = initialAmount
        self.totalAmount = totalAmount
        self.reference = reference
        self.expiresAt = expiresAt
        self.merchantName = merchantName
        self.passCreationToken = passCreationToken
    }

    private enum CodingKeys: String, CodingKey {
        case paymentMethodType,
             initialAmount,
             totalAmount,
             reference,
             shopperEmail,
             merchantName,
             shopperName,
             instructionsUrl,
             expiresAt,
             passCreationToken

    }
}

/// A voucher action that stores its shared voucher fields in a composed ``GenericVoucherAction``.
package protocol GenericVoucherActionComposing: AnyVoucherAction, Decodable {

    /// The shared voucher fields.
    var base: GenericVoucherAction { get }
}

package extension GenericVoucherActionComposing {

    var paymentMethodType: PaymentMethodType {
        base.paymentMethodType
    }

    var initialAmount: Amount {
        base.initialAmount
    }

    var totalAmount: Amount {
        base.totalAmount
    }

    var reference: String {
        base.reference
    }

    var expiresAt: Date {
        base.expiresAt
    }

    var merchantName: String {
        base.merchantName
    }

    var passCreationToken: String? {
        base.passCreationToken
    }
}
