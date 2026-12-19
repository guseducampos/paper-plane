# Choosing checks

Run builds and tests sequentially. The examples assume the [pinned SwiftSyntax frameworks](../../../../AGENTS.md#toolchain) are installed. Run commands from the repository root.

## Place a regression test

| Behavior | Test location |
|---|---|
| Accepted Swift or a wrong result | An existing area in `Conformance/Accepted/` |
| Expected runtime trap | `Conformance/Trapping/` with output before the trap |
| Unsupported or invalid Swift | `Conformance/Rejected/` and the matching `expectations.json` entry |
| Drawing or interaction | [Rendered or interactive comparison](../../../../Tests/ConformanceTests/ConformanceTests.md#adding-a-check) |
| Host crashes, leaks, limits or suspension | [Engine tests](../../../../Tests/EngineTests/EngineTests.md) |

The harness skips files placed directly in `Conformance/`. For a resume bug, exercise a call or backward jump at the suspect point. In addition to the conformance comparison, run `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test --filter pausingDoesNotChangeTheRun`. This separate engine test compares uninterrupted execution with step quantums 1 and 3 across the accepted and trapping corpus. Use a focused engine test for an exact suspension point.

## Select verification by impact

- **Documentation or skills.** Run the checks below. Exercise changed tooling on a representative input, including compatibility paths after a move. Check the names and count of executed tests. These documentation tests are free functions, so filtering on the filename alone can select nothing.
- **Isolated fixes and test changes.** Run the affected tests with `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test --filter <test-name>`. For individual conformance fixtures, use [the harness filters](../../../../Docs/Development.md#programs-and-tests).
- **Broad or cross-stage behavior.** Run `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test` with fixture filters unset. Include relevant [iOS simulator slices](../../../../Docs/Development.md#ios-simulator) for platform-specific behavior.
- **Build configuration or scripts.** Verify a source build with `env -u PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS swift build --scratch-path .build/from-source`. For package manifest, public library API or integration changes, also run `Scripts/check-standalone.sh`.
- **Release-only behavior.** Run `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test -c release`. Rebuild a release executable without test instrumentation before measuring it.
- **Compile stages, VM or bridge.** Compare relevant [release benchmarks](../../high-performance-swift/SKILL.md) with the base. Check VM access costs after VM changes.

```sh
git diff --check
git diff --cached --check
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test --filter 'DocumentScanner|LinkToAMissing|aPathExistsOnly|everyMarkdownLink|everyRepositoryPath|everyTargetFolder|SwiftSyntaxMode|sharedSkillsResolve'
```

A successful exit with no matching tests provides no coverage. If a check fails, confirm that it reached the intended path before changing the implementation or expectation.
