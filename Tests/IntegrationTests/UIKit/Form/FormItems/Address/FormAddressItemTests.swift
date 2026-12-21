//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

class FormAddressItemTests: XCTestCase {
    
    override func tearDown() {
        super.tearDown()
        AdyenAssertion.listener = nil
    }
    
    func testHeader() {
        
        let formAddressItem = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(
                supportedCountryCodes: ["NL", "US"],
                showsHeader: true
            ),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        
        XCTAssertTrue(formAddressItem.flatSubitems.contains { $0.identifier == "AdyenUI.FormAddressItem.title" })
        
        let formAddressItemWithoutHeader = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(
                supportedCountryCodes: ["NL", "US"],
                showsHeader: false
            ),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )

        XCTAssertFalse(formAddressItemWithoutHeader.flatSubitems.contains { $0.identifier == "AdyenUI.FormAddressItem.title" })
    }
    
    func testCountryPickerItemUpdate() {
        
        let formAddressItem = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(
                supportedCountryCodes: ["NL", "US"]
            ),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        
        XCTAssertEqual(formAddressItem.countryPickerItem.value?.identifier, "NL")
        
        formAddressItem.value = .init(country: "US")
        XCTAssertEqual(formAddressItem.countryPickerItem.value?.identifier, "US")
    }
    
    func testCountryPickerItemUpdateUnsupportedCountry() {
        
        let formAddressItem = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(
                supportedCountryCodes: ["NL", "US"]
            ),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        
        let expectation = XCTestExpectation(description: "Setting unsupported country should fail")
        
        AdyenAssertion.listener = { assertion in
            XCTAssertEqual(assertion, "The provided country 'XX' is not supported per configuration.")
            expectation.fulfill()
        }
        
        formAddressItem.value = .init(country: "XX")
        
        wait(for: [expectation], timeout: 0)
    }
    
    func test_nilInitialCountry_noAvailableCountries_then_noCountrySelectedAndRequiredFormInvalid() {

        let formAddressItem = makeSUT(initialCountry: nil, supportedCountryCodes: [])

        XCTAssertNil(formAddressItem.countryPickerItem.value)
        XCTAssertNil(formAddressItem.value.country)
        XCTAssertFalse(formAddressItem.countryPickerItem.isValid())
    }

    func testUpdateContext() {
        
        let expectation = expectation(description: "Should call delegate.didUpdateItems")
        
        let formAddressDelegate = AddressDelegateDummy { items in
            expectation.fulfill()
        }
        
        let formAddressItem = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        
        formAddressItem.delegate = formAddressDelegate
        
        formAddressItem.updateOptionalStatus(isOptional: true)
        
        wait(for: [expectation], timeout: 10)
    }

    func test_addressFields_forEachCountryScheme_shouldHaveNoPlaceholders() {
        for country in ["NL", "US", "CA", "GB", "BR"] {
            let formAddressItem = makeSUT(initialCountry: country)

            let textItems = formAddressItem.flatSubitems.compactMap { $0 as? FormTextInputItem }
            XCTAssertFalse(textItems.isEmpty, "Expected text fields for \(country)")
            textItems.forEach {
                XCTAssertNil($0.placeholder, "Unexpected placeholder on \($0.identifier ?? "") for \(country)")
            }

            let pickerItems = formAddressItem.flatSubitems.compactMap { $0 as? FormRegionPickerItem }
            XCTAssertFalse(pickerItems.isEmpty, "Expected the country picker for \(country)")
            pickerItems.forEach {
                XCTAssertNil($0.placeholder, "Unexpected hint on \($0.identifier ?? "") for \(country)")
            }
        }
    }

    func test_postalCodeItem_shouldHaveTitleAndNoPlaceholder() {
        let sut = FormPostalCodeItem()

        XCTAssertEqual(sut.title, localizedString(.postalCodeFieldTitle, nil))
        XCTAssertNil(sut.placeholder)

        sut.updateOptionalStatus(isOptional: true)

        XCTAssertNil(sut.placeholder)
    }

    private func makeSUT(
        initialCountry: String?,
        supportedCountryCodes: Set<String>? = nil
    ) -> FormAddressItem {
        FormAddressItem(
            initialCountry: initialCountry,
            configuration: .init(supportedCountryCodes: supportedCountryCodes),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
    }
}

// MARK: - Helpers

private class AddressDelegateDummy: SelfRenderingFormItemDelegate {
    let didUpdateItemsHandler: (_ items: [FormItem]) -> Void
    
    init(didUpdateItemsHandler: @escaping (_ items: [FormItem]) -> Void) {
        self.didUpdateItemsHandler = didUpdateItemsHandler
    }
    
    func didUpdateItems(_ items: [AdyenUI.FormItem]) {
        didUpdateItemsHandler(items)
    }
}
