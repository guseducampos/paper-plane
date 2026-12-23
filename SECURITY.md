# Security

Treat every program as untrusted. External content can influence the source a model generates. Paper Plane runs programs inside the host process. The interpreter restricts which APIs a program can call and limits its work.

## Embedding untrusted views

The host controls two separate boundaries.

- **Presentations.** On macOS, the interpreter contains navigation and presentations. On iOS, the default native sheets, covers and navigation bars can obscure or imitate the host. Pass `chrome: .contained` to `ProgramSession` when trusted controls share the window.
- **Drawing.** Offsets, overlays and shadows can extend beyond the view on either platform. Use `ProgramView(model: model, cardSizing: .inlineCard)` or clip the view yourself.

The [inline card example](Sources/PaperPlane/PaperPlane.md#embed-a-view) uses both controls. Keep permission prompts in the host. Grant only the [network destinations](Sources/Engine/Engine.md#network) and [capabilities](Sources/Engine/Engine.md#capabilities) the program needs. Both are denied by default.

## Connecting a model

A card can only ask. The host decides what runs.

- **Approval.** Every `Host.call` needs the user's approval unless the [manifest](Sources/Engine/Engine.md#host-manifest) sets `"requiresApproval": false`. Set it only for actions that are safe to run unasked, such as a search. Show the action and its input outside the card, and keep Approve disabled for a moment when the request changes.
- **Checked input.** The host's `approve` and its tool receive the same JSON, checked against the manifest. Validate what the schema cannot express, such as prices or ownership, in the tool.
- **What the model sees.** `PaperPlaneAgent` sends the card's state, tool results and tool error messages back to the model. Keep secrets out of them. Treat a snapshot as untrusted text: it holds whatever the program computed.

## What to report

Report it privately when a program can do any of these:

- Reach a file, a process, the network, the location or host data without a grant from the host, or reach a network host outside its allowlist.
- Run a host action that needs approval without it, or with input other than what the host was shown.
- Read the host app's resources, secrets or `UserDefaults`, or open a URL by itself.
- Crash the host app, or keep running past the limits on steps, call depth and memory.
- Hold the main thread so the host stops responding.
- On macOS, change the host window or its chrome: its title, toolbar or search field, or a sheet, alert, dialog or popover attached to the window.

A program that behaves differently from its `swiftc` build without crossing one of these is a bug, not a vulnerability. Open a public issue for it.

## Known limits

These are documented behavior, not vulnerabilities:

- A program that reads layout learns the size its host gives it, the system font metrics and the user's locale. It can send them only to the network hosts its grant allows.
- A program can read the current time, and the host's time zone and locale through the dates and numbers it formats.

## How to report

Use GitHub's private vulnerability reporting: open the repository's Security tab and choose "Report a vulnerability". Do not open a public issue or pull request for a vulnerability.

Include the program source, the platform and OS version, the commit you tested and what the program reached or broke.

## Supported versions

Only the latest commit on `main` gets fixes. There are no releases yet.
