//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

/// A picker form item for picking regions.
package final class FormRegionPickerItem: FormPickerItem<FormPickerElement> {
    
    package required init(
        preselectedRegion: Region?,
        selectableRegions: [Region],
        validationFailureMessage: String?,
        placeholder: String,
        style: FormTextItemStyle,
        presenter: ViewControllerPresenter?,
        localizationParameters: LocalizationParameters? = nil,
        configuration: FormPickerConfiguration,
        identifier: String? = nil
    ) {
        let preselectedValue = preselectedRegion?.toFormPickerElement()
        let selectableValues = selectableRegions.map { $0.toFormPickerElement() }
        
        super.init(
            preselectedValue: preselectedValue,
            selectableValues: selectableValues,
            placeholder: placeholder,
            style: style,
            presenter: presenter,
            configuration: configuration,
            localizationParameters: localizationParameters,
            identifier: identifier
        )
        
        self.validationFailureMessage = validationFailureMessage
    }
    
    package func updateValue(with region: Region?) {
        self.value = region?.toFormPickerElement()
    }
    
    override package func resetValue() {
        value = nil
    }
    
    override package func updateValidationFailureMessage() {
        // Nothing to update here
    }
    
    override package func updateFormattedValue() {
        formattedValue = value?.title
    }
}

// MARK: - Region to FormPickerElement

private extension Region {
    
    func toFormPickerElement() -> FormPickerElement {
        .init(
            identifier: identifier,
            icon: nil,
            title: name,
            subtitle: identifier
        )
    }
}
