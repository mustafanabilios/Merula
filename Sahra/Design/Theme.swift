import SwiftUI
import UIKit

/// The look of Sahra. "Sahra" is an evening spent together, so the app is a dark room lit by the film
/// and one lamp: neutral night surfaces, a single lamplight accent, and colour that comes from the artwork.
enum Theme {
    enum Colors {
        /// The room.
        static let background = adaptive(light: 0xF3F3F1, dark: 0x0D0F13)
        /// Grouped areas on the background.
        static let secondaryBackground = adaptive(light: 0xE9E9E6, dark: 0x14171D)
        /// Things that sit above the surface: cards, the mini player.
        static let elevated = adaptive(light: 0xFFFFFF, dark: 0x1C2028)
        static let hairline = adaptive(light: 0x1A1D24, dark: 0xF1EFEA, lightAlpha: 0.10, darkAlpha: 0.10)
        static let primaryText = adaptive(light: 0x16181D, dark: 0xF1EFEA)
        static let secondaryText = adaptive(light: 0x5D616B, dark: 0xA0A4AE)
        /// Lamplight. Used for the one thing to do next, and for progress.
        static let accent = adaptive(light: 0x9A5A06, dark: 0xF6B663)
        /// Text and icons on top of the accent.
        static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x1D1405)
        static let progress = adaptive(light: 0xB86E0C, dark: 0xF6B663)
        static let success = adaptive(light: 0x2C7A4B, dark: 0x7CCB97)
        static let warning = adaptive(light: 0x8F6400, dark: 0xE9CB6A)
        static let error = adaptive(light: 0xB3362B, dark: 0xF28B7D)
        /// Behind missing artwork.
        static let artwork = adaptive(light: 0xDCDCD8, dark: 0x232832)

        private static func adaptive(light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) -> Color {
            let day = UIColor(hex: light, alpha: lightAlpha), night = UIColor(hex: dark, alpha: darkAlpha)
            // The system resolves dynamic colours on any thread.
            return Color(uiColor: UIColor { @Sendable traits in traits.userInterfaceStyle == .dark ? night : day })
        }
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 20
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let thumbnail: CGFloat = 12
        static let card: CGFloat = 22
        static let panel: CGFloat = 28
    }

    /// Text styles. All of them follow Dynamic Type.
    enum Fonts {
        static let hero = Font.system(.title, weight: .bold)
        static let section = Font.system(.title3, weight: .semibold)
        static let itemTitle = Font.system(.subheadline, weight: .medium)
        static let detail = Font.system(.footnote)
        static let time = Font.system(.footnote, weight: .medium).monospacedDigit()
    }
}

extension UIColor {
    nonisolated convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// Movement in three speeds. Each has a still version for Reduce Motion.
enum Motion {
    /// Feedback under the finger.
    static let quick = Animation.spring(duration: 0.22, bounce: 0.1)
    /// Panels, layout changes.
    static let standard = Animation.spring(duration: 0.38, bounce: 0.12)
    /// Entering and leaving the player.
    static let scene = Animation.spring(duration: 0.5, bounce: 0.06)
    static let fade = Animation.easeOut(duration: 0.2)
}

/// Buttons and cards that answer a press by settling slightly.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View { Pressed(configuration: configuration, scale: scale) }

    private struct Pressed: View {
        let configuration: Configuration
        let scale: CGFloat
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
                .opacity(configuration.isPressed ? 0.85 : 1)
                .animation(Motion.quick, value: configuration.isPressed)
        }
    }
}

extension View {
    /// Floating controls: Liquid Glass where the system has it, a thin material before that.
    @ViewBuilder
    func floatingSurface(in shape: some InsettableShape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.ultraThinMaterial, in: shape).overlay(shape.strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
        }
    }

    /// Controls over video. Always dark, so they stay readable on any picture.
    @ViewBuilder
    func videoSurface(in shape: some InsettableShape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.tint(.black.opacity(0.35)), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape).overlay(shape.strokeBorder(.white.opacity(0.10), lineWidth: 0.5))
        }
    }

    func screenBackground() -> some View { background(Theme.Colors.background.ignoresSafeArea()) }
}
