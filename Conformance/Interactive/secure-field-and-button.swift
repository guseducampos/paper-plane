import SwiftUI

struct ContentView: View {
    @State private var password = ""
    @State private var submitted = ""

    var body: some View {
        VStack {
            SecureField("Password", text: $password)
            Button("Submit") {
                submitted = password
                password = ""
                print("submitted", submitted)
            }
            if submitted.isEmpty {
                Text("Nothing submitted")
            } else {
                Text("Submitted \(submitted)")
            }
        }
        .frame(width: 240)
    }
}
