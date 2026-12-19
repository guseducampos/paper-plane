---
name: coding-round
description: Plan, implement, verify and review Paper Plane code changes. Use for features, fixes, refactors, build changes or an explicit review of a development round.
---

# Coding round

Follow the [project rules](../../../AGENTS.md). For a review-only request, use the [review checklist](references/review.md) directly and leave the worktree unchanged.

## 1. Understand

Identify the requested outcome, affected targets and existing changes. For work spanning stages, outline the plan and note the starting revision. For language changes, identify what should compile, what should fail and what the program should produce. A small edit needs only a brief scope check.

## 2. Implement

Start language and API work with a failing conformance program. For a bug, reproduce it with a regression test and confirm the failure has the expected cause. Use the [test selection guide](references/verification.md) to choose the right harness. Reuse an observed failure when it already demonstrates the problem.

Keep the diff focused. Update affected target guides with changes to behavior, limits or files. Preserve unrelated edits, including staged changes and work in the same file.

## 3. Verify

Run the smallest checks that exercise the change, then widen coverage according to the [verification guide](references/verification.md). Use the full suite for broad or cross-stage changes. For documentation or skill edits, check the affected links, paths and workflow. Confirm the intended tests ran and completed successfully. Investigate failures and distinguish existing issues from regressions.

## 4. Review

Inspect the complete task diff, including new files. A staged diff or a snapshot of local changes works before a commit. If the task spans commits, include all changes since its starting revision. Isolate task changes from unrelated edits.

For significant changes to behavior, safety, public APIs, performance or tooling, request a fresh independent read-only review using the [checklist](references/review.md). Share the scope, diff, expected behavior, checks and known gaps. Keep the reviewer independent of the implementation. For a small, low-risk edit, review the diff yourself. If independent review is unavailable, apply the same checklist yourself and disclose that limitation.

Verify findings against code, tests or measurements. Fix confirmed issues and repeat the affected checks. Request another review if a fix introduces substantial new risk. Report unresolved concerns without automatically adding them to project instructions or backlogs.

## 5. Report

Respect requests to preview work or leave it uncommitted. When committing, include only task changes. Keep publication separate from review.

Summarize the outcome, commands and results, review coverage, and any remaining risk. Include benchmark evidence for performance claims.
