import SwiftUI

struct ContentView: View {
    @State private var isOn = true
    @State private var name = ""
    @State private var amount = 2
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("greeting")
                Text("count \(3)")
                Text("**bold** greeting")
                Text("label \(Text("greeting"))")
                Text("greeting", tableName: "Localizable")
                Button("greeting") {}
                Label("greeting", image: "logo")
                Label("greeting", systemImage: "star")
                Toggle("greeting", isOn: $isOn)
                TextField("greeting", text: $name)
                Stepper("greeting", value: $amount)
                Image("logo")
                Color("brand").frame(width: 40, height: 10)
                HStack(spacing: 0) {
                    Text("greeting").fixedSize()
                    GeometryReader { proxy in
                        Color.clear.onAppear { print("rest of the row", proxy.size.width) }
                    }
                }
                .frame(width: 300, height: 20)
                ScrollView {
                    LazyVStack(alignment: .leading) {
                        ForEach(0..<30, id: \.self) { row in
                            Text("greeting").onAppear { print("row", row) }
                        }
                    }
                }
                .frame(height: 100)
            }
            .frame(width: 320)
            .navigationTitle("greeting")
        }
    }
}
