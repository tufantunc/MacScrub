import Foundation
import Testing
@testable import MacScrub

@MainActor
@Suite("SettingsStore")
struct SettingsStoreTests {

    private func makeCleanDefaults() -> UserDefaults {
        let name = "MacScrubTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        return defaults
    }

    @Test("Default values are correct")
    func testDefaultValues() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(store.exitKeyModifiers == [.command, .option, .control, .shift])
        #expect(store.timeoutDuration == 120)
        #expect(store.exitOnLidOpen == false)
    }

    @Test("Exit key modifiers can be updated")
    func testExitKeyModifiersUpdate() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        store.exitKeyModifiers = [.command, .shift]
        #expect(store.exitKeyModifiers == [.command, .shift])
    }

    @Test("Timeout duration can be updated")
    func testTimeoutDurationUpdate() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        store.timeoutDuration = 60
        #expect(store.timeoutDuration == 60)
    }

    @Test("Exit on lid open can be toggled")
    func testExitOnLidOpenToggle() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        store.exitOnLidOpen = true
        #expect(store.exitOnLidOpen == true)
    }

    @Test("Settings persist across store instances")
    func testPersistenceAcrossInstances() {
        let defaults = makeCleanDefaults()
        let store = SettingsStore(defaults: defaults)
        store.timeoutDuration = 60
        store.exitOnLidOpen = true
        store.exitKeyModifiers = [.command, .shift]

        let reloaded = SettingsStore(defaults: defaults)
        #expect(reloaded.timeoutDuration == 60)
        #expect(reloaded.exitOnLidOpen == true)
        #expect(reloaded.exitKeyModifiers == [.command, .shift])
    }

    @Test("Default language is system")
    func testDefaultLanguage() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(store.appLanguage == .system)
    }

    @Test("Selecting a language persists across instances")
    func testLanguagePersists() {
        let defaults = makeCleanDefaults()
        let store = SettingsStore(defaults: defaults)
        store.appLanguage = .chinese

        let reloaded = SettingsStore(defaults: defaults)
        #expect(reloaded.appLanguage == .chinese)
    }

    @Test("Selecting a language writes AppleLanguages")
    func testLanguageWritesAppleLanguages() {
        let defaults = makeCleanDefaults()
        let store = SettingsStore(defaults: defaults)
        store.appLanguage = .turkish
        #expect(defaults.stringArray(forKey: "AppleLanguages") == ["tr"])
    }

    @Test("Selecting System clears AppleLanguages override")
    func testSystemLanguageClearsOverride() {
        let defaults = makeCleanDefaults()
        let store = SettingsStore(defaults: defaults)
        store.appLanguage = .turkish
        store.appLanguage = .system
        // Clearing the override removes our explicit selection; the resolved value
        // then falls back to the system (which may be non-nil on localized machines).
        #expect(defaults.stringArray(forKey: "AppleLanguages") != ["tr"])
    }

    /// Reports whether mutating a setting notifies `@Observable`'s tracking — which is the
    /// difference between a stored property with `didSet` and a computed `UserDefaults`
    /// accessor. Only the former re-renders SwiftUI; both persist, so the round-trip tests
    /// above cannot tell them apart.
    ///
    /// The box exists because `onChange` is `@Sendable` and so cannot capture a local `var`.
    /// It is safe because `withObservationTracking` calls `onChange` synchronously on the
    /// thread performing the mutation, which here is this suite's MainActor.
    private func firesObservation(read: () -> Void, mutate: () -> Void) -> Bool {
        final class Box: @unchecked Sendable { var fired = false }
        let box = Box()
        withObservationTracking(read) { box.fired = true }
        mutate()
        return box.fired
    }

    @Test("Mutating exit-key modifiers notifies observers")
    func testExitKeyModifiersAreObservable() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(firesObservation(
            read: { _ = store.exitKeyModifiers },
            mutate: { store.exitKeyModifiers = [.command, .shift] }
        ), "exitKeyModifiers is not observable — did it become a computed property?")
    }

    @Test("Mutating the timeout notifies observers")
    func testTimeoutDurationIsObservable() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(firesObservation(
            read: { _ = store.timeoutDuration },
            mutate: { store.timeoutDuration = 60 }
        ), "timeoutDuration is not observable — did it become a computed property?")
    }

    @Test("Toggling lid-open exit notifies observers")
    func testExitOnLidOpenIsObservable() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(firesObservation(
            read: { _ = store.exitOnLidOpen },
            mutate: { store.exitOnLidOpen = true }
        ), "exitOnLidOpen is not observable — did it become a computed property?")
    }

    @Test("Selecting a language notifies observers")
    func testAppLanguageIsObservable() {
        let store = SettingsStore(defaults: makeCleanDefaults())
        #expect(firesObservation(
            read: { _ = store.appLanguage },
            mutate: { store.appLanguage = .turkish }
        ), "appLanguage is not observable — did it become a computed property?")
    }
}
