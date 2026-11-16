import SwiftUI

struct ContentView: View {
    @State private var isImporting = false
    var body: some View {
        Button("Import") { isImporting = true }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.plainText]) { _ in }
    }
}
