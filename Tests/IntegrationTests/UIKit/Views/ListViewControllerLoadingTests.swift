//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import XCTest

final class ListViewControllerLoadingTests: XCTestCase {

    private let linkURL = URL(string: "https://www.adyen.com/terms")!

    func testRowsFitDisclaimerWhileLoadingAndAfterwards() throws {
        let (list, items, _) = try makeLoadingList()
        let tableView = try XCTUnwrap(list.tableView)
        var grewWhileLoading = false

        for (row, item) in items.enumerated() {
            let indexPath = IndexPath(row: row, section: 0)
            let height = tableView.rectForRow(at: indexPath).height

            item.startLoading()
            list.view.layoutIfNeeded()
            grewWhileLoading = grewWhileLoading || tableView.rectForRow(at: indexPath).height > height + 0.5
            try assertDisclaimerFits(in: tableView, at: indexPath)

            item.stopLoading()
            list.view.layoutIfNeeded()
            XCTAssertEqual(tableView.rectForRow(at: indexPath).height, height, accuracy: 0.5)
            try assertDisclaimerFits(in: tableView, at: indexPath)
        }

        XCTAssertTrue(grewWhileLoading, "Expected at least one disclaimer to need an extra line next to the activity indicator")
    }

    func testListUpdatesPreferredContentSizeWithMeasuredHeightWhenLoadingChangesItsHeight() throws {
        let (list, items, container) = try makeLoadingList()
        let tableView = try XCTUnwrap(list.tableView)
        var didChangeHeight = false

        for item in items {
            let contentHeight = tableView.contentSize.height
            container.preferredContentHeights = []

            item.startLoading()
            list.view.layoutIfNeeded()
            let loadingHeight = tableView.contentSize.height
            let updatesWhileLoading = container.preferredContentHeights

            item.stopLoading()
            list.view.layoutIfNeeded()
            let updatesAfterLoading = container.preferredContentHeights.dropFirst(updatesWhileLoading.count)

            // Rounding errors can cause updates without a height change, but every update has to report the measured height.
            updatesWhileLoading.forEach { XCTAssertEqual($0, loadingHeight, accuracy: 0.5) }
            updatesAfterLoading.forEach { XCTAssertEqual($0, contentHeight, accuracy: 0.5) }

            if loadingHeight > contentHeight + 0.5 {
                XCTAssertEqual(updatesWhileLoading.count, 1)
                XCTAssertEqual(updatesAfterLoading.count, 1)
                didChangeHeight = true
            }
        }

        XCTAssertTrue(didChangeHeight)
    }

    func testStopLoadingWithoutLoadingItemDoesNotUpdatePreferredContentSize() throws {
        let (list, items, container) = try makeLoadingList()

        container.preferredContentHeights = []
        list.stopLoading()
        XCTAssertTrue(container.preferredContentHeights.isEmpty)

        list.reload(newSections: [ListSection(items: items)])
        XCTAssertEqual(container.preferredContentHeights.count, 1)
    }

    private final class PreferredContentSizeContainer: UIViewController, PreferredContentSizeConsumer {
        var preferredContentHeights: [CGFloat] = []
        func willUpdatePreferredContentSize() {}
        func didUpdatePreferredContentSize() {
            preferredContentHeights.append(children.first?.preferredContentSize.height ?? 0)
        }
    }

    /// Shows a list with disclaimers of different lengths, so that the activity indicator makes some of them wrap onto another line.
    private func makeLoadingList() throws -> (ListViewController, [ListItem], PreferredContentSizeContainer) {
        let extraWords = ["Lorem", "ipsum", "dolor", "sit", "amet", "consectetur", "adipiscing", "elit", "sed"]
        let items = (0...extraWords.count).map { count -> ListItem in
            let message = (
                ["Attention ! Un crédit coûte de l'argent et doit être remboursé. %{linkText} applicables."]
                    + extraWords.prefix(count)
            ).joined(separator: " ")
            let item = ListItem(title: "Pay over time with Klarna.")
            item.disclaimer = PaymentMethodDisclaimer(message: message, linkText: "Conditions générales", link: linkURL.absoluteString)
            return item
        }

        let container = PreferredContentSizeContainer()
        let list = ListViewController(style: ListComponentStyle())
        container.addChild(list)
        container.view.addSubview(list.view)
        list.didMove(toParent: container)
        container.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: .accessibilityLarge), forChild: list)
        setupRootViewController(container)
        // Tall enough for all rows to be visible.
        list.view.frame = CGRect(x: 0, y: 0, width: container.view.bounds.width, height: 10000)
        list.reload(newSections: [ListSection(items: items)])
        list.view.layoutIfNeeded()

        XCTAssertEqual(list.tableView.visibleCells.count, items.count)
        return (list, items, container)
    }

    private func assertDisclaimerFits(in tableView: UITableView, at indexPath: IndexPath, line: UInt = #line) throws {
        let cell = try XCTUnwrap(tableView.cellForRow(at: indexPath), line: line)
        let textView = try XCTUnwrap(cell.contentView.allSubviews.compactMap { $0 as? UITextView }.first, line: line)
        let fittingHeight = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: .greatestFiniteMagnitude)).height
        XCTAssertGreaterThanOrEqual(textView.bounds.height + 0.5, fittingHeight, "Row \(indexPath.row) is cut off", line: line)
        XCTAssertLessThanOrEqual(textView.convert(textView.bounds, to: cell).maxY, cell.bounds.height + 0.5, line: line)
    }
}

private extension UIView {
    var allSubviews: [UIView] {
        subviews + subviews.flatMap(\.allSubviews)
    }
}
