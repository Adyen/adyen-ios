//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// A disclaimer returned by the backend in the `configuration` of a payment method.
///
/// Show it together with the payment method, with the wording as returned.
/// Drop-in shows it automatically. When showing it yourself:
/// - Replace the `%{linkText}` placeholder in `message`, if any, with `linkText`.
/// - Make `linkText` open `link` when `link` is an `http` or `https` URL. Otherwise, show the message as plain text.
public struct PaymentMethodDisclaimer: Equatable {

    /// The message of the disclaimer, as returned in `disclaimerMessage`.
    /// It can contain a single `%{linkText}` placeholder.
    public let message: String

    /// The text that replaces the `%{linkText}` placeholder in the message, as returned in `disclaimerLinkText`.
    public let linkText: String?

    /// The URL the link text points to, as returned in `disclaimerLink`.
    public let link: URL?

    /// Initializes a disclaimer from the values returned by the backend.
    ///
    /// - Returns: `nil` if there is no text to display.
    internal init?(message: String?, linkText: String?, link: String?) {
        guard let message else { return nil }

        self.message = message
        self.linkText = linkText
        self.link = link.flatMap(URL.init(string:))

        guard !displayText.isBlank else { return nil }

        if message.contains(Constants.linkPlaceholder), displayLinkText != nil, displayLink == nil {
            let reason = link.map { "\"\($0)\" is not an http or https URL with a host" } ?? "is missing"
            adyenPrint("The payment method disclaimer link \(reason). Showing the disclaimer as plain text.")
        }
    }

    private enum Constants {
        static let linkPlaceholder = "%{linkText}"
        static let supportedLinkSchemes: Set<String> = ["http", "https"]
    }
}

// MARK: - Display

extension PaymentMethodDisclaimer {

    /// A link that can be displayed within ``displayText``.
    internal struct DisplayLink: Equatable {

        /// The URL to open when the link is selected.
        internal let url: URL

        /// The range of the link within ``PaymentMethodDisclaimer/displayText``, in UTF-16 offsets.
        internal let range: NSRange
    }

    /// The text to display, with the link placeholder replaced by the link text.
    internal var displayText: String {
        guard let placeholderRange = message.range(of: Constants.linkPlaceholder) else { return message }
        return message.replacingCharacters(in: placeholderRange, with: displayLinkText ?? "")
    }

    /// The link to display within ``displayText``.
    ///
    /// Only web links are displayed, as they are opened in an in-app browser that does not support other schemes.
    internal var displayLink: DisplayLink? {
        guard let placeholderRange = message.range(of: Constants.linkPlaceholder),
              let linkText = displayLinkText,
              let link,
              let scheme = link.scheme?.lowercased(),
              Constants.supportedLinkSchemes.contains(scheme),
              link.host?.isEmpty == false else { return nil }

        let location = message[..<placeholderRange.lowerBound].utf16.count
        return DisplayLink(url: link, range: NSRange(location: location, length: linkText.utf16.count))
    }

    private var displayLinkText: String? {
        linkText.flatMap { $0.isBlank ? nil : $0 }
    }
}

private extension String {
    var isBlank: Bool {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Coding

extension PaymentMethodDisclaimer {

    /// Reads the disclaimer from the `configuration` of a payment method.
    ///
    /// - Parameter configuration: The `configuration` of the payment method.
    /// - Returns: `nil` if the payment method has no disclaimer.
    internal init?(from configuration: KeyedDecodingContainer<PaymentMethodConfiguration.Keys>) {
        self.init(
            message: try? configuration.decodeIfPresent(String.self, forKey: .disclaimerMessage),
            linkText: try? configuration.decodeIfPresent(String.self, forKey: .disclaimerLinkText),
            link: try? configuration.decodeIfPresent(String.self, forKey: .disclaimerLink)
        )
    }

    /// Writes the disclaimer to the `configuration` of a payment method.
    ///
    /// - Parameter configuration: The `configuration` of the payment method.
    internal func encode(to configuration: inout KeyedEncodingContainer<PaymentMethodConfiguration.Keys>) throws {
        try configuration.encode(message, forKey: .disclaimerMessage)
        try configuration.encodeIfPresent(linkText, forKey: .disclaimerLinkText)
        try configuration.encodeIfPresent(link?.absoluteString, forKey: .disclaimerLink)
    }
}
