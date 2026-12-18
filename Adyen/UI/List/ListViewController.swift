//
// Copyright (c) 2018 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import UIKit

/// Displays a list from which items can be selected.
@_spi(AdyenInternal)
public final class ListViewController: UITableViewController {
    
    /// Indicates the list view controller UI style.
    public let style: ViewStyle

    /// Delegate to handle different viewController events.
    public weak var delegate: ViewControllerDelegate?
    
    /// Initializes the list view controller.
    ///
    /// - Parameter style: The UI style.
    public init(style: ViewStyle) {
        self.style = style
        super.init(style: .grouped)
    }
    
    @available(*, unavailable)
    public required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override public var preferredContentSize: CGSize {
        get { tableView.contentSize }
        
        // swiftlint:disable:next unused_setter_value
        set { AdyenAssertion.assertionFailure(message: """
        PreferredContentSize is overridden for this view controller.
        getter - returns content size of scroll view.
        setter - no implemented.
        """) }
    }
    
    // MARK: - Data Source
    
    public var sections: [ListSection] {
        dataSource.sections
    }
    
    private lazy var dataSource: ListViewControllerDataSource = {
        if #available(iOS 13, *) {
            return DiffableListDataSource(tableView: tableView, cellProvider: { [weak self] tableView, indexPath, _ in
                self?.dataSource.cell(for: tableView, at: indexPath)
            })
        } else {
            return CoreListDataSource()
        }
    }()
    
    public func reload(newSections: [ListSection], animated: Bool = false) {
        dataSource.sections.flatMap(\.items).forEach { $0.loadingHandler = nil }
        
        dataSource.reload(newSections: newSections, tableView: tableView, animated: animated)
        adyen.updatePreferredContentSize()
        
        stopLoading()

        newSections.flatMap(\.items).forEach { item in
            item.loadingHandler = { [weak self] in self?.handleItem($1, isLoading: $0) }
        }
    }
    
    private func handleItem(_ item: ListItem, isLoading: Bool) {
        if isLoading {
            startLoading(for: item)
        } else {
            stopLoading()
        }
    }
    
    public func deleteItem(at indexPath: IndexPath, animated: Bool = true) {
        dataSource.deleteItem(at: indexPath, tableView: tableView, animated: animated)
        adyen.updatePreferredContentSize()
    }
    
    // MARK: - View
    
    override public func viewDidLoad() {
        super.viewDidLoad()
        
        view.backgroundColor = style.backgroundColor
        tableView.backgroundColor = style.backgroundColor
        tableView.backgroundView?.backgroundColor = style.backgroundColor
        tableView.isOpaque = false
        
        tableView.separatorColor = .clear
        tableView.sectionHeaderHeight = UITableView.automaticDimension
        tableView.estimatedSectionHeaderHeight = ListHeaderView.minimumHeight
        tableView.sectionFooterHeight = 0.0
        tableView.estimatedRowHeight = 56.0
        tableView.register(ListCell.self, forCellReuseIdentifier: dataSource.cellReuseIdentifier)
        tableView.register(ListHeaderView.self, forHeaderFooterViewReuseIdentifier: ListHeaderView.reuseIdentifier)
        tableView.dataSource = dataSource
        tableView.keyboardDismissMode = .onDrag

        delegate?.viewDidLoad(viewController: self)
    }

    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        delegate?.viewDidAppear(viewController: self)
    }
    
    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        delegate?.viewWillAppear(viewController: self)
    }
    
    // MARK: - UITableViewDelegate
    
    override public func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard let headerItem = sections[section].header else { return nil }
        
        let headerView: ListHeaderView
        
        let reuseIdentifier = ListHeaderView.reuseIdentifier
        
        if let dequeuedView = tableView.dequeueReusableHeaderFooterView(withIdentifier: reuseIdentifier) as? ListHeaderView {
            headerView = dequeuedView
        } else {
            headerView = ListHeaderView(reuseIdentifier: reuseIdentifier)
        }
        
        headerView.headerItem = headerItem

        headerView.accessibilityIdentifier = ViewIdentifierBuilder.build(
            scopeInstance: "Adyen.ListViewController",
            postfix: "headerView.\(section)"
        )
        headerView.onTrailingButtonTap = { [weak self, weak headerView] in
            self?.toggleEditingMode(headerView)
        }

        return headerView
    }
    
    private func toggleEditingMode(_ headerView: ListHeaderView?) {
        var isEditingModeOn = tableView.isEditing
        isEditingModeOn.toggle()
        headerView?.isEditing = isEditingModeOn
        tableView.setEditing(isEditingModeOn, animated: true)
    }

    override public func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        guard let footer = sections[section].footer else {
            return nil
        }
        let footerView = ListFooterView(title: footer.title, style: footer.style)
        footerView.accessibilityIdentifier = ViewIdentifierBuilder.build(
            scopeInstance: "Adyen.ListViewController",
            postfix: "footerView.\(section)"
        )
        return footerView
    }

    override public func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        sections[section].footer == nil ? 0 : 55
    }
    
    override public func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        sections[section].header == nil ? 0 : UITableView.automaticDimension
    }
    
    override public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let item = sections[indexPath.section].items[indexPath.item]
        item.selectionHandler?()
    }
    
    override public func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        sections[indexPath.section].header?.editingStyle.tableViewEditingStyle ?? .none
    }
    
    // MARK: - Item Loading state
    
    /// Starts a loading animation for a given ListItem.
    ///
    /// - Parameter item: The item to be shown as loading.
    private func startLoading(for item: ListItem) {
        let contentHeight = tableView.contentSize.height
        dataSource.startLoading(for: item, tableView)
        resizeIfHeightChanged(from: contentHeight)
    }
    
    /// Stops all loading animations.
    public func stopLoading() {
        let contentHeight = tableView.contentSize.height
        dataSource.stopLoading(tableView)
        resizeIfHeightChanged(from: contentHeight)
    }
    
    /// Loading can change the height of an item, and with it the height of the list.
    private func resizeIfHeightChanged(from contentHeight: CGFloat) {
        // Measuring the rows again can also change the height by a rounding error, which updates the sheet without a visible change.
        guard tableView.contentSize.height != contentHeight else { return }
        adyen.updatePreferredContentSize()
    }
}

extension EditingStyle {
    internal var tableViewEditingStyle: UITableViewCell.EditingStyle {
        switch self {
        case .delete:
            return .delete
        case .none:
            return .none
        }
    }
}
