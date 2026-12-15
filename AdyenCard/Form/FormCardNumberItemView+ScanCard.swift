//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenUI
@_spi(AdyenInternal) import class AdyenUI.FormTextItemView
import Foundation
import UIKit

extension FormCardNumberItemView {
    private enum Constants {
        static let height: CGFloat = 44
        static let buttonSpacing: CGFloat = 10
        static let glassButtonBottomSpacing: CGFloat = 8
        static let glassButtonHorizontalMargin: CGFloat = 16
    }

    /// Re-resolves the scan button's background color.
    ///
    /// The accessory view is hosted in the system's keyboard window, which doesn't reliably resolve dynamic
    /// colors (e.g. `.systemBackground`) against the presenting view's trait collection, so this should be
    /// called with an already-resolved color while `self` is mounted in the real window (e.g. `textFieldDidBeginEditing`).
    ///
    /// From iOS 26 the scan button is a glass capsule without a solid background, so this does nothing.
    internal func updateCardScanAccessoryViewBackgroundColor(_ backgroundColor: UIColor) {
        #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                return
            }
        #endif
        let scanButton = textField.inputAccessoryView?.subviews.first(where: { $0 is UIButton })
        scanButton?.backgroundColor = backgroundColor
    }

    internal func makeCardScanAccessoryView(title: String, backgroundColor: UIColor, _ selector: Selector) -> UIView {
        let accessoryView = UIView(frame: .zero)
        accessoryView.translatesAutoresizingMaskIntoConstraints = false

        #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                let scanButton = makeGlassScanButton(title: title, selector: selector)
                accessoryView.addSubview(scanButton)
                NSLayoutConstraint.activate([
                    accessoryView.heightAnchor.constraint(equalToConstant: Constants.height + Constants.glassButtonBottomSpacing),
                    scanButton.topAnchor.constraint(equalTo: accessoryView.topAnchor),
                    scanButton.heightAnchor.constraint(equalToConstant: Constants.height),
                    scanButton.leadingAnchor.constraint(
                        equalTo: accessoryView.safeAreaLayoutGuide.leadingAnchor,
                        constant: Constants.glassButtonHorizontalMargin
                    ),
                    scanButton.trailingAnchor.constraint(
                        equalTo: accessoryView.safeAreaLayoutGuide.trailingAnchor,
                        constant: -Constants.glassButtonHorizontalMargin
                    )
                ])
                return accessoryView
            }
        #endif

        accessoryView.heightAnchor.constraint(equalToConstant: Constants.height).isActive = true

        let scanButton = makeScanButton(title: title, backgroundColor: backgroundColor, selector: selector)
        accessoryView.addSubview(scanButton)
        scanButton.adyen.anchor(inside: accessoryView)

        return accessoryView
    }

    private func makeScanButton(title: String, backgroundColor: UIColor, selector: Selector) -> UIButton {
        let scanButton = UIButton(type: .system)
        scanButton.translatesAutoresizingMaskIntoConstraints = false
        scanButton.setTitle(title, for: .normal)
        scanButton.tintColor = theme.colors.highlight
        scanButton.backgroundColor = backgroundColor

        scanButton.setImage(.adyenCamera, for: .normal)
        
        scanButton.imageView?.contentMode = .scaleAspectFit
        scanButton.contentHorizontalAlignment = .center

        let spacing = Constants.buttonSpacing
        scanButton.imageEdgeInsets = UIEdgeInsets(top: 0, left: -spacing / 2, bottom: 0, right: spacing / 2)
        scanButton.titleEdgeInsets = UIEdgeInsets(top: 0, left: spacing / 2, bottom: 0, right: -spacing / 2)
        scanButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: spacing, bottom: 0, right: spacing)

        scanButton.addTarget(self, action: selector, for: .touchUpInside)
        return scanButton
    }

    #if compiler(>=6.2)
        @available(iOS 26.0, *)
        private func makeGlassScanButton(title: String, selector: Selector) -> UIButton {
            let tintColor = theme.colors.highlight
            var configuration = UIButton.Configuration.glass()
            configuration.title = title
            configuration.image = UIImage.adyenCamera?.withTintColor(tintColor, renderingMode: .alwaysOriginal)
            configuration.imagePadding = Constants.buttonSpacing
            configuration.baseForegroundColor = tintColor
            configuration.cornerStyle = .capsule
            configuration.titleLineBreakMode = .byTruncatingTail

            let scanButton = UIButton(configuration: configuration)
            scanButton.maximumContentSizeCategory = .accessibilityLarge
            scanButton.translatesAutoresizingMaskIntoConstraints = false
            scanButton.addTarget(self, action: selector, for: .touchUpInside)
            return scanButton
        }
    #endif
}
