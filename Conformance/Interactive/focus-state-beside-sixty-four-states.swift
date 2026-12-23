import SwiftUI

struct ContentView: View {
    @State private var name = ""
    @State private var s0 = 0
    @State private var s1 = 1
    @State private var s2 = 2
    @State private var s3 = 3
    @State private var s4 = 4
    @State private var s5 = 5
    @State private var s6 = 6
    @State private var s7 = 7
    @State private var s8 = 8
    @State private var s9 = 9
    @State private var s10 = 10
    @State private var s11 = 11
    @State private var s12 = 12
    @State private var s13 = 13
    @State private var s14 = 14
    @State private var s15 = 15
    @State private var s16 = 16
    @State private var s17 = 17
    @State private var s18 = 18
    @State private var s19 = 19
    @State private var s20 = 20
    @State private var s21 = 21
    @State private var s22 = 22
    @State private var s23 = 23
    @State private var s24 = 24
    @State private var s25 = 25
    @State private var s26 = 26
    @State private var s27 = 27
    @State private var s28 = 28
    @State private var s29 = 29
    @State private var s30 = 30
    @State private var s31 = 31
    @State private var s32 = 32
    @State private var s33 = 33
    @State private var s34 = 34
    @State private var s35 = 35
    @State private var s36 = 36
    @State private var s37 = 37
    @State private var s38 = 38
    @State private var s39 = 39
    @State private var s40 = 40
    @State private var s41 = 41
    @State private var s42 = 42
    @State private var s43 = 43
    @State private var s44 = 44
    @State private var s45 = 45
    @State private var s46 = 46
    @State private var s47 = 47
    @State private var s48 = 48
    @State private var s49 = 49
    @State private var s50 = 50
    @State private var s51 = 51
    @State private var s52 = 52
    @State private var s53 = 53
    @State private var s54 = 54
    @State private var s55 = 55
    @State private var s56 = 56
    @State private var s57 = 57
    @State private var s58 = 58
    @State private var s59 = 59
    @State private var s60 = 60
    @State private var s61 = 61
    @State private var s62 = 62
    @FocusState private var isEditing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Name", text: $name)
                .focused($isEditing)
                .frame(width: 200)
            Text("Name \(name), first \(s0), last \(s62)")
            Button("Edit") { isEditing = true }
            Button("Count") {
                s0 += 1
                s62 += 1
            }
        }
        .padding()
        .onChange(of: isEditing) {
            print("editing", isEditing, name, s0, s62)
        }
    }
}
