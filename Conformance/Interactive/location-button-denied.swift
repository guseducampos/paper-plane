import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var message = "Tap to locate"
    @State private var attempts = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(message)
            Text("Attempts \(attempts)")
            Button("Locate") {
                Task {
                    attempts += 1
                    do {
                        let fix = try await Location.current()
                        message = "Located \(fix.horizontalAccuracy)"
                    } catch let error as Location.Failure {
                        message = error.localizedDescription
                        print(error, attempts)
                    } catch {
                        message = "Something else"
                    }
                }
            }
        }
        .padding()
    }
}
