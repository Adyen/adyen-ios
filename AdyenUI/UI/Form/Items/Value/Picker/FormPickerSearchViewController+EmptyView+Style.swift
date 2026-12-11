//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import UIKit

extension FormPickerSearchViewController.EmptyView {
    
    package struct Style: ViewStyle {
        
        package var title: TextStyle = .init(
            font: .preferredFont(forTextStyle: .headline),
            color: .Adyen.componentLabel
        )
        package var subtitle: TextStyle = .init(
            font: .preferredFont(forTextStyle: .subheadline),
            color: .Adyen.componentSecondaryLabel
        )
        package var backgroundColor: UIColor = .clear
        
        package init() {}
    }
}
