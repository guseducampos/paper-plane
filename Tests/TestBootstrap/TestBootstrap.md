# TestBootstrap

A C target linked into `EngineTests` and `ConformanceTests`. Its load-time constructor sets `PAPER_PLANE_TYPED_CHAIN_LIMIT` to `testTypedChainLimit()`, 1e9, unless the environment already sets it, before any test draws, so `TypedChainBudget`, which reads the variable on first use, admits every typed chain in a test process and the suite draws every program in the typed shape, while debug and release hosts keep the 2,048 cap. It is C because Swift Testing has no global setup that runs before the first test, and a Swift global is initialized only when first read.

```mermaid
flowchart LR
    loader["test bundle loads"] --> constructor["constructor sets PAPER_PLANE_TYPED_CHAIN_LIMIT"]
    constructor --> budget["TypedChainBudget.limit read on first draw"]
```
