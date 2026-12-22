//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) import Adyen
import AdyenUI
import Foundation
import UIKit

internal struct PaymentMethodItem: Identifiable {

    private enum Constants {
        static let maxLogosCount = 4
        static let additionalLogosText = "+"
    }

    // MARK: - Properties

    internal let id = UUID()
    internal let title: String
    internal let subtitle: String?
    internal let subtitleStatus: DisplayInformation.SubtitleStatus
    internal let iconURL: URL?
    private let trailingInfo: DisplayInformation.TrailingInfoType?
    private let logoURLProvider: LogoURLProvider
    internal let accessibilityLabel: String?
    internal let theme: CheckoutTheme
    internal let selectionHandler: (() -> Void)?

    // MARK: - Initializers

    internal init(
        title: String,
        subtitle: String? = nil,
        subtitleStatus: DisplayInformation.SubtitleStatus = .normal,
        iconURL: URL? = nil,
        trailingInfo: DisplayInformation.TrailingInfoType? = nil,
        logoURLProvider: LogoURLProvider,
        accessibilityLabel: String? = nil,
        theme: CheckoutTheme,
        selectionHandler: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.subtitleStatus = subtitleStatus
        self.iconURL = iconURL
        self.trailingInfo = trailingInfo
        self.logoURLProvider = logoURLProvider
        self.accessibilityLabel = accessibilityLabel ?? [
            title,
            subtitle
        ].compactMap { $0 }.joined(separator: ", ")
        self.theme = theme
        self.selectionHandler = selectionHandler
    }

    // MARK: - Internal

    internal var trailingInfoData: TrailingInfoData? {
        guard case let .logos(names) = trailingInfo, !names.isEmpty else {
            return nil
        }

        let logoUrls = names.map { logoURLProvider.logoURL(withName: $0) }
        let logoCount = logoUrls.count
        guard logoCount > Constants.maxLogosCount else {
            return TrailingInfoData(logoUrls: logoUrls, text: nil)
        }

        let visibleCount = Constants.maxLogosCount - 1
        return TrailingInfoData(
            logoUrls: Array(logoUrls.prefix(visibleCount)),
            text: "\(Constants.additionalLogosText)\(logoCount - visibleCount)"
        )
    }

    internal var subtitleColor: UIColor {
        subtitleStatus == .warning ? theme.colors.destructive : theme.colors.textSecondary
    }
}
