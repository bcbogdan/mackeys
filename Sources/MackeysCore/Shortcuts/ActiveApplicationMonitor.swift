import AppKit
import Combine

@MainActor
public final class ActiveApplicationMonitor: NSObject, ObservableObject {
    @Published public private(set) var activeBundleID: String?

    public override init() {
        activeBundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        super.init()

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(applicationDidActivate(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }

    deinit {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    @objc private func applicationDidActivate(_ notification: Notification) {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            activeBundleID = nil
            return
        }

        activeBundleID = application.bundleIdentifier
    }
}
