import SafariServices
import SwiftUI

/// Shows a web page inside the app, with Safari's own Done button, instead of sending the user out
/// to Safari.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
