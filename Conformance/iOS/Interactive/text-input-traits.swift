import SwiftUI

struct ContentView: View {
    @State private var email = ""
    @State private var zip = ""
    @State private var name = ""

    var body: some View {
        Form {
            TextField("Email", text: $email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
            TextField("ZIP", text: $zip)
                .keyboardType(.numberPad)
                .textContentType(.postalCode)
            TextField("Name", text: $name)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .onSubmit { print("submitted", name) }
            Text("\(email) \(zip) \(name)")
        }
    }
}
