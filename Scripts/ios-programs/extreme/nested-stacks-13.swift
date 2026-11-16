import SwiftUI

struct Level1: View {
    var body: some View {
        NavigationStack {
            Level2()
                .navigationTitle("Level 1")
        }
    }
}

struct Level2: View {
    var body: some View {
        NavigationStack {
            Level3()
                .navigationTitle("Level 2")
        }
    }
}

struct Level3: View {
    var body: some View {
        NavigationStack {
            Level4()
                .navigationTitle("Level 3")
        }
    }
}

struct Level4: View {
    var body: some View {
        NavigationStack {
            Level5()
                .navigationTitle("Level 4")
        }
    }
}

struct Level5: View {
    var body: some View {
        NavigationStack {
            Level6()
                .navigationTitle("Level 5")
        }
    }
}

struct Level6: View {
    var body: some View {
        NavigationStack {
            Level7()
                .navigationTitle("Level 6")
        }
    }
}

struct Level7: View {
    var body: some View {
        NavigationStack {
            Level8()
                .navigationTitle("Level 7")
        }
    }
}

struct Level8: View {
    var body: some View {
        NavigationStack {
            Level9()
                .navigationTitle("Level 8")
        }
    }
}

struct Level9: View {
    var body: some View {
        NavigationStack {
            Level10()
                .navigationTitle("Level 9")
        }
    }
}

struct Level10: View {
    var body: some View {
        NavigationStack {
            Level11()
                .navigationTitle("Level 10")
        }
    }
}

struct Level11: View {
    var body: some View {
        NavigationStack {
            Level12()
                .navigationTitle("Level 11")
        }
    }
}

struct Level12: View {
    var body: some View {
        NavigationStack {
            Level13()
                .navigationTitle("Level 12")
        }
    }
}

struct Level13: View {
    var body: some View {
        NavigationStack {
            Text("Deepest")
                .navigationTitle("Level 13")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Level1()
    }
}
