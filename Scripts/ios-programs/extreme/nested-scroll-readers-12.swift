import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy1 in ScrollView { VStack { Button("Jump 1") { proxy1.scrollTo("end1") }
        ScrollViewReader { proxy2 in ScrollView { VStack { Button("Jump 2") { proxy2.scrollTo("end2") }
        ScrollViewReader { proxy3 in ScrollView { VStack { Button("Jump 3") { proxy3.scrollTo("end3") }
        ScrollViewReader { proxy4 in ScrollView { VStack { Button("Jump 4") { proxy4.scrollTo("end4") }
        ScrollViewReader { proxy5 in ScrollView { VStack { Button("Jump 5") { proxy5.scrollTo("end5") }
        ScrollViewReader { proxy6 in ScrollView { VStack { Button("Jump 6") { proxy6.scrollTo("end6") }
        ScrollViewReader { proxy7 in ScrollView { VStack { Button("Jump 7") { proxy7.scrollTo("end7") }
        ScrollViewReader { proxy8 in ScrollView { VStack { Button("Jump 8") { proxy8.scrollTo("end8") }
        ScrollViewReader { proxy9 in ScrollView { VStack { Button("Jump 9") { proxy9.scrollTo("end9") }
        ScrollViewReader { proxy10 in ScrollView { VStack { Button("Jump 10") { proxy10.scrollTo("end10") }
        ScrollViewReader { proxy11 in ScrollView { VStack { Button("Jump 11") { proxy11.scrollTo("end11") }
        ScrollViewReader { proxy12 in ScrollView { VStack { Button("Jump 12") { proxy12.scrollTo("end12") }
        Text("innermost")
        Text("End 12").id("end12") } } }
        Text("End 11").id("end11") } } }
        Text("End 10").id("end10") } } }
        Text("End 9").id("end9") } } }
        Text("End 8").id("end8") } } }
        Text("End 7").id("end7") } } }
        Text("End 6").id("end6") } } }
        Text("End 5").id("end5") } } }
        Text("End 4").id("end4") } } }
        Text("End 3").id("end3") } } }
        Text("End 2").id("end2") } } }
        Text("End 1").id("end1") } } }
    }
}
