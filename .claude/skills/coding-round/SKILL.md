---
name: coding-round
description: The required workflow for every round of code changes in this repo, from planning through checks, commit, independent review and fixes. Use before writing code for an engine feature, bug fix, build change or refactor, and when the user asks to review a round.
---

# Coding round

You write the code and run the checks. A fresh `code-reviewer` sub-agent does the review. Rules live in `AGENTS.md`, so read it first and do not copy rules into this skill.

For a change with no code, such as docs only, skip steps 2 and 3 and still review.

## 1. Plan

Write a short plan and show it in your reply:

- **Task:** one capability, such as `@State`. A task is the unit of review, however many commits it takes. Prefer one task. Split into several, each with its own review, only when the diff would be too large to review well and each part works and can be tested on its own. Splitting costs more reviews and hides problems that cross the parts, so do not split by habit or by file.
- **Base:** the commit the task starts from.
- **Must work:** the programs that will pass.
- **Must be rejected:** the variants that get a diagnostic.
- **Out of scope:** what this round leaves alone.

## 2. Write failing tests

- New Swift behavior: add programs to `Conformance/Accepted/<area>/`.
- New traps: add programs to `Conformance/Trapping/`. Each must print before it traps.
- Rejected variants: add them to `Conformance/Rejected/` and `expectations.json`.
- Crashes, hangs, leaks, limits and specific pause points: add a test in `Tests/EngineTests`.

Run them and see them fail for the expected reason. A test that has never failed proves nothing.

## 3. Code

Change only what the plan needs. If the plan turns out to be wrong, update it and say so.

## 4. Check

On a machine with the prebuilt SwiftSyntax frameworks, every `swift build`, `swift test` and `swift run` below takes `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1` in front, as `AGENTS.md` Toolchain says. Without it the command builds SwiftSyntax from source, rebuilds the engine, and `swift test` fails seven caps on compile time.

| Changed | Check |
|---|---|
| Anything | `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test` |
| Compile stages or VM | Release benchmarks from `Benchmarks/Benchmarks.md`, compared with its baseline |
| A rule of Swift behavior, or a new check | Commit or stash the work first, then break the rule on purpose, see a test fail, and restore the code. Restoring a file with `git checkout` discards every uncommitted change in it |
| `Package.swift` or `Scripts/` | Also build from source, as outside users do: `env -u PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS swift build --scratch-path .build/from-source` |
| `Package.swift`, a public declaration of `Engine`, `EngineSwiftUI` or `PaperPlane`, or `Integration/` | `Scripts/check-standalone.sh`, which builds the outside consumer from source in an empty build folder, about 40 seconds |
| Code under `#if !DEBUG` or release-only storage | `swift test -c release`, then rebuild `paperplane` cleanly before benchmarking |
| `.claude/` or other tooling | Run the new path end to end once, the way it will really be used |
| A target's behavior, limits or files | Update the docs, as `AGENTS.md` Conventions says |

Judge `swift test` by its exit status and by every suite finishing. A crash records no failed test, so a clean-looking log can hide one. Do not trust a test run after a failed build.

Fix failures before going on. Do not move to review with a known failure.

## 5. Commit

Commit as often as the work needs. The number of commits in a task does not matter, because the review reads the whole task. Commit everything before review, so the reviewer reads a fixed diff.

## 6. Review

Review when the task is done, not after each commit. The reviewer has no shell, so write the full task diff to a file first, from the task's base. Leave generated files out, and name them in the brief:

```sh
mkdir -p .build/review
git diff <base>..<head> -- . ':(exclude)*/Generated/*' > .build/review/<head>.diff
```

Start a new `code-reviewer` with the Agent tool, in the foreground and with no model or effort override. Never reuse an earlier reviewer. If the Agent tool does not list it, save the brief to `.build/review/<head>.brief` and run the same definition from the repo root instead. The brief must go through stdin, because `--allowedTools` swallows a prompt argument:

```sh
claude -p --agent code-reviewer --allowedTools "Read,Grep,Glob" < .build/review/<head>.brief
```

Give it only this brief:

```text
Diff: .build/review/<head>.diff
Generated files: <where to read them, or "none">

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

Settle every finding with a test, not by opinion. The test goes where the expected behavior says it belongs, because a result only means something there:

| The finding says | Prove it with |
|---|---|
| A valid program gives a wrong answer | A program in an existing `Conformance/Accepted/<area>/` |
| A program should trap | A program in `Conformance/Trapping/` that prints first |
| A program should be rejected | A program in `Conformance/Rejected/` with an `expectations.json` entry |
| Crash, hang, leak or a limit not enforced | An engine test |
| Wrong behavior after a pause | A program in an existing `Conformance/Accepted/<area>/` or in `Conformance/Trapping/`, which an engine test reruns at quantums 1 and 3, or a new engine test for a specific pause point. Pauses only happen at calls and backward jumps, so the program needs a loop iteration or a second call right at the suspect point. |
| Slower code | The benchmarks, using the threshold in `Benchmarks/Benchmarks.md` |

Read the failure before trusting it. A finding is confirmed only when the test fails for the reason the finding gives. An `Accepted` or `Trapping` program that does not compile with `swiftc`, an engine rejection of something out of scope, or a wrong `expectations.json` entry confirms nothing, so correct the test and run it again. For a finding that the engine accepts invalid Swift, the program is meant not to compile, so it belongs in `Rejected/`.

If the test passes, dismiss the finding, and keep the test when it covers something new. Never put a program directly in `Conformance/`, because the harness does not scan that folder and it would pass without running.

| Anything else | Action |
|---|---|
| Rule broken, nothing to run | Read the rule and decide. |
| Bug with no way to test it | Trace the path through the code yourself, decide, and follow the bug-fix rule in `AGENTS.md`. |
| Claim marked `cannot tell` | Add a test or run a check that settles it. |
| Improvement | Take it if it is small and clearly better. Otherwise list it in your report. |

## 8. Fix

Fix confirmed findings in new commits, and rerun the checks from step 4 that apply.

A low-severity finding never gets a build, a test run or a fix pass of its own. Settle it together with the next finding that does need one, or list it in `Docs/Pending.md`. A finding that the engine crashes, hangs, gives a wrong answer or accepts what `swiftc` rejects is never low, whatever the reviewer called it.

Whether to review again depends on what the fixes touched, because each review costs a build and a full test run on top of the reviewer's time:

| The fixes changed | Next |
|---|---|
| Resolver, compiler, VM, bridge or generator code | Another review, with a new reviewer. A third only if the second confirmed a bug. |
| Only tests, conformance programs, docs or names | No further review. Report the fixes as unreviewed. |

Give each later reviewer the full task diff again, from the same base, so fixes are judged with the code around them, and list the fixes as claims alongside the task's claims. Never run more than three reviews in a task. Report what is still open, including any fixes no review has read.

## 9. Learn

If tests could not have caught a confirmed bug, add what would have to `AGENTS.md`, `review.md` or this skill.

## 10. Report

Tell the user:

- What now works, in plain language.
- The commands run and their results, including benchmark numbers.
- Findings: how many were confirmed, fixed and dismissed.
- Anything still open, including whether the last fixes were reviewed.
