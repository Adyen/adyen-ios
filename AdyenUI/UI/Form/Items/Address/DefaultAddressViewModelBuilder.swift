//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@_spi(AdyenInternal) import struct Adyen.LocalizationKey
import Foundation

package struct AddressViewModelBuilderContext {
    package var countryCode: String?
    package var isOptional: Bool
}

package protocol AddressViewModelBuilder {
    func build(context: AddressViewModelBuilderContext) -> AddressViewModel
}

package struct DefaultAddressViewModelBuilder: AddressViewModelBuilder {

    package init() {}

    package func build(context: AddressViewModelBuilderContext) -> AddressViewModel {
        var viewModel = AddressViewModel(
            labels: [
                .city: .cityFieldTitle,
                .houseNumberOrName: .houseNumberFieldTitle,
                .street: .streetFieldTitle,
                .stateOrProvince: .provinceOrTerritoryFieldTitle,
                .postalCode: .postalCodeFieldTitle,
                .apartment: .apartmentSuiteFieldTitle
            ],
            optionalFields: context.isOptional ? AddressField.allCases : [.apartment],
            scheme: AddressField.allCases.filter { $0 != .country }.map { .item($0) }
        )
        switch context.countryCode {
        case "BR":
            viewModel.labels[.stateOrProvince] = .stateFieldTitle
        case "CA":
            viewModel.labels[.houseNumberOrName] = .apartmentSuiteFieldTitle
            viewModel.labels[.stateOrProvince] = .provinceOrTerritoryFieldTitle
            viewModel.labels[.street] = .addressFieldTitle
            viewModel.optionalFields = context.isOptional ? AddressField.allCases : [.houseNumberOrName]
            viewModel.scheme = [.street, .houseNumberOrName, .city, .postalCode, .stateOrProvince].map { .item($0) }
        case "GB":
            viewModel.labels[.city] = .cityTownFieldTitle
            viewModel.scheme = [.houseNumberOrName, .street, .city, .postalCode].map { .item($0) }
        case "US":
            viewModel.labels[.postalCode] = .zipCodeFieldTitle
            viewModel.labels[.houseNumberOrName] = .apartmentSuiteFieldTitle
            viewModel.labels[.stateOrProvince] = .stateFieldTitle
            viewModel.labels[.street] = .addressFieldTitle
            viewModel.optionalFields = context.isOptional ? AddressField.allCases : [.houseNumberOrName]
            viewModel.scheme = [
                .item(.street),
                .item(.houseNumberOrName),
                .item(.city),
                .split(.stateOrProvince, .postalCode)
            ]
        default:
            break
        }

        return viewModel
    }
}
