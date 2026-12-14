// The notifier behind Make smaller. It shows one notification under the name "Make smaller",
// with its own icon. Without it, macOS shows the notes as coming from Script Editor.
//
// install.sh builds it on your Mac from this file. The Quick Action runs it like this:
//   open -g -n "Make smaller.app" --args <title> <message>
import AppKit
import UserNotifications

let args = CommandLine.arguments
let title = args.count > 1 ? args[1] : "Make smaller"
let message = args.count > 2 ? args[2] : ""

// The old way: Apple's script tool shows the note, under its own name and icon.
func showTheOldWay() {
  let script = Process()
  script.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
  script.arguments = ["-e", "on run argv", "-e", "display notification (item 2 of argv) with title (item 1 of argv)",
                      "-e", "end run", title, message]
  try? script.run()
  script.waitUntilExit()
}

final class Notifier: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ note: Notification) {
    let center = UNUserNotificationCenter.current()
    center.getNotificationSettings { settings in
      switch settings.authorizationStatus {
      case .denied:
        exit(0)  // notifications for Make smaller are turned off: respect that
      case .notDetermined:
        // First time: show this note the old way so it isn't lost, and ask macOS for permission.
        showTheOldWay()
        center.requestAuthorization(options: [.alert]) { _, _ in exit(0) }
      default:
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { error in
          if error != nil { showTheOldWay() }
          exit(0)
        }
      }
    }
  }
}

let app = NSApplication.shared
let notifier = Notifier()
app.delegate = notifier
app.setActivationPolicy(.accessory)  // no Dock icon
DispatchQueue.main.asyncAfter(deadline: .now() + 120) { exit(0) }  // never linger
app.run()
