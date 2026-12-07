//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import SwiftUI
import UIKit

/// The theme selection screen.
///
/// Lists the available themes and, when Custom is selected, shows a color picker for each theme color below the list.
/// Colors are copied using this screen's light or dark mode, so they match what is on screen.
internal struct ThemeSettingsView: View {
    @ObservedObject internal var viewModel: ConfigurationViewModel

    @Environment(\.colorScheme) private var colorScheme

    private var traitCollection: UITraitCollection {
        UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
    }

    internal var body: some View {
        Form {
            Section {
                Picker("Theme", selection: themeSelection) {
                    ForEach(ExampleAppTheme.allCases, id: \.self) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            if viewModel.selectedTheme == .custom {
                Section("Custom Colors") {
                    ForEach(CustomThemeColors.Token.allCases) { token in
                        ColorPicker(
                            token.rawValue,
                            selection: customColorBinding(for: token),
                            supportsOpacity: true
                        )
                    }
                }
            }
        }
        .navigationBarTitle("Theme", displayMode: .inline)
    }

    private var themeSelection: Binding<ExampleAppTheme> {
        Binding(
            get: { viewModel.selectedTheme },
            set: { viewModel.selectTheme($0, traitCollection: traitCollection) }
        )
    }

    private var customColors: CustomThemeColors {
        viewModel.customThemeColors ?? CustomThemeColors(colors: .default, traitCollection: traitCollection)
    }

    private func customColorBinding(for token: CustomThemeColors.Token) -> Binding<Color> {
        Binding(
            get: { Color(customColors[keyPath: token.keyPath].uiColor) },
            set: { newColor in
                var colors = customColors
                colors[keyPath: token.keyPath] = DemoColor(UIColor(newColor), traitCollection: traitCollection)
                viewModel.customThemeColors = colors
            }
        )
    }
}
