import Foundation

/// The two legal pages the footer opens. The addresses are placeholders: the app has no real Terms of
/// Use or Privacy Policy, and the README says so.
enum LegalLink: String, Identifiable {
    case terms
    case privacy

    var id: Self { self }

    var url: URL {
        switch self {
        case .terms: URL(string: "https://example.com/terms")!
        case .privacy: URL(string: "https://example.com/privacy")!
        }
    }
}
