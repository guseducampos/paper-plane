import SwiftUI
import DesignKit

struct ContentView: View {
    @State private var on = true
    @State private var level = 0.4

    var body: some View {
        VStack(spacing: 10) {
            Toggle("Toggle", isOn: $on)
                .tint(DKColors.vivid)
            Button("Prominent") {}
                .buttonStyle(.borderedProminent)
                .tint(DKColors.primary)
            Slider(value: $level)
                .tint(DKColors.primary)
            ProgressView(value: 0.6)
                .tint(DKColors.vivid)
            Text("Shadowed")
                .padding(6)
                .background(DKColors.vivid.opacity(0.3))
                .border(DKColors.primary, width: 2)
                .shadow(color: DKColors.primary, radius: 2)
            Rectangle()
                .fill(LinearGradient(colors: [DKColors.primary, DKColors.vivid], startPoint: .leading, endPoint: .trailing))
                .frame(width: 120, height: 16)
            Rectangle().fill(DKColors.qualified).frame(width: 40, height: 16)
            DKBadgeLabel("Labeled")
                .foregroundStyle(DKColors.primary)
            Button {
            } label: {
                DKLogo()
            }
        }
        .padding()
        .frame(width: 260)
    }
}
