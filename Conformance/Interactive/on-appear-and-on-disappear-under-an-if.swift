import SwiftUI

struct ContentView: View {
    @State private var showsDetail = false
    @State private var events: [String] = []

    var body: some View {
        VStack(spacing: 8) {
            if showsDetail {
                Text("Detail")
                    .onAppear {
                        events.append("detail+")
                        print("detail appeared")
                    }
                    .onDisappear {
                        events.append("detail-")
                        print("detail disappeared")
                    }
            } else {
                Text("Summary")
                    .onAppear {
                        events.append("summary+")
                        print("summary appeared")
                    }
                    .onDisappear {
                        events.append("summary-")
                        print("summary disappeared")
                    }
            }
            Text(events.joined(separator: " "))
            Button("Toggle") { showsDetail.toggle() }
        }
        .padding()
        .onAppear { print("stack appeared") }
    }
}
