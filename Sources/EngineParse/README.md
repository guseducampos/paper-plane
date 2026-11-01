# EngineParse

The first stage. It turns source text into a SwiftSyntax tree, after making sure the input cannot hang or crash the parser. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

`parse(source:)` returns a `ParsedSource`: the syntax tree, a `SourceMap`, and any diagnostics. When diagnostics are present, later stages do not run.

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

The bracket budget counts real tokens from `Lexer.tokenize`. Counting raw bytes is wrong in both directions: a comment can hide a closing bracket, and a string can hold brackets that are not code. The lexer is only used when a source has more than 12 `[` bytes. It is `@_spi(Testing)` API, which is safe while the SwiftSyntax version is pinned, but check it when bumping that version.

The depth check walks the tree with an explicit stack, so it cannot overflow itself.

## Files

- `ParsedSource.swift`: all of the above.
