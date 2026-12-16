# AdyenCardScanner

`AdyenCardScanner` reads the card number and expiry date from a credit or debit card with the device camera, so shoppers don't have to type them.

The card component in `AdyenCard` already includes the scanner. When scanning is available, the card number field shows a scan button, and the scanned details are filled in for the shopper. To hide the button, use `CardConfiguration.showCardScanner(false)`. See the [card component guide](../guides/v6/card.md#card-scanner).

Use this module directly only if you want to present the scanner in your own UI.

## Requirements

- iOS 16.0 or later
- Xcode 15.0 or later
- Swift 5.9 or later
- A device with a camera

## Set up camera permission

Add `NSCameraUsageDescription` to your app's `Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>We need access to your camera to scan your card.</string>
```

<img src="Images/plist-file-demo.png" width=800/>

`CardScanner.isAvailable` doesn't check this key, so add it before you show a scan button. Without it, `CardScanner.createCardScanner(localizationBundle:completion:)` stops with an assertion failure in debug builds. In release builds, iOS terminates the app when the scanner requests camera access.

## Present the scanner

1. Check `CardScanner.isAvailable`. It is `false` when the device has no camera.
2. Create the scanner view controller with `CardScanner.createCardScanner(localizationBundle:completion:)`. It returns `nil` when scanning is not available.
3. Present the view controller.
4. Handle the result in the completion closure, and dismiss the scanner yourself. The scanner keeps running until you dismiss it, so the completion closure can be called more than once. Handle the first result only.

```swift
import AdyenCardScanner
import UIKit

final class ScanCardViewController: UIViewController {

    private var hasHandledScanResult = false

    func presentCardScanner() {
        guard CardScanner.isAvailable else {
            // Card scanning is not available on this device. Hide your scan button.
            return
        }

        hasHandledScanResult = false
        let scanner = CardScanner.createCardScanner(localizationBundle: .main) { [weak self] result in
            guard let self, !self.hasHandledScanResult else { return }
            self.hasHandledScanResult = true
            self.dismiss(animated: true)

            switch result {
            case let .success(details):
                // Fill in your card form with `details.number` and `details.expirationDate`.
                break
            case .failure:
                // The scanner currently doesn't report failures.
                break
            }
        }

        if let scanner {
            present(scanner, animated: true)
        }
    }
}
```

`CardScanDetails` is a tuple of `number: String?` and `expirationDate: Date?`. Either value can be `nil` when the scanner could not read it.

The completion receives a `Result<CardScanDetails, Error>`. It currently only reports successful scans. Camera setup errors are not reported. If the shopper denied camera access earlier, the scanner shows an alert instead (see [Camera access](#camera-access)). If the shopper declines the camera permission prompt, the scanner is dismissed without calling the completion.

Never log or store the scanned card number.

## Camera access

The scanner asks for camera access the first time it opens. If the shopper denied access earlier, the scanner shows an alert with a button that opens the Settings app.

The alert texts are read from the `Localizable.strings` table of the bundle you pass as `localizationBundle`. Add these keys to that table:

| Key | Text in the SDK's English strings |
| --- | --- |
| `adyen.card.scanner.camera.access.denied.alert.title` | Allow camera access |
| `adyen.card.scanner.camera.access.denied.alert.message` | Access was previously denied. To scan cards, please grant access from Settings. |
| `adyen.card.scanner.camera.access.denied.alert.settingsButton.title` | Open Settings |
| `adyen.cancelButton` | Cancel |

## License

This repository is open source and available under the MIT license. For more information, see the LICENSE file.
