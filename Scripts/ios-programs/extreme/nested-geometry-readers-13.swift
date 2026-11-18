import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { proxy1 in VStack { Text("1: \(Int(proxy1.size.width))")
        GeometryReader { proxy2 in VStack { Text("2: \(Int(proxy2.size.width))")
        GeometryReader { proxy3 in VStack { Text("3: \(Int(proxy3.size.width))")
        GeometryReader { proxy4 in VStack { Text("4: \(Int(proxy4.size.width))")
        GeometryReader { proxy5 in VStack { Text("5: \(Int(proxy5.size.width))")
        GeometryReader { proxy6 in VStack { Text("6: \(Int(proxy6.size.width))")
        GeometryReader { proxy7 in VStack { Text("7: \(Int(proxy7.size.width))")
        GeometryReader { proxy8 in VStack { Text("8: \(Int(proxy8.size.width))")
        GeometryReader { proxy9 in VStack { Text("9: \(Int(proxy9.size.width))")
        GeometryReader { proxy10 in VStack { Text("10: \(Int(proxy10.size.width))")
        GeometryReader { proxy11 in VStack { Text("11: \(Int(proxy11.size.width))")
        GeometryReader { proxy12 in VStack { Text("12: \(Int(proxy12.size.width))")
        GeometryReader { proxy13 in VStack { Text("13: \(Int(proxy13.size.width))")
        Text("innermost")
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
        } }
    }
}
