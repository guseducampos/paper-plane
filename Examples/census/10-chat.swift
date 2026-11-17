import SwiftUI

struct Message: Identifiable {
    let id = UUID()
    let text: String
    let isMe: Bool
}

struct Bubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.isMe { Spacer() }
            Text(message.text)
                .padding(10)
                .background(message.isMe ? Color.blue : Color.gray.opacity(0.2))
                .foregroundColor(message.isMe ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            if !message.isMe { Spacer() }
        }
    }
}

struct ContentView: View {
    @State private var messages = [
        Message(text: "Hey!", isMe: false),
        Message(text: "Hi, how are you?", isMe: true),
        Message(text: "Good, want to grab lunch?", isMe: false)
    ]
    @State private var draft = ""

    func send() {
        let trimmed = draft.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        messages.append(Message(text: trimmed, isMe: true))
        draft = ""
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(messages) { m in
                            Bubble(message: m).id(m.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) {
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
            Divider()
            HStack {
                TextField("Message", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)
                Button(action: send) {
                    Image(systemName: "arrow.up.circle.fill").font(.title)
                }
            }
            .padding()
        }
    }
}
