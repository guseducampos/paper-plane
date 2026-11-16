import SwiftUI

struct Level1: View {
    var body: some View {
        TabView {
            Tab("Level 1", systemImage: "circle") {
                Level2()
            }
        }
    }
}

struct Level2: View {
    var body: some View {
        TabView {
            Tab("Level 2", systemImage: "circle") {
                Level3()
            }
        }
    }
}

struct Level3: View {
    var body: some View {
        TabView {
            Tab("Level 3", systemImage: "circle") {
                Level4()
            }
        }
    }
}

struct Level4: View {
    var body: some View {
        TabView {
            Tab("Level 4", systemImage: "circle") {
                Level5()
            }
        }
    }
}

struct Level5: View {
    var body: some View {
        TabView {
            Tab("Level 5", systemImage: "circle") {
                Level6()
            }
        }
    }
}

struct Level6: View {
    var body: some View {
        TabView {
            Tab("Level 6", systemImage: "circle") {
                Level7()
            }
        }
    }
}

struct Level7: View {
    var body: some View {
        TabView {
            Tab("Level 7", systemImage: "circle") {
                Level8()
            }
        }
    }
}

struct Level8: View {
    var body: some View {
        TabView {
            Tab("Level 8", systemImage: "circle") {
                Level9()
            }
        }
    }
}

struct Level9: View {
    var body: some View {
        TabView {
            Tab("Level 9", systemImage: "circle") {
                Level10()
            }
        }
    }
}

struct Level10: View {
    var body: some View {
        TabView {
            Tab("Level 10", systemImage: "circle") {
                Level11()
            }
        }
    }
}

struct Level11: View {
    var body: some View {
        TabView {
            Tab("Level 11", systemImage: "circle") {
                Level12()
            }
        }
    }
}

struct Level12: View {
    var body: some View {
        TabView {
            Tab("Level 12", systemImage: "circle") {
                Level13()
            }
        }
    }
}

struct Level13: View {
    var body: some View {
        TabView {
            Tab("Level 13", systemImage: "circle") {
                Text("Deepest")
            }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Level1()
    }
}
