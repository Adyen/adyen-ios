//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

extension AddressInputFormViewController {
    
    package typealias ShowSearchHandler = (_ currentInput: PostalAddress) -> Void
    
    /// The view model for ``AddressInputFormViewController``
    package struct ViewModel {
        
        internal let supportedCountryCodes: Set<String>?
        internal let prefillAddress: PostalAddress?
        internal let initialCountry: String?
        internal let style: FormComponentStyle
        internal let theme: CheckoutTheme
        internal let addressViewModelBuilder: AddressViewModelBuilder
        internal let localizationParameters: LocalizationParameters?
        
        internal var title: String {
            addressType.title(with: localizationParameters)
        }
        
        private let addressType: FormAddressPickerItem.AddressType
        private let showSearchHandler: ShowSearchHandler?
        private let completionHandler: (PostalAddress?) -> Void
        
        /// Shows the secondary screens opened from the form, like the country picker.
        internal let secondaryScreenPresenter: WeakReferenceViewControllerPresenter
        
        /// Initializes a view model for ``AddressInputFormViewController``
        ///
        /// - Parameters:
        ///   - style: The form style.
        ///   - localizationParameters: The localization parameters.
        ///   - initialCountry: The initially selected country, or `nil` to select none.
        ///   - prefillAddress: The address to prefill the form with. If `nil` the search screen is shown on first appearance.
        ///   - supportedCountryCodes: Supported country codes. If `nil`, all country codes are listed.
        ///   - addressViewModelBuilder: A closure providing addresses based on a search term
        ///   - handleShowSearch: An optional closure that handles showing search - if provided, a search bar is shown
        ///   - secondaryScreenPresenter: Shows the secondary screens opened from the form, like the country picker.
        ///    It is the presenter that showed the form, so they appear the same way: pushed or modal.
        ///   - completionHandler: A closure that takes an optional address.
        ///    It's the presenters responsibility to dismiss the viewController.
        package init(
            for addressType: FormAddressPickerItem.AddressType,
            style: FormComponentStyle,
            theme: CheckoutTheme = .default,
            localizationParameters: LocalizationParameters?,
            initialCountry: String?,
            prefillAddress: PostalAddress?,
            supportedCountryCodes: Set<String>?,
            addressViewModelBuilder: AddressViewModelBuilder = DefaultAddressViewModelBuilder(),
            handleShowSearch: ShowSearchHandler? = nil,
            secondaryScreenPresenter: ViewControllerPresenter,
            completionHandler: @escaping (PostalAddress?) -> Void
        ) {
            self.addressType = addressType
            self.style = style
            self.theme = theme
            self.initialCountry = initialCountry
            self.prefillAddress = prefillAddress
            self.supportedCountryCodes = supportedCountryCodes
            self.addressViewModelBuilder = addressViewModelBuilder
            self.showSearchHandler = handleShowSearch
            self.secondaryScreenPresenter = .init(secondaryScreenPresenter)
            self.localizationParameters = localizationParameters
            self.completionHandler = completionHandler
        }
        
        internal var shouldShowSearch: Bool {
            showSearchHandler != nil
        }
        
        internal func handleShowSearch(currentInput: PostalAddress) {
            showSearchHandler?(currentInput)
        }
        
        internal func handleSubmit(validAddress: PostalAddress) {
            completionHandler(validAddress)
        }
    }
}
