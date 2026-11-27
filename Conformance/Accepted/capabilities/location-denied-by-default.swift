import SwiftUI
import Capabilities

func describe(_ error: Error) -> String {
    guard let failure = error as? Location.Failure else { return "other" }
    switch failure {
    case Location.Failure.denied:
        return "denied case"
    case Location.Failure.unavailable:
        return "unavailable case"
    }
}

do {
    let fix = try await Location.current()
    print("located", fix.coordinate.latitude)
} catch Location.Failure.denied {
    print("caught denied")
} catch {
    print("other error")
}

do {
    _ = try await Location.current()
} catch let error as Location.Failure {
    print(error)
    print(error.localizedDescription)
    print(error.errorDescription ?? "no description")
    print(error == .denied, error != .unavailable)
    switch error {
    case .denied: print("switch denied")
    case .unavailable: print("switch unavailable")
    }
}

do {
    _ = try await Location.current()
} catch {
    print(error)
    print(error.localizedDescription)
    print(error is Location.Failure, (error as? Location.Failure) == .denied)
    print(describe(error))
}

let fix = try? await Location.current()
print(fix == nil)

let failures: Set<Location.Failure> = [.denied, .unavailable, .denied]
print(failures.count, failures.contains(.denied))
let failure: Location.Failure = .unavailable
print(failure.localizedDescription)
print(Location.Failure.denied.localizedDescription)
