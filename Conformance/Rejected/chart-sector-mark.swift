import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            SectorMark(angle: .value("Share", 3))
        }
    }
}
