# Stack pack: swift — tests
extends: core/skills/tests/SKILL.md

## Stack-specific signals
- This repo uses **Swift Testing**, not XCTest: `import Testing`, `@Suite`, `@Test`, `#expect`, `#require`. A finding that recommends `XCTAssert*` or `func test…` naming is wrong here.
- `#expect` on a non-obvious comparison with no trailing comment, so a failure prints bare values (`ModifierKeyFlags` has no `CustomStringConvertible`).
- `try!` where `try #require(…)` belongs — a trap kills the whole run instead of failing one test.
- An `async` behaviour asserted without `await`, or a `confirmation()` whose `expectedCount` is not asserted.
- Wall-clock dependence: a test that waits on a real `Task.sleep`/deadline instead of injecting the duration (the manager takes `holdDuration`/`timeoutDuration`).
- A `SettingsStore` test that shares `.standard` instead of a per-test `UserDefaults(suiteName:)` — cross-test bleed.
- Persistence asserted by round-tripping through `UserDefaults` only: that passes for a computed accessor too, so it does NOT guard the `@Observable` stored-property invariant. `withObservationTracking` is what distinguishes them.
- A new `EventBlockerProtocol`/`LidMonitorProtocol` behaviour tested against the real type instead of the existing mocks.

## Stack-specific remedies
- Add the trailing `#expect` comment; `try #require`; inject durations; per-test defaults suite; assert observability, not just persistence; use the mocks.

## Stack-specific severity guidance
- New behaviour or branch with no test: High.
- Persistence-only assertion standing in for an observability guarantee: High (it passes while the bug ships).
- Real wall-clock wait: Medium.
