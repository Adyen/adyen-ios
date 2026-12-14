//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import UIKit

/// A control to select a phone extension from a list.
package final class FormPhoneExtensionPickerItemView: FormItemView<FormPhoneExtensionPickerItem> {

    private let theme: CheckoutTheme
    
    private lazy var valueLabel: AdyenLabel = {
        let label = AdyenLabel()
        label.apply(theme.elements.labels.body)
        return label
    }()
    
    private lazy var chevronView: UIImageView = {
        let chevronView = UIImageView(image: .adyenChevronDown)
        chevronView.tintColor = theme.colors.text
        chevronView.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        return chevronView
    }()
    
    /// The country code view.
    private lazy var countryCodeLabel: AdyenLabel = {
        let label = AdyenLabel()
        label.apply(theme.elements.labels.body)
        return label
    }()
    
    override package var accessibilityIdentifier: String? {
        didSet {
            valueLabel.accessibilityIdentifier = accessibilityIdentifier.map {
                ViewIdentifierBuilder.build(scopeInstance: $0, postfix: "label")
            }
        }
    }
    
    internal init(item: FormPhoneExtensionPickerItem, theme: CheckoutTheme) {
        self.theme = theme
        super.init(item: item)
        setupView()
        updateSelection()
        
        item.selectionHandler = { [weak self] in
            
            let topPresenter = self?.item.presenter
            weak var pickerScreen: UIViewController?
            let pickerViewController = FormPickerSearchViewController(
                localizationParameters: item.localizationParameters,
                configuration: item.configuration,
                options: item.selectableValues
            ) { [weak topPresenter, weak self] selectedItem in
                self?.item.value = selectedItem
                self?.updateSelection()
                guard let pickerScreen else { return }
                topPresenter?.dismissViewController(pickerScreen, animated: true)
            }
            pickerScreen = pickerViewController
            
            item.presenter?.presentViewController(pickerViewController, animated: true)
        }
    }
    
    package required convenience init(item: FormPhoneExtensionPickerItem) {
        self.init(item: item, theme: .default)
    }
    
    internal func setupView() {
        let arrangedSubviews: [UIView]
        if item.allowsSelection {
            arrangedSubviews = [countryCodeLabel, chevronView, valueLabel]
        } else {
            arrangedSubviews = [valueLabel]
        }
        let stackView = UIStackView(arrangedSubviews: arrangedSubviews)
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .fillProportionally
        stackView.spacing = 6
        stackView.isUserInteractionEnabled = false
        // Phone numbers in RTL languages are still read left to right
        // so we force it into this mode so the StackView order is consistent
        stackView.semanticContentAttribute = .forceLeftToRight
        
        let button = UIButton(type: .custom)
        if item.allowsSelection {
            button.addTarget(self, action: #selector(handleSelection), for: .touchUpInside)
        } else {
            button.isUserInteractionEnabled = false
        }
        
        button.addSubview(stackView)
        addSubview(button)
        
        stackView.adyen.anchor(inside: button)
        button.adyen.anchor(inside: self, with: .init(top: 0, left: 0, bottom: 1, right: 6))
    }
    
    internal func updateSelection() {
        countryCodeLabel.text = item.value?.countryCode
        valueLabel.text = item.value?.value
    }
    
    @objc
    private func handleSelection() {
        item.selectionHandler()
    }
}
