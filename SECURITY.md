# Security

Dynamic-UI runs Swift source written by a model, and that source can be shaped by content the model read. The engine treats every program as untrusted. [Capabilities and safety](AGENTS.md#capabilities-and-safety) lists the rules it enforces.

## What to report

Report it privately when a program can do any of these:

- Reach a file, a process, the network, the location or host data without a grant from the host, or reach a network host outside its allowlist.
- Read the host app's resources, secrets or `UserDefaults`, or open a URL by itself.
- Crash the host app, or keep running past the limits on steps, call depth and memory.
- Hold the main thread so the host stops responding.
- On macOS, draw outside its own bounds or change the host window.

A program that behaves differently from its `swiftc` build without crossing one of these is a bug, not a vulnerability. Open a public issue for it.

## Known limits

These are documented behavior, not vulnerabilities:

- On iOS a program draws native sheets, covers and navigation bars, so it can cover the host window and imitate the host. A host that shows a program beside its own UI should create the session with `ProgramSession(chrome: .contained)`.
- A program that reads layout learns the size its host gives it, the system font metrics and the user's locale. It can send them only to the network hosts its grant allows.

## How to report

Use GitHub's private vulnerability reporting: open the repository's Security tab and choose "Report a vulnerability". Do not open a public issue or pull request for a vulnerability.

Include the program source, the platform and OS version, the commit you tested and what the program reached or broke.

## Supported versions

Only the latest commit on `main` gets fixes. There are no releases yet.
