# Stack pack: swift — correctness
extends: core/skills/correctness/SKILL.md

## Stack-specific signals
- Force-unwrap `!` / force-try `try!` on a value that can realistically fail (JSON decode of a persisted setting, `NSScreen.main`, an optional chain) → runtime crash.
- **Retain cycle**: `self` captured strongly in a closure stored on `self` (`@escaping` closure, delegate, Timer, Combine subscription) without `[weak self]`.
- SwiftUI: side effects / network in `body`; mutating state during `body`. Wiring that depends on a view's `onAppear` for an invariant the app needs before any window exists.
- Unbalanced acquire/release of a non-ARC handle (`CGEvent.tapCreate`, `IORegistryEntryFromPath`, `IONotificationPortCreate`): an early return that leaves one held, or a re-entry guard keyed on a field acquired later than the others.
- async/await: unhandled `Error` (no `try`/`catch`), or calling `Task.detached`/`Task { }` without structured cancellation → leaks.
- `Unmanaged.passUnretained(self)` refcon outliving the object it points at; a callback taking `takeUnretainedValue()` with no owner keeping it alive.
- A second source of truth for state the app already tracks (e.g. gating a view on `isActive` when its window's lifetime already encodes that).

## Stack-specific remedies
- Use `guard let`/optional chaining; capture `[weak self]`; do side effects in `.task`/`.onAppear`/`@StateObject`; use `actor`/`@MainActor` for shared state; bound `Task` lifetime.

## Stack-specific severity guidance
- Force-unwrap/force-try on real input / retain cycle: High.
- Side effect or `Date()` inside SwiftUI `body`: Medium/High.
