import AppKit
import SenXiCore

@main
enum SenXiMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = SenXiAppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}
