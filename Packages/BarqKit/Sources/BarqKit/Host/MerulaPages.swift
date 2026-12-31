import Foundation

/// The pages on Mustafa's website, https://mnapp.pages.dev, which holds all his apps. This is the only place in the app where their
/// addresses are written: Merula's settings and Barq's settings both read them here. The App Store has them in `store/listing.json`.
public enum MerulaPages {
    public static let home = page("merula")
    public static let support = page("merula/support")
    public static let privacy = page("merula/privacy")

    /// The site speaks English and Arabic.
    static func page(_ path: String, language: String? = Bundle.main.preferredLocalizations.first) -> URL {
        URL(string: "https://mnapp.pages.dev/" + (language?.hasPrefix("ar") == true ? "ar/" : "") + path)!
    }
}
