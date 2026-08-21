# Stack pack: swift — performance
extends: core/skills/performance/SKILL.md

## Stack-specific signals
- **The event-tap callback is on the critical input path.** Every keystroke and trackpad event in the system passes through it while cleaning is active; any allocation, lock, logging, or `NSScreen`/`NSEvent` query per event shows up as system-wide input lag, and an unresponsive tap gets disabled by the window server.
- SwiftUI: expensive derived state recomputed in `body` rather than memoized; a `TimelineView` driving a whole subtree when only one label needs the tick.
- Observation over-subscription: reading an `@Observable` property in a `body` that does not display it, so unrelated mutations re-render.
- `Task`/`Task.sleep` churn per event or per frame instead of one long-lived task (the idle timeout is a single task by design).
- Work on the MainActor that does not need to be there — but note the whole app is deliberately `@MainActor`, so this is only a finding when it blocks input handling.

## Stack-specific remedies
- Keep the tap callback allocation-free and non-blocking; memoize derived state; narrow what `body` reads; one task, not per-event tasks.

## Stack-specific severity guidance
- Per-event work in the tap callback: High (it degrades the entire system, not just this app).
- Needless `body` re-render: Low unless it lands in the overlay's per-second tick.
- Micro-tuning with no measured symptom: do not report.
