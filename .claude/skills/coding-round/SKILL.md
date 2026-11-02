---
name: coding-round
description: The required workflow for every round of code changes in this repo, from planning through checks, commit, independent review and fixes. Use before writing code for an engine feature, bug fix, build change or refactor, and when the user asks to review a round.
---

# Coding round

You write the code and run the checks. A fresh `code-reviewer` sub-agent does the review. Rules live in `AGENTS.md`, so read it first and do not copy rules into this skill.

For a change with no code, such as docs only, skip steps 2 and 3 and still review.

## 1. Plan

Write a short plan and show it in your reply:

- **Goal:** one capability, such as `@State`. Split anything larger into several rounds, because a large diff hides bugs from review.
- **Must work:** the programs that will pass.
- **Must be rejected:** the variants that get a diagnostic.
- **Out of scope:** what this round leaves alone.

## 2. Write failing tests

- New Swift behavior: add conformance programs under `Conformance/`.
- Rejected variants: add them to `Conformance/Rejected/` and `expectations.json`.
- Crashes, hangs, leaks and limits: add a test in `Tests/EngineTests`.

Run them and see them fail for the expected reason. A test that has never failed proves nothing.

## 3. Code

Change only what the plan needs. If the plan turns out to be wrong, update it and say so.

## 4. Check

| Changed | Check |
|---|---|
| Anything | `swift test` |
| Compile stages or VM | Release benchmarks from `Benchmarks/README.md`, compared with its baseline |
| A rule of Swift behavior | Break the rule on purpose, see a test fail, and restore the code |
| `Package.swift` or `Scripts/` | Also build with `DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE=1` |
| A target's behavior, limits or files | Update its `README.md`, and `Docs/Architecture.md` if the overview changed |

Fix failures before going on. Do not move to review with a known failure.

## 5. Commit

Commit before review, so the reviewer reads a fixed diff and fixes stay visible as their own commits.

## 6. Review

The reviewer has no shell, so write the diff to a file first:

```sh
mkdir -p .build/review
git diff <base>..<head> > .build/review/<head>.diff
```

Start a new `code-reviewer` with the Agent tool, in the foreground and with no model or effort override. Never reuse an earlier reviewer. If the Agent tool does not list it, run the same definition from the repo root instead:

```sh
claude -p --agent code-reviewer --allowedTools "Read,Grep,Glob" "<brief>"
```

Give it only this brief:

```text
Diff: .build/review/<head>.diff

Goal: <what this round was meant to do>

Claims:
1. <one specific, checkable statement about behavior>
2. ...

Commands run:
<each command and its result>

Known gaps:
<what you know is unfinished or unverified, or "none">
```

Leave out how you reasoned about correctness, and do not point it at places you think are fine. Every behavior you would tell the user about is a claim.

If neither route works, stop and tell the user. Do not swap in another agent, because any other agent can run code.

## 7. Prove findings

Handle every finding with the code, not by opinion:

| Finding | Action |
|---|---|
| Comes with a program | Add it to `Conformance/` and run the suite. If it fails, the finding is confirmed. If it passes, dismiss the finding and keep the program when it covers something new. |
| Crash, hang or leak | Write an engine test the same way. |
| Rule broken, nothing to run | Read the rule and decide. |
| Claim marked `cannot tell` | Add a test that settles it. |
| Improvement | Take it if it is small and clearly better. Otherwise list it in your report. |

## 8. Fix

Fix confirmed findings in new commits, and rerun the checks from step 4 that apply. Each fix keeps a test that fails without it.

Start another review, with a new reviewer, when a fix changed engine behavior. Give it the fix range, and list the fixes as claims. Stop when a review finds no confirmed bug, or after three reviews in a round.

## 9. Learn

If tests could not have caught a confirmed bug, add what would have to `AGENTS.md`, `review.md` or this skill.

## 10. Report

Tell the user:

- What now works, in plain language.
- The commands run and their results, including benchmark numbers.
- Findings: how many were confirmed, fixed and dismissed.
- Anything still open, including whether the last fixes were reviewed.
