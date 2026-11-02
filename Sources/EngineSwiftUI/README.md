# EngineSwiftUI

The bridge stage. It turns a `ViewNode` from the VM into real SwiftUI views. It depends only on `EngineVM`, so it stays free of SwiftSyntax. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `InterpretedView`: a SwiftUI `View` that renders one `ViewNode`.

## How it works

```mermaid
flowchart LR
    node["ViewNode"] --> view["InterpretedView"]
    view --> text["Text"]
    view --> stack["VStack"]
    stack --> children["One InterpretedView per child"]
```

| Node | SwiftUI |
|---|---|
| `localizedText` | `Text(LocalizedStringKey(key))`, the same call a string literal makes, so Markdown and `%` behave as in compiled code |
| `verbatimText` | `Text(verbatim:)`, which is what `Text(someString)` does |
| `verticalStack` | `VStack` with a `ForEach` over its children |

This bridge is hand-written, which `AGENTS.md` allows only with a stated reason: it has two views, and it proves the path from source to pixels before a generator is built around that path.

SwiftUI still does all layout and drawing. The tree is rebuilt only once for now, because no program has state yet.

## Files

- `InterpretedView.swift`: all of the above.
