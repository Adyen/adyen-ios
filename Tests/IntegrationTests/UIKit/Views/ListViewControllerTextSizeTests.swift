//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import XCTest

final class ListViewControllerTextSizeTests: XCTestCase {

    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }

    func testRowsAndHeadersKeepTheirHeightAtDefaultTextSize() throws {
        let tableView = try XCTUnwrap(try showList(contentSizeCategory: .large).tableView)

        XCTAssertEqual(tableView.rectForHeader(inSection: 0).height, ListHeaderView.minimumHeight)
        XCTAssertEqual(tableView.rectForHeader(inSection: 1).height, ListHeaderView.minimumHeight)
        // Item with a title and a subtitle
        XCTAssertEqual(tableView.rectForRow(at: IndexPath(row: 0, section: 0)).height, 48, accuracy: 0.5)
        // Item with trailing logos
        XCTAssertEqual(tableView.rectForRow(at: IndexPath(row: 1, section: 1)).height, 48, accuracy: 0.5)
        try assertAllTextFits(in: tableView)
    }

    func testLongTitleWrapsAtDefaultTextSize() throws {
        let tableView = try XCTUnwrap(try showList(contentSizeCategory: .large).tableView)
        let longTitleRow = IndexPath(row: 2, section: 1)

        let singleLineRow = IndexPath(row: 0, section: 1)
        XCTAssertGreaterThan(tableView.rectForRow(at: longTitleRow).height, tableView.rectForRow(at: singleLineRow).height + 5)
        try assertAllTextFits(in: tableView)
    }

    func testRowsAndHeadersGrowWithLargeTextSize() throws {
        let tableView = try XCTUnwrap(try showList(contentSizeCategory: .accessibilityExtraExtraExtraLarge).tableView)

        XCTAssertGreaterThan(tableView.rectForHeader(inSection: 0).height, ListHeaderView.minimumHeight)
        XCTAssertGreaterThan(tableView.rectForRow(at: IndexPath(row: 0, section: 0)).height, 100)
        try assertAllTextFits(in: tableView)
    }

    func testRowsAndHeadersGrowWhenTextSizeChangesWhileShown() throws {
        let list = try showList(contentSizeCategory: .large)
        let tableView = try XCTUnwrap(list.tableView)
        let headerHeight = tableView.rectForHeader(inSection: 0).height
        let rowHeight = tableView.rectForRow(at: IndexPath(row: 0, section: 0)).height

        try setContentSizeCategory(.accessibilityExtraExtraExtraLarge, for: list)

        XCTAssertGreaterThan(tableView.rectForHeader(inSection: 0).height, headerHeight)
        XCTAssertGreaterThan(tableView.rectForRow(at: IndexPath(row: 0, section: 0)).height, rowHeight)
        try assertAllTextFits(in: tableView)
    }

    func testRowsFitNewItemsAfterReloadAtLargeTextSize() throws {
        let list = try showList(contentSizeCategory: .accessibilityExtraExtraExtraLarge)
        list.reload(newSections: makeSections(showsTrailingLogos: false))
        list.view.layoutIfNeeded()

        let freshList = try showList(contentSizeCategory: .accessibilityExtraExtraExtraLarge, showsTrailingLogos: false)
        let row = IndexPath(row: 1, section: 1)
        XCTAssertEqual(list.tableView.rectForRow(at: row).height, freshList.tableView.rectForRow(at: row).height, accuracy: 0.5)
        try assertAllTextFits(in: freshList.tableView)
    }

    // MARK: - Helpers

    private func makeSections(showsTrailingLogos: Bool = true) -> [ListSection] {
        let style = ListComponentStyle()
        func logoURL(_ name: String) -> URL {
            URL(string: "https://checkoutshopper-test.adyen.com/images/logos/\(name).png")!
        }

        let storedCard = ListItem(
            title: "•••• 3434",
            subtitle: "Expires 03/30",
            icon: .init(url: logoURL("mc")),
            style: style.listItem
        )
        let payPal = ListItem(title: "PayPal", icon: .init(url: logoURL("paypal")), style: style.listItem)
        let payByBank = ListItem(
            title: "Pay by Bank",
            icon: .init(url: logoURL("paybybank_AIS_DD")),
            trailingInfo: showsTrailingLogos ? .logos(urls: PayByBankUSPaymentMethod.logoNames.map(logoURL), trailingText: "+") : nil,
            style: style.listItem
        )
        let longTitle = ListItem(
            title: "Pay later with Klarna in 30 days, no interest and no fees",
            icon: .init(url: logoURL("klarna")),
            style: style.listItem
        )

        return [
            ListSection(
                header: ListSectionHeader(title: "Stored", editingStyle: .delete, style: style.sectionHeader),
                items: [storedCard]
            ),
            ListSection(
                header: ListSectionHeader(title: "Others", style: style.sectionHeader),
                items: [payPal, payByBank, longTitle]
            )
        ]
    }

    private func showList(contentSizeCategory: UIContentSizeCategory, showsTrailingLogos: Bool = true) throws -> ListViewController {
        let container = UIViewController()
        let list = ListViewController(style: ListComponentStyle())
        container.addChild(list)
        container.view.addSubview(list.view)
        list.view.frame = container.view.bounds
        list.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        list.didMove(toParent: container)
        container.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: contentSizeCategory), forChild: list)
        list.reload(newSections: makeSections(showsTrailingLogos: showsTrailingLogos))

        setupRootViewController(container)
        container.view.layoutIfNeeded()
        return list
    }

    private func setContentSizeCategory(_ category: UIContentSizeCategory, for list: ListViewController) throws {
        let container = try XCTUnwrap(list.parent)
        container.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: category), forChild: list)
        // Trait changes are delivered to the views during layout.
        container.view.setNeedsLayout()
        container.view.layoutIfNeeded()
        wait(for: .aMoment)
        container.view.layoutIfNeeded()
    }

    /// Asserts that the visible labels of the headers and rows are neither truncated nor cut off by their header or row.
    private func assertAllTextFits(in tableView: UITableView, line: UInt = #line) throws {
        var checkedLabels = 0
        for section in 0..<tableView.numberOfSections {
            let header = try XCTUnwrap(tableView.headerView(forSection: section), line: line)
            checkedLabels += assertTextFits(in: header, line: line)
        }
        for cell in tableView.visibleCells {
            checkedLabels += assertTextFits(in: cell, line: line)
        }
        XCTAssertGreaterThan(checkedLabels, 0, line: line)
    }

    private func assertTextFits(in container: UIView, line: UInt) -> Int {
        let labels = allSubviews(of: container)
            .compactMap { $0 as? UILabel }
            .filter { !$0.isHidden && $0.window != nil && !($0.text ?? "").isEmpty && $0.alpha > 0 }

        for label in labels {
            let fittingWidth = label.numberOfLines == 1 ? CGFloat.greatestFiniteMagnitude : label.bounds.width
            let fittingSize = label.sizeThatFits(CGSize(width: fittingWidth, height: .greatestFiniteMagnitude))
            let text = label.text ?? ""
            XCTAssertGreaterThanOrEqual(label.bounds.height + 0.5, fittingSize.height, "'\(text)' is cut off vertically", line: line)
            if label.numberOfLines == 1 {
                XCTAssertGreaterThanOrEqual(label.bounds.width + 0.5, fittingSize.width, "'\(text)' is truncated", line: line)
            }

            let frame = label.convert(label.bounds, to: container)
            XCTAssertGreaterThanOrEqual(frame.minY, -0.5, "'\(text)' starts above its container", line: line)
            XCTAssertLessThanOrEqual(frame.maxY, container.bounds.height + 0.5, "'\(text)' ends below its container", line: line)
        }
        return labels.count
    }

    private func allSubviews(of view: UIView) -> [UIView] {
        view.subviews + view.subviews.flatMap { allSubviews(of: $0) }
    }
}
