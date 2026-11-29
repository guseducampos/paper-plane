import SwiftUI

func say(_ text: String) {
    FileHandle.standardOutput.write(Data((text + "\n").utf8))
}

@MainActor final class Frames {
    static let shared = Frames()
    var text: [Int: CGRect] = [:]
    var row: [Int: CGRect] = [:]
    var bodies = 0
}

struct Reader: View {
    let store: @MainActor (CGRect) -> Void
    var body: some View {
        GeometryReader { g in
            Color.clear
                .onAppear { store(g.frame(in: .global)) }
                .onChange(of: g.frame(in: .global)) { _, new in store(new) }
        }
    }
}

struct TallRow: View {
    let number: Int
    var body: some View {
        let _ = Frames.shared.bodies += 1
        Text("Row \(number)")
            .background(Reader { Frames.shared.text[number] = $0 })
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 24 + CGFloat(number % 4) * 16)
            .background(number % 2 == 0 ? Color.gray.opacity(0.2) : Color.clear)
            .background(Reader { Frames.shared.row[number] = $0 })
    }
}

final class Lease: ObservableObject {}

struct Recorder: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(proposal) ?? .zero
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? {
        subviews.first?.dimensions(in: proposal)[explicit: guide]
    }
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? {
        subviews.first?.dimensions(in: proposal)[explicit: guide]
    }
    func spacing(subviews: Subviews, cache: inout ()) -> ViewSpacing {
        subviews.first?.spacing ?? ViewSpacing()
    }
}

struct Plain: View {
    let number: Int
    var body: some View { TallRow(number: number) }
}

struct Leased: View {
    let number: Int
    let layout: Bool
    let erased: Bool
    @StateObject private var lease = Lease()
    var body: some View {
        if layout {
            Recorder {
                if erased { AnyView(TallRow(number: number)) } else { TallRow(number: number) }
            }
        } else {
            TallRow(number: number)
        }
    }
}

struct Rows<Row: View>: View {
    let row: (Int) -> Row
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<4000, id: \.self) { number in row(number) }
                }
            }
            .frame(width: 300, height: 220)
            .task {
                try? await Task.sleep(for: .seconds(2))
                let before = Frames.shared.bodies
                proxy.scrollTo(3999, anchor: .top)
                try? await Task.sleep(for: .seconds(3))
                let frames = Frames.shared
                for n in (3990...3999) where frames.row[n] != nil {
                    let r = frames.row[n]!, t = frames.text[n] ?? .zero
                    say("row \(n) y \(r.minY) h \(r.height) text y \(t.minY) h \(t.height)")
                }
                say("bodies for the jump \(Frames.shared.bodies - before)")
                say("ready")
                try? await Task.sleep(for: .seconds(3))
                say("done")
            }
        }
    }
}

struct Probe: View {
    let mode: Int
    var body: some View {
        switch mode {
        case 0: Rows { TallRow(number: $0) }
        case 1: Rows { _UnaryViewAdaptor(Plain(number: $0)) }
        case 2: Rows { _UnaryViewAdaptor(Leased(number: $0, layout: false, erased: false)) }
        case 3: Rows { _UnaryViewAdaptor(Leased(number: $0, layout: true, erased: false)) }
        case 4: Rows { _UnaryViewAdaptor(Leased(number: $0, layout: true, erased: true)) }
        case 5: Rows { Leased(number: $0, layout: true, erased: true) }
        case 6: Rows { Plain(number: $0) }
        default: Rows { _UnaryViewAdaptor(TallRow(number: $0)) }
        }
    }
}

@main
struct WrapperProbeApp: App {
    var body: some Scene {
        WindowGroup {
            Probe(mode: Int(CommandLine.arguments.dropFirst().first ?? "0") ?? 0)
        }
    }
}
