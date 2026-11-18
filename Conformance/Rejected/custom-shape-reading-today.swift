import SwiftUI

struct Marker: Shape {
    func path(in rect: CGRect) -> Path {
        let today = Calendar.current.isDateInToday(Date(timeIntervalSince1970: 1_700_000_000))
        return Path(CGRect(x: 0, y: 0, width: today ? rect.width : 4, height: 4))
    }
}

struct ContentView: View {
    var body: some View {
        Marker().fill(.red)
    }
}
