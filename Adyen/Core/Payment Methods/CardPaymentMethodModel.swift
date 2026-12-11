//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A card payment method.
package struct CardPaymentMethodModel: AnyCardPaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package let type: PaymentMethodType
    
    package let name: String
    
    package let fundingSource: CardFundingSource?
    
    /// An array containing the supported brands, such as `"mc"`, `"visa"`, `"amex"`, `"bcmc"`.
    package let brands: [CardBrand]
    
    // MARK: - Decoding
    
    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.type = try container.decode(PaymentMethodType.self, forKey: .type)
        self.name = try container.decode(String.self, forKey: .name)
        self.brands = try container.decodeIfPresent([CardBrand].self, forKey: .brands) ?? []
        self.fundingSource = try container.decodeIfPresent(CardFundingSource.self, forKey: .fundingSource)
    }
    
    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        DisplayInformation(title: name, subtitle: nil, logoName: "card")
    }
    
    internal init(type: PaymentMethodType, name: String, fundingSource: CardFundingSource, brands: [CardBrand]) {
        self.type = type
        self.name = name
        self.brands = brands
        self.fundingSource = fundingSource
    }
    
    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case brands
        case fundingSource
    }
    
}

/// A stored card.
package struct StoredCardPaymentMethodModel: StoredPaymentMethodModel, AnyCardPaymentMethodModel, PaymentMethodDisplayOverridable {
    
    package let type: PaymentMethodType
    
    package let name: String
    
    package let identifier: String

    package var brands: [CardBrand] {
        [brand]
    }

    package var fundingSource: CardFundingSource?

    package var descriptionProvider = StoredCardDescriptionProvider()

    package func overriddenDisplayInformation(using parameters: LocalizationParameters?) -> DisplayInformation {
        let description = descriptionProvider.description(for: self, using: parameters)
        let lastFourSeparated = lastFour.map { String($0) }.joined(separator: ", ")
        let accessibilityLabel = [
            name,
            "\(localizedString(.accessibilityLastFourDigits, parameters)): \(lastFourSeparated)",
            description.subtitleStatus == .warning ? description.subtitle : nil
        ]
        .compactMap { $0 }
        .joined(separator: ", ")

        return DisplayInformation(
            title: String.Adyen.securedString + lastFour,
            subtitle: description.subtitle,
            subtitleStatus: description.subtitleStatus,
            logoName: brand.rawValue,
            accessibilityLabel: accessibilityLabel
        )
    }

    package let supportedShopperInteractions: [ShopperInteraction]
    
    /// The brand of the stored card, such as `"mc"` or `"visa"`.
    package let brand: CardBrand
    
    /// The last four digits of the card number.
    package let lastFour: String
    
    /// The month the card expires.
    package let expiryMonth: String
    
    /// The year the card expires.
    package let expiryYear: String
    
    /// The name of the cardholder.
    package let holderName: String?
    
    // MARK: - Decoding
    
    private enum CodingKeys: String, CodingKey {
        case type
        case identifier = "id"
        case name
        case brand
        case lastFour
        case expiryMonth
        case expiryYear
        case holderName
        case supportedShopperInteractions
        case fundingSource
    }
    
}

package struct StoredCardDescriptionProvider {

    package struct Description {
        package let subtitle: String
        package let subtitleStatus: DisplayInformation.SubtitleStatus
    }

    private let currentDate: Date
    private let calendar: Calendar

    package init(currentDate: Date = .now, calendar: Calendar = .current) {
        self.currentDate = currentDate
        self.calendar = calendar
    }

    package func description(
        for card: StoredCardPaymentMethodModel,
        using parameters: LocalizationParameters?
    ) -> Description {
        guard isExpired(card) else {
            return Description(subtitle: card.name, subtitleStatus: .normal)
        }

        return Description(
            subtitle: localizedString(.dropinStoredPaymentMethodStatusExpired, parameters),
            subtitleStatus: .warning
        )
    }

    private func isExpired(_ card: StoredCardPaymentMethodModel) -> Bool {
        guard
            let expiryDateComponents = expiryDateComponents(for: card),
            let expiryMonthStart = calendar.date(
                from: expiryDateComponents
            ),
            let expiryThreshold = calendar.date(byAdding: .month, value: 1, to: expiryMonthStart)
        else {
            return false
        }

        return currentDate >= expiryThreshold
    }

    private func expiryDateComponents(for card: StoredCardPaymentMethodModel) -> DateComponents? {
        guard
            card.expiryMonth.count == 2,
            let expiryMonth = Int(card.expiryMonth),
            (1...12).contains(expiryMonth),
            let expiryYear = normalizedExpiryYear(from: card.expiryYear)
        else {
            return nil
        }

        return DateComponents(year: expiryYear, month: expiryMonth)
    }

    private func normalizedExpiryYear(from expiryYear: String) -> Int? {
        guard let year = Int(expiryYear) else {
            return nil
        }

        switch expiryYear.count {
        case 2:
            return 2000 + year
        case 4:
            return year
        default:
            return nil
        }
    }
}

// MARK: - PaymentComponentBuildable

extension CardPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}

extension StoredCardPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
