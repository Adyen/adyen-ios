//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import XCTest

final class ListItemDisclaimerViewTests: XCTestCase {

    private let linkURL = URL(string: "https://www.adyen.com/terms")!

    private var disclaimerWithLink: PaymentMethodDisclaimer {
        PaymentMethodDisclaimer(
            message: "Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die %{linkText}.",
            linkText: "AGB",
            link: linkURL.absoluteString
        )!
    }

    private var disclaimerWithoutLink: PaymentMethodDisclaimer {
        PaymentMethodDisclaimer(message: "Achtung! Kreditaufnahme kostet Geld.", linkText: nil, link: nil)!
    }

    // MARK: - Content

    func testItemWithoutDisclaimerIsUnchanged() {
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        let sut = makeItemView(for: item)

        XCTAssertTrue(sut.disclaimerView.isHidden)
        XCTAssertEqual(sut.accessibilityLabel, "Title, Subtitle")
        XCTAssertNil(sut.accessibilityCustomActions)
        XCTAssertEqual(sut.bounds.height, 48, accuracy: 0.5)
    }

    func testDisclaimerIsShownBelowTitleAndSubtitle() throws {
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item)

        let disclaimerView = sut.disclaimerView
        XCTAssertFalse(disclaimerView.isHidden)

        let textView = try XCTUnwrap(disclaimerView.subviews.first as? UITextView)
        XCTAssertEqual(
            textView.text,
            "Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die AGB."
        )

        let stackView = try XCTUnwrap(disclaimerView.superview as? UIStackView)
        XCTAssertTrue(stackView.arrangedSubviews.last === disclaimerView)
        let subtitleLabel = try XCTUnwrap(stackView.arrangedSubviews[1] as? UILabel)
        XCTAssertEqual(subtitleLabel.text, "Subtitle")
        XCTAssertGreaterThanOrEqual(disclaimerView.frame.minY, subtitleLabel.frame.maxY - 0.5)
    }

    func testDisclaimerUsesSubtitleStyleAndUnderlinesLink() throws {
        var style = ListItemStyle()
        style.subtitle.color = .red
        style.title.color = .blue
        let item = ListItem(title: "Title", style: style)
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item)

        let textView = try XCTUnwrap(sut.disclaimerView.subviews.first as? UITextView)
        let attributedText = try XCTUnwrap(textView.attributedText)
        let linkRange = try XCTUnwrap(disclaimerWithLink.displayLink?.range)

        let textAttributes = attributedText.attributes(at: 0, effectiveRange: nil)
        XCTAssertEqual(textAttributes[.foregroundColor] as? UIColor, .red)
        XCTAssertEqual(textAttributes[.font] as? UIFont, style.subtitle.font)
        XCTAssertNil(textAttributes[.underlineStyle])

        var effectiveRange = NSRange()
        let linkAttributes = attributedText.attributes(at: linkRange.location, effectiveRange: &effectiveRange)
        XCTAssertEqual(effectiveRange, linkRange)
        XCTAssertEqual(linkAttributes[.foregroundColor] as? UIColor, .blue)
        XCTAssertEqual(linkAttributes[.underlineStyle] as? Int, NSUnderlineStyle.single.rawValue)
    }

    func testItemGrowsToFitDisclaimer() {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, width: 200)

        XCTAssertGreaterThan(sut.bounds.height, 48)
        XCTAssertLessThanOrEqual(sut.disclaimerView.convert(sut.disclaimerView.bounds, to: sut).maxY, sut.bounds.maxY)
    }

    func testDisclaimerIsRemovedWhenItemChanges() {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item)

        sut.item = ListItem(title: "Other")
        sut.superview?.layoutIfNeeded()

        XCTAssertTrue(sut.disclaimerView.isHidden)
        XCTAssertNil(sut.disclaimerView.disclaimer)
        XCTAssertNil(sut.accessibilityCustomActions)
        XCTAssertEqual(sut.accessibilityLabel, "Other")
        XCTAssertEqual(sut.bounds.height, 48, accuracy: 0.5)
    }

    // MARK: - Taps

    func testOnlyLinkRespondsToTapsByDefault() throws {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, width: 200)
        let disclaimerView = sut.disclaimerView

        XCTAssertEqual(disclaimerView.tapArea, .link)

        let linkRect = try XCTUnwrap(disclaimerView.linkRects.first)
        let linkPoint = CGPoint(x: linkRect.midX, y: linkRect.midY)
        let textPoint = CGPoint(x: disclaimerView.bounds.minX + 1, y: disclaimerView.bounds.minY + 4)
        XCTAssertGreaterThan(linkRect.minY - textPoint.y, 10, "The link is expected to be on a later line than the first one")

        XCTAssertTrue(disclaimerView.point(inside: linkPoint, with: nil))
        XCTAssertFalse(disclaimerView.point(inside: textPoint, with: nil))

        XCTAssertTrue(sut.hitTest(disclaimerView.convert(linkPoint, to: sut), with: nil) === disclaimerView)
        XCTAssertFalse(sut.hitTest(disclaimerView.convert(textPoint, to: sut), with: nil) === disclaimerView)
    }

    func testWholeDisclaimerRespondsToTapsWithFullTapArea() {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, width: 200)
        let disclaimerView = sut.disclaimerView
        disclaimerView.tapArea = .fullArea

        let textPoint = CGPoint(x: disclaimerView.bounds.minX + 1, y: disclaimerView.bounds.minY + 4)

        XCTAssertTrue(disclaimerView.point(inside: textPoint, with: nil))
        XCTAssertTrue(sut.hitTest(disclaimerView.convert(textPoint, to: sut), with: nil) === disclaimerView)
        XCTAssertFalse(disclaimerView.point(inside: CGPoint(x: -5, y: -5), with: nil))
    }

    func testDisclaimerWithoutLinkNeverRespondsToTaps() {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithoutLink
        let sut = makeItemView(for: item)
        let disclaimerView = sut.disclaimerView
        let center = CGPoint(x: disclaimerView.bounds.midX, y: disclaimerView.bounds.midY)

        XCTAssertFalse(disclaimerView.isHidden)
        XCTAssertTrue(disclaimerView.linkRects.isEmpty)
        XCTAssertFalse(disclaimerView.point(inside: center, with: nil))

        disclaimerView.tapArea = .fullArea
        XCTAssertFalse(disclaimerView.point(inside: center, with: nil))
        XCTAssertNil(sut.accessibilityCustomActions)
    }

    // MARK: - Accessibility

    func testAccessibilityIncludesDisclaimerAndLinkAction() throws {
        var openedURLs: [URL] = []
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        item.disclaimer = disclaimerWithLink
        item.disclaimerLinkHandler = { openedURLs.append($0) }
        let sut = makeItemView(for: item)

        XCTAssertEqual(
            sut.accessibilityLabel,
            "Title, Subtitle, Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die AGB."
        )

        let action = try XCTUnwrap(sut.accessibilityCustomActions?.first)
        XCTAssertEqual(sut.accessibilityCustomActions?.count, 1)
        XCTAssertEqual(action.name, "AGB")

        let target = try XCTUnwrap(action.target as? NSObject)
        _ = target.perform(action.selector)

        XCTAssertEqual(openedURLs, [linkURL])
    }

    func testCellExposesDisclaimerAccessibility() {
        let item = ListItem(title: "Title")
        item.disclaimer = disclaimerWithLink
        let cell = ListCell(style: .default, reuseIdentifier: nil)
        cell.item = item

        XCTAssertEqual(
            cell.accessibilityLabel,
            "Title, Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die AGB."
        )
        XCTAssertEqual(cell.accessibilityCustomActions?.map(\.name), ["AGB"])

        cell.item = ListItem(title: "Other")
        XCTAssertEqual(cell.accessibilityLabel, "Other")
        XCTAssertNil(cell.accessibilityCustomActions)
    }

    // MARK: - Helpers

    private func makeItemView(for item: ListItem, width: CGFloat = 320) -> ListItemView {
        let sut = ListItemView()
        sut.translatesAutoresizingMaskIntoConstraints = false
        sut.item = item

        let viewController = UIViewController()
        viewController.view.backgroundColor = .white
        viewController.view.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: viewController.view.topAnchor, constant: 100),
            sut.leadingAnchor.constraint(equalTo: viewController.view.leadingAnchor),
            sut.widthAnchor.constraint(equalToConstant: width)
        ])

        setupRootViewController(viewController)
        viewController.view.layoutIfNeeded()

        return sut
    }

    // MARK: - Text size

    func testDisclaimerFollowsTextSizeWhenShown() throws {
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, contentSizeCategory: .accessibilityExtraExtraExtraLarge)

        try assertDisclaimerMatchesSubtitleFont(in: sut)
        XCTAssertGreaterThan(try disclaimerFont(in: sut).pointSize, ListItemStyle().subtitle.font.pointSize)
    }

    func testDisclaimerFollowsTextSizeWhenItemIsUpdatedAfterTextSizeChange() throws {
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, contentSizeCategory: .large)
        let defaultSize = try disclaimerFont(in: sut).pointSize

        try setContentSizeCategory(.accessibilityExtraExtraExtraLarge, around: sut)
        sut.item = item
        sut.superview?.layoutIfNeeded()

        try assertDisclaimerMatchesSubtitleFont(in: sut)
        XCTAssertGreaterThan(try disclaimerFont(in: sut).pointSize, defaultSize)
    }

    func testDisclaimerFollowsTextSizeChangeWhileShown() throws {
        let item = ListItem(title: "Title", subtitle: "Subtitle")
        item.disclaimer = disclaimerWithLink
        let sut = makeItemView(for: item, contentSizeCategory: .large)
        let defaultSize = try disclaimerFont(in: sut).pointSize

        try setContentSizeCategory(.accessibilityExtraExtraExtraLarge, around: sut)
        sut.superview?.layoutIfNeeded()

        try assertDisclaimerMatchesSubtitleFont(in: sut)
        XCTAssertGreaterThan(try disclaimerFont(in: sut).pointSize, defaultSize)
    }

    private func disclaimerFont(in itemView: ListItemView) throws -> UIFont {
        let textView = try XCTUnwrap(itemView.disclaimerView.subviews.first as? UITextView)
        return try XCTUnwrap(textView.attributedText.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
    }

    private func assertDisclaimerMatchesSubtitleFont(in itemView: ListItemView, line: UInt = #line) throws {
        let stackView = try XCTUnwrap(itemView.disclaimerView.superview as? UIStackView)
        let subtitleLabel = try XCTUnwrap(stackView.arrangedSubviews[1] as? UILabel)
        XCTAssertEqual(try disclaimerFont(in: itemView).pointSize, subtitleLabel.font.pointSize, line: line)
    }

    private func makeItemView(for item: ListItem, contentSizeCategory: UIContentSizeCategory) -> ListItemView {
        let sut = ListItemView()
        sut.translatesAutoresizingMaskIntoConstraints = false

        let parent = UIViewController()
        let child = UIViewController()
        child.view.backgroundColor = .white
        parent.addChild(child)
        parent.view.addSubview(child.view)
        child.view.frame = parent.view.bounds
        child.didMove(toParent: parent)
        parent.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: contentSizeCategory), forChild: child)

        child.view.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: child.view.topAnchor, constant: 100),
            sut.leadingAnchor.constraint(equalTo: child.view.leadingAnchor),
            sut.widthAnchor.constraint(equalToConstant: 320)
        ])

        setupRootViewController(parent)
        sut.item = item
        child.view.layoutIfNeeded()
        return sut
    }

    private func setContentSizeCategory(_ category: UIContentSizeCategory, around itemView: ListItemView) throws {
        let parent = try XCTUnwrap(itemView.window?.rootViewController)
        let child = try XCTUnwrap(parent.children.first)
        parent.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: category), forChild: child)
        // Trait changes are delivered to the views during layout.
        parent.view.setNeedsLayout()
        parent.view.layoutIfNeeded()
    }
}
