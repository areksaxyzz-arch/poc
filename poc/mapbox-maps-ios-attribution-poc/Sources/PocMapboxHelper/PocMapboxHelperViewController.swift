import UIKit

final class PocMapboxHelperViewController: UIViewController {
    private let detailTextView = UITextView()

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "pocmapbox:// helper"
        view.backgroundColor = .systemBackground

        detailTextView.translatesAutoresizingMaskIntoConstraints = false
        detailTextView.isEditable = false
        detailTextView.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
        detailTextView.backgroundColor = .clear
        detailTextView.isAccessibilityElement = true
        detailTextView.accessibilityIdentifier = "helper-detail"
        view.addSubview(detailTextView)

        NSLayoutConstraint.activate([
            detailTextView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            detailTextView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            detailTextView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            detailTextView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleURLNotification(_:)),
            name: .pocMapboxHelperDidReceiveURL,
            object: nil
        )

        renderCurrentState()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc
    private func handleURLNotification(_ notification: Notification) {
        renderCurrentState()
    }

    private func renderCurrentState() {
        let urlString = AppDelegate.lastOpenedURL?.absoluteString ?? "<no URL received yet>"
        let openCount = AppDelegate.openCount

        detailTextView.text = """
        If this app opens immediately after tapping the attribution item in AttributionRemotePoC, the iOS SDK followed a non-http(s) attribution URL.

        Open count: \(openCount)
        Last opened URL:
        \(urlString)
        """
        detailTextView.accessibilityValue = detailTextView.text
    }
}
