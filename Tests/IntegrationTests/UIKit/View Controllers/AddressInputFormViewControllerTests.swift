//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@_spi(AdyenInternal) @testable import AdyenUI
import Foundation
import XCTest

class AddressInputFormViewControllerTests: XCTestCase {
    
    private let secondaryScreenPresenter = SecondaryScreenPresenterMock()
    
    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }
    
    func testAddressNL() throws {
        // Given
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "NL",
                prefillAddress: nil,
                searchHandler: nil
            )
        )
        viewController.loadViewIfNeeded()

        let view: UIView = viewController.view

        let houseNumberItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.houseNumberOrName"))
        let countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        let addressItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.street"))
        let apartmentSuiteItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.apartment"))
        let cityItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.city"))
        let provinceOrTerritoryItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.stateOrProvince"))
        let postalCodeItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.postalCode"))

        XCTAssertNil(view.findView(by: "AddressInputFormViewController.addressItem.title"))
        
        XCTAssertEqual(countryItemView.titleLabel.text, "Country or region")
        XCTAssertEqual(countryItemView.item.value?.title, "Netherlands")
        XCTAssertEqual(houseNumberItemView.titleLabel.text, "House number")
        XCTAssertEqual(addressItemView.titleLabel.text, "Street")
        XCTAssertEqual(apartmentSuiteItemView.titleLabel.text, "Apartment / Suite (optional)")
        XCTAssertEqual(cityItemView.titleLabel.text, "City")
        XCTAssertEqual(provinceOrTerritoryItemView.titleLabel.text, "Province or Territory")
        XCTAssertEqual(postalCodeItemView.titleLabel.text, "Postal code")

        XCTAssertFalse(houseNumberItemView.isShowingValidationError)
        XCTAssertFalse(addressItemView.isShowingValidationError)
        XCTAssertFalse(apartmentSuiteItemView.isShowingValidationError)
        XCTAssertFalse(cityItemView.isShowingValidationError)
        XCTAssertFalse(provinceOrTerritoryItemView.isShowingValidationError)
        XCTAssertFalse(postalCodeItemView.isShowingValidationError)
        
        let doneButton = try XCTUnwrap(viewController.navigationItem.rightBarButtonItem)
        try doneButton.tap()
        
        wait { houseNumberItemView.isShowingValidationError }
        XCTAssertTrue(addressItemView.isShowingValidationError)
        XCTAssertFalse(apartmentSuiteItemView.isShowingValidationError)
        XCTAssertTrue(cityItemView.isShowingValidationError)
        XCTAssertTrue(provinceOrTerritoryItemView.isShowingValidationError)
        XCTAssertTrue(postalCodeItemView.isShowingValidationError)
    }
    
    func testAddressUS() throws {
        
        // Given
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "US",
                prefillAddress: nil,
                searchHandler: nil
            )
        )
        
        viewController.loadViewIfNeeded()

        // When
        let view: UIView = viewController.view

        let houseNumberItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.houseNumberOrName"))
        let countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        let addressItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.street"))
        let apartmentSuiteItemView = view.findView(with: "AddressInputFormViewController.address.apartment") as? FormTextInputItemView
        let cityItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.city"))
        let provinceOrTerritoryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.stateOrProvince"))
        let postalCodeItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.postalCode"))
        let searchItemView = view.findView(with: "AddressInputFormViewController.searchBar") as? FormSearchButtonItemView

        // Then
        XCTAssertNil(searchItemView)
        XCTAssertNil(apartmentSuiteItemView)

        XCTAssertEqual(countryItemView.titleLabel.text, "Country or region")
        XCTAssertEqual(countryItemView.item.value?.title, "United States")
        XCTAssertEqual(houseNumberItemView.titleLabel.text, "Apartment / Suite (optional)")
        XCTAssertEqual(addressItemView.titleLabel.text, "Address")
        XCTAssertEqual(cityItemView.titleLabel.text, "City")
        XCTAssertEqual(provinceOrTerritoryItemView.titleLabel.text, "State")
        XCTAssertEqual(postalCodeItemView.titleLabel.text, "Zip code")

        XCTAssertFalse(houseNumberItemView.isShowingValidationError)
        XCTAssertFalse(addressItemView.isShowingValidationError)
        XCTAssertFalse(cityItemView.isShowingValidationError)
        XCTAssertFalse(postalCodeItemView.isShowingValidationError)

        let doneButton = try XCTUnwrap(viewController.navigationItem.rightBarButtonItem)
        try doneButton.tap()
        
        wait { !houseNumberItemView.isShowingValidationError }
        wait { addressItemView.isShowingValidationError }
        wait { cityItemView.isShowingValidationError }
        wait { postalCodeItemView.isShowingValidationError }
    }

    func testAddressUK() throws {
        
        // Given
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "GB",
                prefillAddress: nil,
                searchHandler: nil
            )
        )
        
        let navController = UINavigationController(rootViewController: viewController)
        navController.loadViewIfNeeded()
        
        let view: UIView = viewController.view

        let houseNumberItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.houseNumberOrName"))
        let countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        let addressItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.street"))
        let apartmentSuiteItemView = view.findView(with: "AddressInputFormViewController.address.apartment") as? FormTextInputItemView
        let cityItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.city"))
        let provinceOrTerritoryItemView = view.findView(with: "AddressInputFormViewController.address.stateOrProvince") as? FormPickerItemView<FormPickerElement>
        let postalCodeItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.postalCode"))

        XCTAssertNil(apartmentSuiteItemView)
        XCTAssertEqual(countryItemView.titleLabel.text, "Country or region")
        XCTAssertEqual(countryItemView.item.value?.title, "United Kingdom")
        XCTAssertEqual(houseNumberItemView.titleLabel.text, "House number")
        XCTAssertEqual(addressItemView.titleLabel.text, "Street")
        XCTAssertEqual(cityItemView.titleLabel.text, "City / Town")
        XCTAssertNil(provinceOrTerritoryItemView)
        XCTAssertEqual(postalCodeItemView.titleLabel.text, "Postal code")
    }

    func testAddressSelectCountry() throws {

        // Given
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "CA",
                prefillAddress: nil,
                searchHandler: nil
            )
        )
        
        let navController = UINavigationController(rootViewController: viewController)
        navController.loadViewIfNeeded()

        let view: UIView = viewController.view

        var houseNumberItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.houseNumberOrName"))
        var countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        var addressItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.street"))
        var apartmentSuiteItemView: FormTextInputItemView! = view.findView(with: "AddressInputFormViewController.address.apartment")
        var cityItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.city"))
        var provinceOrTerritoryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.stateOrProvince"))
        var postalCodeItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.postalCode"))

        XCTAssertNil(apartmentSuiteItemView)

        XCTAssertEqual(countryItemView.titleLabel.text, "Country or region")
        XCTAssertEqual(countryItemView.item.value?.title, "Canada")
        XCTAssertEqual(houseNumberItemView.titleLabel.text, "Apartment / Suite (optional)")
        XCTAssertEqual(addressItemView.titleLabel.text, "Address")
        XCTAssertEqual(cityItemView.titleLabel.text, "City")
        XCTAssertEqual(provinceOrTerritoryItemView.titleLabel.text, "Province or Territory")
        XCTAssertEqual(postalCodeItemView.titleLabel.text, "Postal code")
        XCTAssertNil(apartmentSuiteItemView)

        countryItemView.item.value = try XCTUnwrap(countryItemView.item.selectableValues.first { $0.identifier == "BR" })

        houseNumberItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.houseNumberOrName"))
        countryItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        addressItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.street"))
        apartmentSuiteItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.apartment"))
        cityItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.city"))
        provinceOrTerritoryItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.stateOrProvince"))
        postalCodeItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.postalCode"))

        XCTAssertEqual(countryItemView.titleLabel.text, "Country or region")
        XCTAssertEqual(countryItemView.item.value?.title, "Brazil")
        XCTAssertEqual(houseNumberItemView.titleLabel.text, "House number")
        XCTAssertEqual(addressItemView.titleLabel.text, "Street")
        XCTAssertEqual(cityItemView.titleLabel.text, "City")
        XCTAssertEqual(provinceOrTerritoryItemView.titleLabel.text, "State")
        XCTAssertEqual(postalCodeItemView.titleLabel.text, "Postal code")
        XCTAssertEqual(apartmentSuiteItemView.titleLabel.text, "Apartment / Suite (optional)")
    }
    
    func testSearchBarVisibility() throws {
        // Given
        
        let searchExpectation = expectation(description: "Search handler triggered")
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "CA",
                searchHandler: { currentInput in
                    XCTAssertEqual(currentInput, .init(country: "CA"))
                    searchExpectation.fulfill()
                }
            )
        )

        setupRootViewController(UINavigationController(rootViewController: viewController))

        let view: UIView = viewController.view
        let searchItemView: FormSearchButtonItemView = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.searchBar"))
        
        _ = searchItemView.becomeFirstResponder()
        
        wait(for: [searchExpectation], timeout: 10)
    }
    
    func testDoneButtonStateNoPrefill() {
        
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "NL"
            )
        )
        
        let navVC = UINavigationController(rootViewController: viewController)
        navVC.loadViewIfNeeded()
        viewController.loadViewIfNeeded()

        XCTAssertEqual(
            viewController.navigationItem.rightBarButtonItem?.isEnabled,
            false
        )
    }
    
    func testDoneButtonStatePrefillCountryAddingStreet() throws {
        
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "NL",
                prefillAddress: .init(country: "US")
            )
        )

        let navVC = UINavigationController(rootViewController: viewController)
        navVC.loadViewIfNeeded()
        viewController.loadViewIfNeeded()

        XCTAssertEqual(
            viewController.navigationItem.rightBarButtonItem?.isEnabled,
            false
        )
        
        // Adding street name value
        
        let countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(viewController.view.findView(with: "AddressInputFormViewController.address.country"))
        countryItemView.item.value = .init(identifier: "DE", title: "DE", subtitle: nil)
        
        XCTAssertEqual(
            viewController.navigationItem.rightBarButtonItem?.isEnabled,
            true
        )
    }
    
    func testDoneButtonStatePrefillCountryAndStreet() {
        
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel(
                initialCountry: "NL",
                prefillAddress: .init(country: "NL", street: "Singel")
            )
        )
        
        let navController = UINavigationController(rootViewController: viewController)
        navController.loadViewIfNeeded()

        XCTAssertEqual(
            viewController.navigationItem.rightBarButtonItem?.isEnabled,
            true
        )
    }
    
    func test_navigationItem_shouldAskForLargeTitle() {
        // Given
        let viewController = AddressInputFormViewController(
            viewModel: viewModel()
        )

        // Then
        XCTAssertEqual(viewController.title, "Address")
        XCTAssertEqual(viewController.navigationItem.largeTitleDisplayMode, .always)
    }

    func test_itemSetup() throws {
        
        let viewController = AddressInputFormViewController(
            viewModel: self.viewModel()
        )
        
        let pickerSearchViewController = try presentCountryPicker(for: viewController)
        let firstListItem = try firstListItem(from: pickerSearchViewController)

        // The picker lists `NSLocale.isoCountryCodes` in order, whose first entry is OS-dependent.
        let expectedCode = try XCTUnwrap(NSLocale.isoCountryCodes.first)
        let expectedTitle = (Locale(identifier: Locale.current.identifier) as NSLocale)
            .displayName(forKey: .countryCode, value: expectedCode)
        XCTAssertNil(firstListItem.icon)
        XCTAssertEqual(firstListItem.title, expectedTitle)
        XCTAssertEqual(firstListItem.subtitle, expectedCode)
    }

    func test_countryPicker_whenPresented_shouldShowHeaderSearchAndSelectedCountry() throws {
        let viewController = AddressInputFormViewController(
            viewModel: viewModel(initialCountry: "NL")
        )

        let pickerViewController = try presentCountryPicker(for: viewController)
        let searchViewController = try searchViewController(from: pickerViewController)
        let headerView = try XCTUnwrap(searchViewController.headerView as? FormPickerHeaderView)

        XCTAssertEqual(headerView.titleLabel.text, "Country or region")
        XCTAssertEqual(headerView.subtitleLabel.text, "Search and select your country/region.")
        XCTAssertNil(searchViewController.title)
        XCTAssertTrue(searchViewController.searchBar.isDescendant(of: searchViewController.view))
        XCTAssertEqual(
            searchViewController.viewModel.interfaceState.results?
                .filter(\.isSelected)
                .map(\.identifier),
            ["NL"]
        )
    }

    func test_countryPicker_withLocalizationProvider_shouldShowHeaderOverrides() throws {
        let title = "Choose a country"
        let description = "Select where you live."
        let provider = CountryPickerLocalizationProviderMock(values: [
            .countryPickerTitle: title,
            .countryPickerDescription: description
        ])
        let localizationParameters = LocalizationParameters().withProvider(provider)
        let viewController = AddressInputFormViewController(
            viewModel: viewModel(localizationParameters: localizationParameters)
        )

        let pickerViewController = try presentCountryPicker(for: viewController)
        let searchViewController = try searchViewController(from: pickerViewController)
        let headerView = try XCTUnwrap(searchViewController.headerView as? FormPickerHeaderView)

        XCTAssertEqual(headerView.titleLabel.text, title)
        XCTAssertEqual(headerView.subtitleLabel.text, description)
    }

    func test_countryPicker_whenInitialCountryUnsupported_shouldNotSelectResult() throws {
        let viewController = AddressInputFormViewController(
            viewModel: viewModel(
                initialCountry: "ZZ",
                supportedCountryCodes: ["NL"]
            )
        )

        let pickerViewController = try presentCountryPicker(for: viewController)
        let searchViewController = try searchViewController(from: pickerViewController)
        let results = try XCTUnwrap(searchViewController.viewModel.interfaceState.results)

        XCTAssertEqual(results.map(\.identifier), ["NL"])
        XCTAssertFalse(results.contains(where: \.isSelected))
    }

    func test_countryPicker_whenSingleCountrySupported_shouldShowOnlySelectedCountry() throws {
        let viewController = AddressInputFormViewController(
            viewModel: viewModel(
                initialCountry: "NL",
                supportedCountryCodes: ["NL"]
            )
        )

        let pickerViewController = try presentCountryPicker(for: viewController)
        let searchViewController = try searchViewController(from: pickerViewController)
        let results = try XCTUnwrap(searchViewController.viewModel.interfaceState.results)

        XCTAssertEqual(results.map(\.identifier), ["NL"])
        XCTAssertEqual(results.filter(\.isSelected).map(\.identifier), ["NL"])
    }

    func test_countryPicker_whenDifferentCountrySelected_shouldUpdateAddressCountry() throws {
        let viewController = AddressInputFormViewController(
            viewModel: viewModel(
                initialCountry: "NL",
                supportedCountryCodes: ["BR", "NL"]
            )
        )

        let pickerViewController = try presentCountryPicker(for: viewController)
        let searchViewController = try searchViewController(from: pickerViewController)
        let brazilItem = try XCTUnwrap(
            searchViewController.viewModel.interfaceState.results?
                .first { $0.identifier == "BR" }
        )

        brazilItem.selectionHandler?()

        XCTAssertEqual(viewController.addressItem.countryPickerItem.value?.identifier, "BR")
        XCTAssertEqual(viewController.addressItem.value.country, "BR")
    }
}

private extension AddressInputFormViewControllerTests {
    
    func presentCountryPicker(
        for viewController: AddressInputFormViewController
    ) throws -> FormPickerSearchViewController<FormPickerElement> {
        secondaryScreenPresenter.source = viewController
        setupRootViewController(viewController)
        let view: UIView = viewController.view
        let countryItemView: FormPickerItemView<FormPickerElement> = try XCTUnwrap(view.findView(with: "AddressInputFormViewController.address.country"))
        countryItemView.item.selectionHandler()
        return try waitUntilTopPresenter(isOfType: FormPickerSearchViewController.self)
    }
    
    func searchViewController(
        from pickerSearchViewController: FormPickerSearchViewController<FormPickerElement>
    ) throws -> SearchViewController {
        pickerSearchViewController.loadViewIfNeeded()
        return pickerSearchViewController
    }

    func firstListItem(from pickerSearchViewController: FormPickerSearchViewController<FormPickerElement>) throws -> ListItem {
        let searchViewController = try searchViewController(from: pickerSearchViewController)
        let resultsList = searchViewController.resultsListViewController
        wait { resultsList.viewIfLoaded?.window != nil }
        let firstCell = try XCTUnwrap(resultsList.tableView.visibleCells.first as? ListCell)
        return try XCTUnwrap(firstCell.item)
    }
    
    func viewModel(
        localizationParameters: LocalizationParameters? = nil,
        initialCountry: String = "NL",
        prefillAddress: PostalAddress? = nil,
        style: FormComponentStyle = .init(),
        supportedCountryCodes: Set<String>? = nil,
        searchHandler: AddressInputFormViewController.ShowSearchHandler? = nil
    ) -> AddressInputFormViewController.ViewModel {
        
        .init(
            for: .billing,
            style: style,
            localizationParameters: localizationParameters,
            initialCountry: initialCountry,
            prefillAddress: prefillAddress,
            supportedCountryCodes: supportedCountryCodes,
            handleShowSearch: searchHandler,
            secondaryScreenPresenter: secondaryScreenPresenter,
            completionHandler: { _ in }
        )
    }
}

private final class CountryPickerLocalizationProviderMock: CheckoutLocalizationProvider {

    private let values: [CheckoutLocalizationKey: String]

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        values[key]
    }
}
