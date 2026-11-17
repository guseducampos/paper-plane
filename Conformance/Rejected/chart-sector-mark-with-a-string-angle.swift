import SwiftUI
import Charts

struct ContentView: View {
    var body: some View {
        Chart {
            SectorMark(angle: .value("Name", "Rent"))
        }
    }
}
