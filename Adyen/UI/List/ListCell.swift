//
// Copyright (c) 2018 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import UIKit

/// A cell in a ListViewController.
@_spi(AdyenInternal)
public final class ListCell: UITableViewCell {
    
    override public init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        
        accessibilityTraits = .button
        contentView.addSubview(itemView)
        
        configureConstraints()
    }
    
    @available(*, unavailable)
    public required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override public func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
            
        guard let highlightedBackgroundColor = item?.style.highlightedBackgroundColor else {
            return
        }
        
        contentView.backgroundColor = highlighted ? highlightedBackgroundColor : item?.style.backgroundColor
    }
    
    // MARK: - Item
    
    /// The item displayed in the cell cell.
    public var item: ListItem? {
        didSet {
            itemView.item = item
            itemView.accessibilityIdentifier = item?.identifier.map { ViewIdentifierBuilder.build(scopeInstance: $0, postfix: "itemView") }
            backgroundColor = item?.style.backgroundColor
            resetAccessoryView()
            
            accessibilityLabel = itemView.accessibilityLabel
            accessibilityCustomActions = itemView.accessibilityCustomActions
            isAccessibilityElement = item != nil
        }
    }
    
    // MARK: - Internal
    
    /// Indicates if the cell is in an enabled state.
    internal var isEnabled = true {
        didSet {
            let opacity: Float = isEnabled ? 1.0 : 0.3
            UIView.animate(withDuration: 0.2, delay: 0.0, options: [.curveEaseInOut], animations: { [weak self] in
                self?.layer.opacity = opacity
            }, completion: nil)
        }
    }
    
    // MARK: - Activity Indicator
    
    private lazy var editingActivityIndicatorView: UIActivityIndicatorView = {
        let indicatorView = UIActivityIndicatorView(style: activityIndicatorViewStyle)
        indicatorView.translatesAutoresizingMaskIntoConstraints = false
        return indicatorView
    }()
    
    private lazy var editingActivityIndicatorViewConstraints = [
        editingActivityIndicatorView.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
        editingActivityIndicatorView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
    ]
    
    /// Indicates whether an activity indicator should be shown as an accessory.
    internal var showsActivityIndicator: Bool = false {
        didSet {
            if showsActivityIndicator {
                showActivityIndicatorView()
            } else {
                hideActivityIndicatorView()
            }
        }
    }
    
    private func showActivityIndicatorView() {
        if isEditing {
            contentView.addSubview(editingActivityIndicatorView)
            NSLayoutConstraint.activate(editingActivityIndicatorViewConstraints)
            editingActivityIndicatorView.startAnimating()
        } else {
            let activityIndicatorView = UIActivityIndicatorView(style: activityIndicatorViewStyle)
            activityIndicatorView.startAnimating()
            accessoryView = activityIndicatorView
        }
    }
    
    private func hideActivityIndicatorView() {
        if isEditing {
            editingActivityIndicatorView.removeFromSuperview()
            NSLayoutConstraint.deactivate(editingActivityIndicatorViewConstraints)
            editingActivityIndicatorView.stopAnimating()
        } else {
            resetAccessoryView()
        }
    }
    
    private func resetAccessoryView() {
        accessoryView = nil
    }
    
    private var activityIndicatorViewStyle: UIActivityIndicatorView.Style {
        if #available(iOS 13.0, *) {
            return .medium
        } else {
            return .gray
        }
    }
    
    // MARK: - Item View
    
    private lazy var itemView: ListItemView = {
        let itemView = ListItemView()
        itemView.translatesAutoresizingMaskIntoConstraints = false
        itemView.preservesSuperviewLayoutMargins = false
        itemView.layoutMargins = .zero
        
        return itemView
    }()
    
    // MARK: - Layout
    
    override public func systemLayoutSizeFitting(
        _ targetSize: CGSize,
        withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,
        verticalFittingPriority: UILayoutPriority
    ) -> CGSize {
        // The wrapping labels keep the width of the last layout, which is stale when the width available to the item changes,
        // e.g. when the activity indicator is shown or hidden, or when the table view gets wider.
        itemView.resetWrappingLabelWidths()
        return super.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: horizontalFittingPriority,
            verticalFittingPriority: verticalFittingPriority
        )
    }
    
    private func configureConstraints() {
        let layoutGuide = contentView.layoutMarginsGuide
        
        let constraints = [
            itemView.topAnchor.constraint(equalTo: topAnchor),
            itemView.leadingAnchor.constraint(equalTo: layoutGuide.leadingAnchor),
            itemView.trailingAnchor.constraint(equalTo: layoutGuide.trailingAnchor),
            itemView.bottomAnchor.constraint(equalTo: bottomAnchor),
            contentView.heightAnchor
                .constraint(greaterThanOrEqualToConstant: 48.0)
                .adyen.with(priority: .defaultHigh),
            // Lets the cell grow with an item view that is taller than the minimum height.
            contentView.heightAnchor
                .constraint(greaterThanOrEqualTo: itemView.heightAnchor)
                .adyen.with(priority: .defaultHigh)
        ]
        
        NSLayoutConstraint.activate(constraints)
    }
    
}
