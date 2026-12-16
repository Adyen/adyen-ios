#!/bin/bash

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TWINT_XCFRAMEWORK_SOURCE_PATH="$PROJECT_ROOT/XCFramework/Dynamic/TwintSDK.xcframework"


# Since Docc doesn't support generating a single set of documentation
# for multiple modules, we create a temporary Swift package project.
# Swift package manager turns the different modules into a single module, which
# can then be processed by Docc.

TEMP_PROJECT_FOLDER=TempProject
TEMP_PROJECT_PATH="$TEMP_PROJECT_FOLDER/Adyen" # Quoted for safety
FRAMEWORK_NAME=Adyen
DOCS_ROOT=docs
FINAL_DOCC_ARCHIVE_PATH="$DOCS_ROOT/docc_archive" # Quoted for safety

rm -rf "$TEMP_PROJECT_FOLDER"

rm -rf "$DOCS_ROOT"

mkdir -p "$DOCS_ROOT"

mkdir -p "$TEMP_PROJECT_FOLDER" "$TEMP_PROJECT_PATH" "$FINAL_DOCC_ARCHIVE_PATH"

cd "$TEMP_PROJECT_PATH"
 
# Create a new Swift Package.
swift package init

cd ../../ # Go back to the main project root (where the DoccGenerator.sh script is)

# --- NEW: Copy TwintSDK.xcframework into the temp project's structure ---
TWINT_XCFRAMEWORK_DEST_DIR="$TEMP_PROJECT_PATH/XCFramework/Dynamic"
mkdir -p "$TWINT_XCFRAMEWORK_DEST_DIR"
cp -a "$TWINT_XCFRAMEWORK_SOURCE_PATH" "$TWINT_XCFRAMEWORK_DEST_DIR/"
# --- END NEW ---

rsync -r Adyen "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenActions "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenComponents "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenEncryption "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenCard "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenDropIn "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenSession "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenWeChatPay "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenSwiftUI "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenCashAppPay "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenTwint "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenUI "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenCheckout "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"
rsync -r AdyenCardScanner "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME"

# All modules are compiled as the single module "Adyen", so imports of the other SDK modules
# and references qualified with their module names can't be resolved and are removed.
# Code behind `#if canImport(<SDK module>)` is kept, as in a build of the real modules.
SDK_MODULES="AdyenActions|AdyenCard|AdyenCardScanner|AdyenCashAppPay|AdyenCheckout|AdyenComponents|AdyenDropIn|AdyenEncryption|AdyenSession|AdyenSwiftUI|AdyenTwint|AdyenUI|AdyenWeChatPay"
find "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME" -name '*.swift' -exec sed -i '' -E \
    -e "/^[[:space:]]*(@[^[:space:]]+[[:space:]]+)*import[[:space:]]+((struct|class|enum|protocol|func|var|let|typealias)[[:space:]]+)?($SDK_MODULES)(\..*)?[[:space:]]*$/d" \
    -e "s/([^[:alnum:]_.]|^)($SDK_MODULES)\.([A-Z])/\1\3/g" \
    -e "s/canImport\(($SDK_MODULES)\)/true/g" \
    {} +

# Copy the Adyen.docc folder to the temp package source folder
cp -a "$FRAMEWORK_NAME.docc" "$TEMP_PROJECT_PATH/Sources/$FRAMEWORK_NAME/$FRAMEWORK_NAME.docc"

# Go back to Temp project root (which is where the Package.swift will be written)
cd "$TEMP_PROJECT_PATH"

echo "// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: \"Adyen\",
    defaultLocalization: \"en-us\",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: \"Adyen\",
            targets: [\"Adyen\"]
        )
    ],
    dependencies: [
        .package(
            name: \"Adyen3DS2\",
            url: \"https://github.com/Adyen/adyen-3ds2-ios\",
            .exact(Version(2, 4, 4))
        ),
        .package(
            name: \"AdyenNetworking\",
            url: \"https://github.com/Adyen/adyen-networking-ios\",
            .exact(Version(3, 1, 0))
        ),
        .package(
            name: \"AdyenWeChatPayInternal\",
            url: \"https://github.com/Adyen/adyen-wechatpay-ios\",
            .exact(Version(2, 2, 0))
        ),
        .package(
            name: \"PayKit\",
            url: \"https://github.com/cashapp/cash-app-pay-ios-sdk\",
            .exact(Version(0, 6, 2))
        )
    ],
    targets: [
        .binaryTarget(
            name: \"TwintSDK\",
            path: \"XCFramework/Dynamic/TwintSDK.xcframework\"
        ),
        .target(
            name: \"Adyen\",
            dependencies: [
                .product(name: \"AdyenNetworking\", package: \"AdyenNetworking\"),
                .product(name: \"Adyen3DS2\", package: \"Adyen3DS2\"),
                .product(name: \"AdyenWeChatPayInternal\", package: \"AdyenWeChatPayInternal\"),
                .product(name: \"PayKit\", package: \"PayKit\"),
                .product(name: \"PayKitUI\", package: \"PayKit\"),
                \"TwintSDK\"
            ],
            exclude: [
                \"Adyen/Info.plist\",
                \"AdyenActions/Info.plist\",
                \"AdyenComponents/Info.plist\",
                \"AdyenDropIn/Info.plist\",
                \"AdyenEncryption/Info.plist\",
                \"AdyenSwiftUI/Info.plist\",
                \"AdyenWeChatPay/Info.plist\",
                \"AdyenCashAppPay/AdyenCashAppPay.docc\",
                \"AdyenCard/Info.plist\",
                \"AdyenTwint/AdyenTwint.docc\",
                \"AdyenUI/Info.plist\",
                \"AdyenUI/AdyenUI.docc\",
                \"AdyenCheckout/Info.plist\",
                \"AdyenCheckout/AdyenCheckout.docc\",
                \"AdyenCheckout/AdyenCheckout.h\",
                \"AdyenCardScanner/Info.plist\",
                \"AdyenCardScanner/README.md\",
                \"AdyenCardScanner/Images\"
            ]
        ),
    ]
)
" > Package.swift

rm -rf Tests

swift package update

DERIVED_DATA_PATH=.build

PROJECT_NAME='Adyen'
DESTINATION='generic/platform=iOS'

# PIF SMP fix
swift package dump-pif > /dev/null || true
xcodebuild clean -scheme "$PROJECT_NAME" -destination "$DESTINATION" -skipPackagePluginValidation > /dev/null || true

# Generate the docc archive.
xcodebuild docbuild \
 -scheme "$PROJECT_NAME" \
 -destination "$DESTINATION" \
 -configuration Release \
 -derivedDataPath "$DERIVED_DATA_PATH" \
 -skipPackagePluginValidation

# Go back to original project root
cd ../../

# Delete old DocC archive
rm -rf "$FINAL_DOCC_ARCHIVE_PATH/$FRAMEWORK_NAME.doccarchive"

# Move the new DocC archive to the its final place
mv "$TEMP_PROJECT_PATH/$DERIVED_DATA_PATH/Build/Products/Release-iphoneos/$FRAMEWORK_NAME.doccarchive" "$FINAL_DOCC_ARCHIVE_PATH/$FRAMEWORK_NAME.doccarchive"

# Generate the DocC html pages
"$(xcrun --find docc)" process-archive \
transform-for-static-hosting "$FINAL_DOCC_ARCHIVE_PATH/$FRAMEWORK_NAME.doccarchive" \
--output-path "$DOCS_ROOT/html" \
--hosting-base-path "/adyen-ios/$LATEST_VERSION"

# Clean up.
rm -rf "$TEMP_PROJECT_FOLDER"

REDIRECT_FOLDER="$DOCS_ROOT/redirect"

mkdir -p "$REDIRECT_FOLDER"

cd "$REDIRECT_FOLDER"

echo "<head>
  <meta http-equiv=\"Refresh\" content=\"0; url='/adyen-ios/$LATEST_VERSION/documentation/adyen'\" />
</head>" > index.html
