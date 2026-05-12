import UIKit

extension Notification.Name {
    static let pocMapboxHelperDidReceiveURL = Notification.Name("PocMapboxHelperDidReceiveURL")
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    static private(set) var lastOpenedURL: URL?
    static private(set) var openCount = 0

    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UINavigationController(rootViewController: PocMapboxHelperViewController())
        window.makeKeyAndVisible()
        self.window = window
        return true
    }

    func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        Self.lastOpenedURL = url
        Self.openCount += 1
        NotificationCenter.default.post(name: .pocMapboxHelperDidReceiveURL, object: url)
        return true
    }
}
