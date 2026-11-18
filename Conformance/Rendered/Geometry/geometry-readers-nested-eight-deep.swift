import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { p1 in
            GeometryReader { p2 in
                GeometryReader { p3 in
                    GeometryReader { p4 in
                        GeometryReader { p5 in
                            GeometryReader { p6 in
                                GeometryReader { p7 in
                                    GeometryReader { p8 in
                                        Text("\(Int(p8.size.width)) by \(Int(p8.size.height))")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .frame(width: 200, height: 100)
    }
}
