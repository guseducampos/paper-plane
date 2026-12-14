# EngineParse

The first stage. It turns source text into a SwiftSyntax tree, after making sure the input cannot hang or crash the parser. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

`parse(source:)` and `parse(files:)` return a `ParsedSource`: the per-file `ParsedFile` trees, each with its `SourceFile`'s module, a combined `SourceMap`, and any diagnostics. Multi-file inputs are capped at 512 files and 1 MB total UTF-8 bytes, so a design-system package of up to 448 files and 768 KB, the limits `DesignSystemPackage` keeps, leaves room for the program. When diagnostics are present, later stages do not run.

## How it works

```mermaid
flowchart TD
    source["Source text"] --> size{"Over 1 MB?"}
    size -->|"yes"| rejected["Rejected with a diagnostic"]
    size -->|"no"| brackets{"Square brackets over budget?"}
    brackets -->|"yes"| rejected
    brackets -->|"no"| parser["SwiftSyntax Parser<br/>nesting limit 96"]
    parser --> depth{"Tree deeper than 1024?"}
    depth -->|"yes"| rejected
    depth -->|"no"| errors{"Syntax errors?"}
    errors -->|"yes"| rejected
    errors -->|"no"| parsed["ParsedSource"]
```

Programs are untrusted, and each check exists because of a real failure:

| Check | Why |
|---|---|
| Source size | Bounds the worst case for everything after it |
| Square bracket budget | SwiftSyntax 604's inline-array lookahead doubles its work for each nested `[` |
| Parser nesting limit | Stops recursion on nested brackets and blocks |
| Tree depth | Postfix chains such as `a.b.c…` skip the parser's limit, and SwiftSyntax position lookups recurse down the tree |

The bracket budget checks whether a single UTF-8 pass over ordinary code, comments (`//` and nested `/* … */`) and single-line strings (including `\(` interpolations) stays within the depth and budget limits, and falls back to `Lexer.tokenize` whenever raw or multiline strings, potential regex literals, raw identifiers, unterminated tokens or a limit violation appear. Counting raw bytes without tracking comments and strings is wrong in both directions: a comment can hide a closing bracket, and a string can hold brackets that are not code. Neither check runs unless a source has more than 12 `[` bytes. `Lexer.tokenize` is `@_spi(Testing)` API, which is safe while the SwiftSyntax version is pinned, but check it when bumping that version.

The depth check walks the tree with an explicit stack, so it cannot overflow itself.

## Files

- `ParsedSource.swift`: `parse(source:)`, `parse(files:)`, size/nesting/bracket-budget checks and syntax diagnostics.
- `StreamingParser.swift`: `TopLevelBoundaryScanner` (O(chunk) brace/string/comment boundary detector) and `parseStreamingSnapshot(source:)` returning the longest error-free complete top-level prefix, declared names, and `ContentView` readiness while a program streams in.
