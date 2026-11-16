import SwiftUI

struct Level1: View {
    @State private var shows = true

    var body: some View {
        Text("Level 1")
            .sheet(isPresented: $shows) {
                Level2()
            }
    }
}

struct Level2: View {
    @State private var shows = true

    var body: some View {
        Text("Level 2")
            .sheet(isPresented: $shows) {
                Level3()
            }
    }
}

struct Level3: View {
    @State private var shows = true

    var body: some View {
        Text("Level 3")
            .sheet(isPresented: $shows) {
                Level4()
            }
    }
}

struct Level4: View {
    @State private var shows = true

    var body: some View {
        Text("Level 4")
            .sheet(isPresented: $shows) {
                Level5()
            }
    }
}

struct Level5: View {
    @State private var shows = true

    var body: some View {
        Text("Level 5")
            .sheet(isPresented: $shows) {
                Level6()
            }
    }
}

struct Level6: View {
    @State private var shows = true

    var body: some View {
        Text("Level 6")
            .sheet(isPresented: $shows) {
                Level7()
            }
    }
}

struct Level7: View {
    @State private var shows = true

    var body: some View {
        Text("Level 7")
            .sheet(isPresented: $shows) {
                Level8()
            }
    }
}

struct Level8: View {
    @State private var shows = true

    var body: some View {
        Text("Level 8")
            .sheet(isPresented: $shows) {
                Level9()
            }
    }
}

struct Level9: View {
    @State private var shows = true

    var body: some View {
        Text("Level 9")
            .sheet(isPresented: $shows) {
                Level10()
            }
    }
}

struct Level10: View {
    @State private var shows = true

    var body: some View {
        Text("Level 10")
            .sheet(isPresented: $shows) {
                Level11()
            }
    }
}

struct Level11: View {
    @State private var shows = true

    var body: some View {
        Text("Level 11")
            .sheet(isPresented: $shows) {
                Level12()
            }
    }
}

struct Level12: View {
    @State private var shows = true

    var body: some View {
        Text("Level 12")
            .sheet(isPresented: $shows) {
                Level13()
            }
    }
}

struct Level13: View {
    @State private var shows = true

    var body: some View {
        Text("Level 13")
            .sheet(isPresented: $shows) {
                Text("Deepest")
            }
    }
}

struct ContentView: View {
    var body: some View {
        Level1()
    }
}
