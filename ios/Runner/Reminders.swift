import Flutter
import UIKit
import UserNotifications

/// Dart decides which days still need a reminder; this hands them to iOS.
final class Reminders: NSObject, UNUserNotificationCenterDelegate {
  private let center = UNUserNotificationCenter.current()

  func start() { center.delegate = self }

  func connect(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "rewind/reminders", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard let self else { return result(nil) }
        switch call.method {
        case "ask":
          self.center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async { result(ok) }
          }
        case "set":
          self.set(call.arguments as? [[Int]] ?? [])
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  private func set(_ days: [[Int]]) {
    center.removeAllPendingNotificationRequests()
    center.removeAllDeliveredNotifications()
    for d in days where d.count == 5 {
      let c = UNMutableNotificationContent()
      c.title = "Got a minute?"
      c.body = "Tell your tape about today."
      c.sound = .default
      // No time zone: 9 in the evening stays 9 when travelling.
      let when = DateComponents(year: d[0], month: d[1], day: d[2], hour: d[3], minute: d[4])
      center.add(
        UNNotificationRequest(
          identifier: "day/\(d[0])-\(d[1])-\(d[2])", content: c,
          trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void
  ) { done([.banner, .sound]) }
}
