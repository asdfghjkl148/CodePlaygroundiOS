import SwiftUI

@main
struct CodePlaygroundApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                // iPad 上分屏时自适应，iPhone 上正好占满
                .edgesIgnoringSafeArea([])
        }
    }
}

// MARK: - 屏幕方向控制
/// iPhone：竖屏 + 左右横屏；iPad：四个方向全支持
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return .all
        } else {
            return [.portrait, .landscapeLeft, .landscapeRight]
        }
    }
}
