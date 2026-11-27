import SwiftUI
import Capabilities

for attempt in 1...2 {
    do {
        let fix = try await Location.current()
        print(attempt, fix.horizontalAccuracy)
    } catch Location.Failure.unavailable {
        print(attempt, "unavailable")
    } catch {
        print(attempt, error.localizedDescription)
    }
}

var message = "waiting"
do {
    let fix = try await Location.current()
    message = "fix \(fix.horizontalAccuracy)"
} catch let error as Location.Failure where error == .unavailable {
    message = error.localizedDescription
} catch {
    message = "other"
}
print(message)
