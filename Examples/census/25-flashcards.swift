import SwiftUI

struct Flashcard: Identifiable {
    let id = UUID()
    let front: String
    let back: String
}

struct CardView: View {
    let card: Flashcard
    @State private var flipped = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(flipped ? Color.indigo : Color.teal)
            Text(flipped ? card.back : card.front)
                .font(.title)
                .foregroundColor(.white)
                .padding()
        }
        .frame(width: 300, height: 200)
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) { flipped.toggle() }
        }
    }
}

struct ContentView: View {
    let cards = [
        Flashcard(front: "Hola", back: "Hello"),
        Flashcard(front: "Gracias", back: "Thank you"),
        Flashcard(front: "Adiós", back: "Goodbye")
    ]
    @State private var index = 0

    var body: some View {
        VStack(spacing: 30) {
            Text("Card \(index + 1) of \(cards.count)")
            CardView(card: cards[index])
                .id(index)
            HStack(spacing: 40) {
                Button("Previous") { index -= 1 }
                    .disabled(index == 0)
                Button("Next") { index += 1 }
                    .disabled(index == cards.count - 1)
            }
            Button("Shuffle") { index = Int.random(in: 0..<cards.count) }
        }
        .padding()
    }
}
