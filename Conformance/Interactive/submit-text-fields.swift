import SwiftUI

struct ContentView: View {
    @State private var draft = ""
    @State private var messages: [String] = []
    @State private var name = ""
    @State private var greeting = "No name yet"

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(messages, id: \.self) { message in
                Text(message)
            }
            TextField("Message", text: $draft)
                .onSubmit(send)
                .frame(width: 200)
            TextField("Name", text: $name)
                .onSubmit {
                    greeting = "Hello, \(name)"
                    print("submitted", name)
                }
                .frame(width: 200)
            Text(greeting)
            Text("Draft: \(draft)")
        }
        .padding()
    }

    func send() {
        print("sent", draft)
        messages.append(draft)
        draft = ""
    }
}
