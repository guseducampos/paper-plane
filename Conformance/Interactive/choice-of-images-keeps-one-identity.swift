import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        VStack {
            (isOn ? Image(systemName: "star.fill") : Image(systemName: "star"))
                .onAppear {
                    print("appear")
                }
                .onDisappear {
                    print("disappear")
                }
            (isOn ? Text("On").bold() : Text("Off"))
                .onAppear {
                    print("text appear")
                }
            Button("Toggle") {
                isOn.toggle()
                print("isOn", isOn)
            }
        }
    }
}
