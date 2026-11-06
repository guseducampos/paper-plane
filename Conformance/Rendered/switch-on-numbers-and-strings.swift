import SwiftUI

struct Size: View {
    let count: Int

    var body: some View {
        switch count {
        case 0:
            Text("None")
        case 1...3, 10:
            Text("Few \(count)")
        default:
            Text("Many")
        }
    }
}

struct Greeting: View {
    let language: String

    var body: some View {
        switch language {
        case "es": Text("Hola")
        case "pt", "gl": Text("Olá")
        default: Text("Hello")
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Size(count: 0)
            Size(count: 2)
            Size(count: 10)
            Size(count: 40)
            Greeting(language: "es")
            Greeting(language: "gl")
            Greeting(language: "fr")
        }
        .padding()
    }
}
