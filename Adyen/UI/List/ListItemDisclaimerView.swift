//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import UIKit

/// Displays the disclaimer of a list item, including its optional link.
internal final class ListItemDisclaimerView: UIView {

    private enum Constants {
        static let topMargin: CGFloat = 2
        static let linkTouchOutset: CGFloat = 6
        static let dynamicTypeStyles: Set<UIFont.TextStyle> = [
            .largeTitle, .title1, .title2, .title3, .headline, .subheadline,
            .body, .callout, .footnote, .caption1, .caption2
        ]
    }

    /// The handler to invoke when the link of the disclaimer is selected.
    internal var linkHandler: ((URL) -> Void)?

    internal private(set) var disclaimer: PaymentMethodDisclaimer?

    internal init() {
        super.init(frame: .zero)

        addSubview(textView)
        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: topAnchor, constant: Constants.topMargin),
            textView.leadingAnchor.constraint(equalTo: leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openLink)))
    }

    @available(*, unavailable)
    internal required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Updates the displayed disclaimer.
    ///
    /// - Parameters:
    ///   - disclaimer: The disclaimer to display.
    ///   - style: The style of the text.
    ///   - linkColor: The color of the link text.
    internal func update(disclaimer: PaymentMethodDisclaimer?, style: TextStyle, linkColor: UIColor) {
        self.disclaimer = disclaimer
        self.style = style
        self.linkColor = linkColor
        render()
    }

    private var style: TextStyle?
    private var linkColor: UIColor?

    private func render() {
        guard let disclaimer, let style, let linkColor else {
            textView.attributedText = nil
            return
        }

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = style.textAlignment

        let attributedText = NSMutableAttributedString(
            string: disclaimer.displayText,
            attributes: [
                .font: font(for: style.font),
                .foregroundColor: style.color,
                .paragraphStyle: paragraphStyle
            ]
        )

        if let linkRange = disclaimer.displayLink?.range {
            attributedText.addAttributes(
                [
                    .foregroundColor: linkColor,
                    .underlineStyle: NSUnderlineStyle.single.rawValue
                ],
                range: linkRange
            )
        }

        textView.attributedText = attributedText
        textView.backgroundColor = style.backgroundColor
    }

    /// Resolves a Dynamic Type font for the current content size category, like a label that adjusts its font does.
    /// Other fonts are returned unchanged.
    ///
    /// `adjustsFontForContentSizeCategory` doesn't rescale fonts set through attributed text, so the text is rendered again on changes.
    private func font(for font: UIFont) -> UIFont {
        // System fonts also carry a text style attribute (such as `CTFontRegularUsage`), which isn't a Dynamic Type style.
        guard let textStyle = font.fontDescriptor.object(forKey: .textStyle) as? UIFont.TextStyle,
              Constants.dynamicTypeStyles.contains(textStyle) else { return font }
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: textStyle, compatibleWith: traitCollection)
        let styledDescriptor = descriptor.withSymbolicTraits(font.fontDescriptor.symbolicTraits) ?? descriptor
        return UIFont(descriptor: styledDescriptor, size: 0)
    }

    override internal func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory else { return }
        render()
    }

    /// The actions that make the link reachable for assistive technologies when the disclaimer is not an accessibility element itself.
    internal var linkAccessibilityActions: [UIAccessibilityCustomAction]? {
        guard let disclaimer, let link = disclaimer.displayLink else { return nil }

        let linkText = (disclaimer.displayText as NSString).substring(with: link.range)
        return [UIAccessibilityCustomAction(name: linkText, target: self, selector: #selector(openLink))]
    }

    // MARK: - Touch handling

    /// Only the link text responds to taps. Taps on the rest of the text are passed on to the views behind.
    override internal func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard super.point(inside: point, with: event), disclaimer?.displayLink != nil else { return false }

        return linkRects.contains {
            $0.insetBy(dx: -Constants.linkTouchOutset, dy: -Constants.linkTouchOutset).contains(point)
        }
    }

    /// The rects covered by the link text, one for each line the link spans.
    internal var linkRects: [CGRect] {
        guard let linkRange = disclaimer?.displayLink?.range,
              let start = textView.position(from: textView.beginningOfDocument, offset: linkRange.location),
              let end = textView.position(from: start, offset: linkRange.length),
              let textRange = textView.textRange(from: start, to: end) else { return [] }

        return textView.selectionRects(for: textRange)
            .map { convert($0.rect, from: textView) }
            .filter { !$0.isEmpty }
    }

    @objc
    @discardableResult
    private func openLink() -> Bool {
        guard let url = disclaimer?.displayLink?.url, let linkHandler else { return false }
        linkHandler(url)
        return true
    }

    // MARK: - Text View

    private lazy var textView: UITextView = {
        let textView = UITextView()
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.isScrollEnabled = false
        textView.isEditable = false
        // Taps are handled by this view, so that the tap area does not depend on the text view's own link handling.
        textView.isUserInteractionEnabled = false
        textView.isAccessibilityElement = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        return textView
    }()
}
