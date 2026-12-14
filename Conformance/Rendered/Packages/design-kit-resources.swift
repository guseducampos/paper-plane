import SwiftUI
import DesignKit

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            DKLogo()
            DKGlyph()
            DKWelcome(count: 3)
            HStack {
                Rectangle().fill(DKColors.primary).frame(width: 40, height: 20)
                Rectangle().fill(DKColors.vivid).frame(width: 40, height: 20)
            }
            Rectangle().fill(DKColors.primary).frame(width: 40, height: 20)
                .colorScheme(.dark)
        }
        .padding()
    }
}
