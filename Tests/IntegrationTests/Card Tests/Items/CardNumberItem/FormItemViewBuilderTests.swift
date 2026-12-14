//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

class FormItemViewBuilderTests: XCTestCase {
    
    /// The phone number field shows the country code next to the number.
    /// With only one code to choose from, like +31 for the Netherlands, there is nothing to pick,
    /// so the code cannot be tapped to open a picker.
    func test_phoneExtensionPicker_withOneCountryCode_shouldNotBeSelectable() {
        let selectableValues: [PhoneExtension] = [.init(value: "+31", countryCode: "NL")]
        let item = FormPhoneExtensionPickerItem(
            preselectedExtension: selectableValues[0],
            selectableExtensions: selectableValues,
            validationFailureMessage: nil,
            style: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in })
        )
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormPhoneExtensionPickerItemView)
        XCTAssertFalse(item.allowsSelection)
    }
    
    /// With the full list of country codes, the shopper can tap the code in the phone number field
    /// to open the picker and choose another one.
    func test_phoneExtensionPicker_withManyCountryCodes_shouldBeSelectable() {
        let query = PhoneExtensionsQuery(paymentMethod: .generic)
        let selectableValues = PhoneExtensionsRepository.get(with: query)
        let item = FormPhoneExtensionPickerItem(
            preselectedExtension: selectableValues[0],
            selectableExtensions: selectableValues,
            validationFailureMessage: nil,
            style: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in })
        )
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormPhoneExtensionPickerItemView)
        XCTAssertTrue(item.allowsSelection)
    }
    
    func testViewBuildableFormTextItem() {
        let item = FormTextInputItem()
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormTextItemView<FormTextInputItem>)
    }
    
    func testFormToggleItemView() {
        let item = FormToggleItem()
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormToggleItemView)
    }
    
    func testFormSplitItemView() {
        let item = FormSplitItem(items: FormTextInputItem(), FormTextInputItem(), style: FormTextItemStyle())
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormSplitItemView)
        XCTAssertEqual(view.childItemViews.count, 2)
    }
    
    /// The payment form shows a phone number field that combines the country code and the number input.
    func test_phoneNumberItem_shouldBuildPhoneNumberField() {
        let selectableValues: [PhoneExtension] = [.init(value: "+31", countryCode: "NL")]
        let item = FormPhoneNumberItem(
            phoneNumber: nil,
            selectableValues: selectableValues,
            style: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in })
        )
        let view = item.build(with: FormItemViewBuilder())
        
        XCTAssertNotNil(view as? FormPhoneNumberItemView)
    }

    /// A shopper in the United States sees the address form in the US layout: it stacks 7 fields.
    func test_addressItem_forUnitedStates_shouldBuildUSAddressLayout() {
        let item = FormAddressItem(
            initialCountry: "US",
            configuration: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        let view = item.build(with: FormItemViewBuilder())

        XCTAssertNotNil(view as? FormVerticalStackItemView<FormAddressItem>)
        XCTAssertEqual(view.childItemViews.count, 7)
    }

    /// A shopper in the Netherlands sees the address form in the Dutch layout: it stacks 9 fields.
    func test_addressItem_forNetherlands_shouldBuildDutchAddressLayout() {
        let item = FormAddressItem(
            initialCountry: "NL",
            configuration: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        let view = item.build(with: FormItemViewBuilder())

        XCTAssertNotNil(view as? FormVerticalStackItemView<FormAddressItem>)
        XCTAssertEqual(view.childItemViews.count, 9)
    }

    /// A shopper in the United Kingdom sees the address form in the UK layout: it stacks 7 fields.
    func test_addressItem_forUnitedKingdom_shouldBuildUKAddressLayout() {
        let item = FormAddressItem(
            initialCountry: "GB",
            configuration: .init(),
            presenter: PresenterMock(present: { _, _ in }, dismiss: { _ in }),
            addressViewModelBuilder: DefaultAddressViewModelBuilder()
        )
        let view = item.build(with: FormItemViewBuilder())

        XCTAssertNotNil(view as? FormVerticalStackItemView<FormAddressItem>)
        XCTAssertEqual(view.childItemViews.count, 7)
    }
    
}
