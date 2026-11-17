import SwiftUI

struct ContentView: View {
    @State private var showsSheet = false
    @State private var showsPopover = false
    @State private var showsCover = false
    @State private var showsAlert = false
    let site = URL(string: "https://example.com/root")!

    var body: some View {
        NavigationStack {
            List {
                Link("Root link", destination: site)
                Button("Open sheet") { showsSheet = true }
                Button("Open popover") { showsPopover = true }
                Button("Open cover") { showsCover = true }
                Button("Open alert") { showsAlert = true }
                NavigationLink("Push") {
                    VStack(spacing: 16) {
                        Link("Pushed link", destination: URL(string: "https://example.com/pushed")!)
                    }
                }
                Menu("Menu") {
                    Link("Menu link", destination: URL(string: "https://example.com/menu")!)
                }
                Text("Context")
                    .contextMenu {
                        Link("Context link", destination: URL(string: "https://example.com/context")!)
                    }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Link("Bar link", destination: URL(string: "https://example.com/toolbar")!)
                }
            }
            .sheet(isPresented: $showsSheet) {
                VStack(spacing: 16) {
                    Link("Sheet link", destination: URL(string: "https://example.com/sheet")!)
                    Button("Close sheet") { showsSheet = false }
                }
            }
            .popover(isPresented: $showsPopover) {
                VStack(spacing: 16) {
                    Link("Popover link", destination: URL(string: "https://example.com/popover")!)
                    Button("Close popover") { showsPopover = false }
                }
            }
            .fullScreenCover(isPresented: $showsCover) {
                VStack(spacing: 16) {
                    Link("Cover link", destination: URL(string: "https://example.com/cover")!)
                    Button("Close cover") { showsCover = false }
                }
            }
            .alert("Alert", isPresented: $showsAlert) {
                Button("Cancel", role: .cancel) { }
            } message: {
            }
        }
    }
}
