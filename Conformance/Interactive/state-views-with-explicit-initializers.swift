import SwiftUI

struct Counter: View {
    let title: String
    let step: Int
    @State private var count = 0

    init(title: String, step: Int = 1) {
        self.title = title
        self.step = step
    }

    var body: some View {
        Button("\(title) \(count)") {
            count += step
            print(title, count)
        }
    }
}

struct FlagRow: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title.uppercased()
        self._isOn = isOn
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
    }
}

struct ContentView: View {
    @State private var flag = false
    @State private var renames = 0

    var body: some View {
        VStack {
            Counter(title: "A\(renames)")
            Counter(title: "B", step: 5)
            FlagRow("flag", isOn: $flag)
            Text(flag ? "on" : "off")
            Button("Rename") {
                renames += 1
                print("renamed", renames)
            }
        }
        .onChange(of: flag) { _, newValue in
            print("flag", newValue)
        }
    }
}
