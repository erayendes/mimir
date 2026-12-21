import XCTest
@testable import Mimir

/// UserNotifications calls `add`'s completion handler on its own queue. A handler that inherits
/// the app delegate's main-actor isolation traps there under Swift 6 (3.3.1 crashed this way).
final class NotificationHandlerTests: XCTestCase {
    func testAddedHandlerRunsOffTheMainThread() async {
        let handler = await AppDelegate.notificationAdded([:])
        await withCheckedContinuation { done in
            DispatchQueue.global().async {
                handler(NSError(domain: "test", code: 1))  // an error skips telemetry
                done.resume()
            }
        }
    }
}
