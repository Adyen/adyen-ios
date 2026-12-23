//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import struct Adyen.LocalizationKey
import UIKit

/// A ``FormViewController`` with a ``FormAddressItem`` and optional ``FormSearchButtonItem``
package class AddressInputFormViewController: FormViewController {

    private let viewModel: ViewModel
    
    /// Shows the screens the form items open, like the country picker.
    /// Set by whoever created the form, which is the address lookup or a component.
    private var secondaryScreenPresenter: ViewControllerPresenter {
        viewModel.secondaryScreenPresenter
    }
    
    package init(viewModel: ViewModel) {
        self.viewModel = viewModel
        
        super.init(
            scrollEnabled: true,
            localizationParameters: viewModel.localizationParameters,
            theme: viewModel.theme
        )
        
        title = viewModel.title
        // Only has an effect where the navigation bar offers large titles, like in Drop-in.
        navigationItem.largeTitleDisplayMode = .always
        
        isModalInPresentation = true
        
        if viewModel.shouldShowSearch {
            append(searchButtonItem)
        }
        
        append(addressItem)
        
        setupNavigationItems()
    }
    
    override package func viewDidLoad() {
        super.viewDidLoad()
        
        // The done button should only be enabled once at least one field is filled in.
        // Either by prefilling or manually entering.
        // The country field is excluded as it is prefilled whenever there is an initial country.
        var itemWithoutCountry = addressItem.value
        itemWithoutCountry.country = nil
        navigationItem.rightBarButtonItem?.isEnabled = !itemWithoutCountry.isEmpty
        observe(addressItem.publisher, eventHandler: { [weak self] _ in
            self?.navigationItem.rightBarButtonItem?.isEnabled = true
        })
    }
    
    internal lazy var searchButtonItem: FormSearchButtonItem = {
        let identifier = ViewIdentifierBuilder.build(
            scopeInstance: Self.self,
            postfix: "searchBar"
        )
        
        return FormSearchButtonItem(
            placeholder: localizedString(.addressLookupSearchPlaceholder, localizationParameters),
            style: viewModel.style,
            identifier: identifier
        ) { [weak self] in
            guard let self else { return }
            self.viewModel.handleShowSearch(currentInput: self.addressItem.value)
        }
    }()
    
    internal lazy var addressItem: FormAddressItem = {
        let identifier = ViewIdentifierBuilder.build(
            scopeInstance: Self.self,
            postfix: "address"
        )
        
        let item = FormAddressItem(
            initialCountry: viewModel.initialCountry,
            configuration: .init(
                style: viewModel.style.addressStyle,
                localizationParameters: viewModel.localizationParameters,
                supportedCountryCodes: viewModel.supportedCountryCodes,
                showsHeader: false
            ),
            identifier: identifier,
            presenter: secondaryScreenPresenter,
            addressViewModelBuilder: viewModel.addressViewModelBuilder
        )
        viewModel.prefillAddress.map { item.value = $0 }
        item.style.backgroundColor = UIColor.Adyen.lightGray
        item.title = nil
        return item
    }()
}

extension AddressInputFormViewController {
    
    @objc
    internal func submitTapped() {
        guard validate() else { return }
        viewModel.handleSubmit(validAddress: addressItem.value)
    }
}

private extension AddressInputFormViewController {
    
    func setupNavigationItems() {
        
        navigationItem.rightBarButtonItem = .init(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(submitTapped)
        )
    }
}
