import SwiftUI

/// The colours Barq wears inside Merula. Barq itself is black and white; `scripts/barq/port.py` points its few colours here.
public struct BarqLook: Sendable {
    /// Merula sets this once, while it starts.
    nonisolated(unsafe) public static var current = BarqLook(page: Color(uiColor: .systemBackground), card: Color(uiColor: .secondarySystemBackground),
                                                             line: Color(uiColor: .separator), ink: .primary, muted: .secondary,
                                                             night: .black, spark: .yellow, onSpark: .black)

    let page: Color, card: Color, line: Color, ink: Color, muted: Color
    /// Behind the lightning, in light mode too.
    let night: Color
    /// The lightning, how far a transfer is, and the one button to press next.
    let spark: Color
    let onSpark: Color
    private let day: Stage, dark: Stage

    /// What the graphics chip draws the travelling picture with.
    typealias Stage = (page: SIMD4<Float>, dots: SIMD4<Float>)

    public init(page: Color, card: Color, line: Color, ink: Color, muted: Color, night: Color, spark: Color, onSpark: Color) {
        (self.page, self.card, self.line, self.ink, self.muted) = (page, card, line, ink, muted)
        (self.night, self.spark, self.onSpark) = (night, spark, onSpark)
        // On ivory the picture is printed in ink. In the dark it is made of light.
        day = (Self.numbers(page, .light), Self.numbers(ink, .light))
        dark = (Self.numbers(page, .dark), Self.numbers(spark, .dark))
    }

    func stage(dark isDark: Bool) -> Stage { isDark ? dark : day }

    private static func numbers(_ color: Color, _ style: UIUserInterfaceStyle) -> SIMD4<Float> {
        var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 1)
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return SIMD4(Float(red), Float(green), Float(blue), 1)
    }
}
