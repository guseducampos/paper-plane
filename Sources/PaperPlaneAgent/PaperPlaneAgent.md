# PaperPlaneAgent

Connects a language model to the engine. The host describes its data and actions once, as a [host manifest](../Engine/Engine.md#host-manifest). This target tells the model how to write a card against that manifest, compiles the card while the reply streams, asks for a repair when it does not compile, and tells the model what the user did in the card.

It depends only on [Engine](../Engine/Engine.md). It has no networking and knows no model provider, and drawing the card stays with the host, usually through [PaperPlane](../PaperPlane/PaperPlane.md).

## How it works

```mermaid
flowchart LR
    question["user message"] --> conversation["AgentConversation"]
    skill["render-cards skill"] --> guide["AgentInstructions"]
    manifest["HostManifest"] --> guide
    guide --> conversation
    conversation -->|"AgentRequest"| model["AgentModel<br/>written by the host"]
    model -->|"text chunks"| parser["CardReplyParser"]
    parser -->|"card source"| compiler["StreamingCompiler"]
    compiler -->|"diagnostics"| conversation
    parser -->|"text"| updates["AgentUpdate"]
    compiler -->|"CompiledProgram"| updates
    updates --> host["host view and ProgramSession"]
    host -->|"calls, events, data"| toolbox["AgentToolbox"]
    toolbox -->|"activity"| conversation
```

## Connect a model

1. Write the manifest and a tool for every action that returns a value.

   ```swift
   let toolbox = try AgentToolbox(
       manifest: HostManifest(json: manifestJSON),
       data: HostDataFeed(strings: ["trip": tripJSON]),
       tools: ["book_flight": { call in
           let booking = try await bookings.book(call.decode(BookingRequest.self))
           return try JSONValue(encoding: booking)
       }],
       approve: { call in await askTheUser(about: call) },
       onAction: { action in handle(action) }
   )
   ```

2. Adapt the provider's streaming API to `AgentModel`, which turns an `AgentRequest` (instructions and messages) into a stream of text. Keep keys and provider errors in the adapter. `providerStream` below stands for your provider's own call:

   ```swift
   struct ProviderModel: AgentModel {
       func reply(to request: AgentRequest) -> AsyncThrowingStream<String, any Error> {
           AsyncThrowingStream { continuation in
               let streaming = Task {
                   do {
                       for try await piece in providerStream(system: request.instructions, messages: request.messages) {
                           continuation.yield(piece)
                       }
                       continuation.finish()
                   } catch {
                       continuation.finish(throwing: error)
                   }
               }
               continuation.onTermination = { _ in streaming.cancel() }
           }
       }
   }
   ```

   Send `instructions` as the system prompt and `messages` in order. Cancel the request when the stream ends early, as `onTermination` does here.
3. Send messages and show the updates.

   ```swift
   let conversation = AgentConversation(model: model, toolbox: toolbox)
   for try await update in conversation.send("Book the Lisbon flight") {
       switch update {
       case .text(let piece): answer += piece
       case .card(let card): show(card)
       case .repairing: break
       case .cardFailed: removeUnfinishedCard()
       }
   }
   ```

4. Run the card in a `ProgramSession(card.program, capabilities: toolbox.capabilities())`.
5. Pass `CardReport(state: session.stateSnapshot(), failure: session.failure?.message)` with the next message, so the model knows what is on screen.

`.card` arrives first with `isComplete` false, as soon as `ContentView` compiles, and again when the block ends. Replace the running session only when `source` changed, because a new session starts with fresh state. After `.repairing`, a later card replaces an unfinished one. On `.cardFailed`, remove the unfinished card.

The [booking demo](../PaperPlaneShowcase/BookingAgentDemo.swift) does all of this with `ScriptedAgentModel`, which replays fixed replies for demos and tests.

## The skill

What a model needs to know is one file, the [render-cards skill](Skill/render-cards/SKILL.md): when to use a card, how to write it, how to use JSON data and actions, and how to read what the user did. It is compiled into this library, so the built-in copy always matches the interpreter in your app. It is for chats that have Paper Plane built in and has nothing to install or run.

The file is the same for every app. **What the app provides**, with the types and calls from your manifest, is added at the end. Choose how your agent gets it:

| Your agent | What to do |
|---|---|
| Uses `AgentConversation` with a plain model | Nothing. `AgentInstructions` already holds the skill, without its header. |
| Loads skills from a folder | `try AgentSkill(manifest: manifest).write(toSkillsFolder: folder)` writes `render-cards/SKILL.md`. Write it at every launch, so it follows changes to the manifest and to Paper Plane. |
| Runs on a server or in another language | Generate the file with [`paperplane skill --manifest app.json`](../PaperPlaneCLI/PaperPlaneCLI.md#print-the-skill) and deploy it with your agent. Generate it again when the manifest or your Paper Plane version changes. |

An agent that loads skills still answers through an `AgentModel` in your app, so the card streams, is repaired and reports back in the same way. In that adapter:

- **Leave out `request.instructions`**, because the agent has the skill. `AgentOptions.guidance` is part of those instructions, so give your own rules to the agent another way.
- **Send all of `request.messages`** when the agent accepts a history. It then sees what `AgentConversation` remembers, without failed cards.
- **If the agent keeps its own history**, send only the text of the last message. Repair requests and the `<card-data>` block arrive in that text. When an answer throws, is stopped or reports `.cardFailed`, take the agent's history back to before the question. Otherwise it still counts on a card the user never got, or acts twice on activity that is sent again.

## Rules

- **Approval.** An action needs the user's approval unless its manifest entry says `"requiresApproval": false`. The default `approve` closure refuses. Show the call's name and input outside the card, where the program cannot draw over it. Keep Approve disabled for a moment when the request changes, because a program can withdraw one call and make another under the pointer. The engine passes the same JSON to `approve` and to the tool. See [host calls](../Engine/Engine.md#host-calls).
- **One card per reply.** Only the first block opened with ` ```swift card ` runs. Other code blocks stay in the text.
- **Repairs.** A rejected card goes back to the model with up to 8 diagnostics and their source lines, `maximumRepairs` times (2 by default). Repairs stay out of `messages`. When none compiles, the text already shown stands, or the model is asked for a plain answer if there was none.
- **Context.** The card's state, up to 32 recent calls and events with their results, and any failure go in a `<card-data>` block before the user's text. The state and the list of calls are limited to 16 KB each. A result that does not fit is left out, and its call stays. `<` is escaped in the JSON, so a value cannot close the block, and the instructions say to treat it as data. A tool's result and its error's `localizedDescription` reach the model, so keep secrets out of both.
- **Prompts from a card.** `Host.sendPrompt` only reaches `onAction`. The host decides whether to send it as a message.
- **One answer at a time.** A second `send` throws `answerInProgress`. Cancelling the consumer cancels the model's stream the next time it asks for an update, and the next `send` waits for it to stop. `stop()` ends the answer at once, whatever the consumer is doing. An answer with neither text nor a card throws `modelHasNoReply`. A failed or cancelled answer leaves `messages` and the activity as they were.
- **Limits.** A reply stops at `maximumReplyBytes`, 1 MB. `messages` keeps the last `maximumMessages`, 40, and drops the oldest in pairs.

The guide to the manifest holds a `Codable` struct for each object in the manifest. A property whose JSON name is not a Swift identifier gets a `CodingKeys` entry. A property of any shape, or one that contains its own type without an array, has no Swift type and is named in a comment instead. Tests compile the generated types and calls with the engine and with `swiftc`, and check that the language rules in the skill match what the engine accepts and refuses. They also run its JSON example and compare what it reports with the example in the skill.

## Files

- `AgentModel.swift`: `AgentModel`, `AgentMessage`, `AgentRequest` and `ScriptedAgentModel`.
- `AgentToolbox.swift`: tools, approval, the data feed and the record of what the card did.
- `AgentConversation.swift`: the turn, streaming compilation, repairs and history.
- [`Skill/render-cards/SKILL.md`](Skill/render-cards/SKILL.md): what every model is told. Edit the rules here.
- `AgentSkill.swift`: the skill with an app's contract, as text or as a file in a skills folder.
- `AgentInstructions.swift`: the skill as a system prompt, and the guide to the manifest's names.
- `ContractTypes.swift`: Swift types from host schemas.
- `CardReplyParser.swift`: splits streamed Markdown into text and one card.
- `CardContext.swift`: the `<card-data>` block and the repair request.
