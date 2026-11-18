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
                                        GeometryReader { p9 in
                                            GeometryReader { p10 in
                                                GeometryReader { p11 in
                                                    GeometryReader { p12 in
                                                        Text("\(Int(p12.size.width)) by \(Int(p12.size.height))")
                                                    }
                                                }
                                            }
                                        }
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
