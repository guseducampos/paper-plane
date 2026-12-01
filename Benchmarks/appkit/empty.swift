import AppKit

@MainActor
func makeContentView() -> NSView {
    let root = PerfContainer()
    perfFixSize(root, width: 360, height: 600)
    return root
}
