import SwiftUI

struct ContentView: View {
    @State private var isExporting = false
    var body: some View {
        Button("Export") { isExporting = true }
            .fileExporter(isPresented: $isExporting, item: "text", contentTypes: [.plainText]) { _ in }
    }
}
