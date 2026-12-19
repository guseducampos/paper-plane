# Review a development round

Review the complete task diff against the requested outcome and [project rules](../../../../AGENTS.md). Use read-only inspection. Leave edits and execution to the author. Treat runtime predictions as hypotheses until verified.

## Establish scope

Use the supplied revision range, patch or snapshot. Check that it includes new files and every related change. Identify generated output separately and trace changes to the generator. Inspect affected callers, tests and target guides. If access is limited, name the files or claims you could not verify.

## Check the relevant risks

- **Swift behavior.** Compare evaluation order, value semantics, overflow, inferred types and overloads. Check that unsupported variants produce the right diagnostics. Limit exceptions to the [approved differences](../../../../Docs/AcceptedDivergences.md).
- **Host safety.** Trace untrusted input through recursion, allocation, resource limits and capability checks. Verify ownership of raw values, bounds and balanced retains and releases.
- **Execution and rendering.** Follow state across suspension and cancellation. Check view identity, lazy row leases, lifecycle order and animation transactions.
- **Performance.** Look for new allocations, exclusivity checks, unbounded work and main-thread stalls. Check that before and after measurements use comparable release builds.
- **Tests and tooling.** Verify that checks discover their inputs, fail for the intended reason and expose command failures. Look for flaky timing, destructive paths and assumptions about a particular machine, provider or tool.
- **Documentation.** Compare claims with the implementation and test coverage. Inspect relative links, renamed paths, platform differences and examples.

## Report actionable findings

Lead with the most consequential issue. For each finding, give a location, affected behavior, evidence and a minimal way to verify it. For language issues, include a small program and the expected output, trap or diagnostic when possible. For regressions, identify the affected caller or benchmark. Separate optional improvements from correctness issues.

State which claims are supported, contradicted or still unverified. If nothing actionable surfaced, say so and list any gaps. Never treat missing access as evidence that a check passed.
