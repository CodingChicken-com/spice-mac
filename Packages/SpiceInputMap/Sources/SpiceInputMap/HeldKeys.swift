// SPDX-License-Identifier: MIT
import Foundation

/// Tracks which non-modifier keys the guest currently believes are pressed.
///
/// AppKit never delivers `keyUp` to a view for a key that was pressed while ⌘ was
/// held: `NSApplication.sendEvent` swallows it. Forwarding the press without ever
/// sending the release leaves the key down in the guest, whose keyboard driver then
/// auto-repeats it. The tracker lets the caller release those keys when ⌘ comes up,
/// and makes a release idempotent so a late or duplicate `keyUp` is harmless.
public struct HeldKeys {
    private var held: Set<UInt16> = []
    private var pressedWithCommand: Set<UInt16> = []

    public init() {}

    public var isEmpty: Bool { held.isEmpty }

    public func contains(_ keyCode: UInt16) -> Bool { held.contains(keyCode) }

    public mutating func press(_ keyCode: UInt16, commandDown: Bool) {
        held.insert(keyCode)
        if commandDown {
            pressedWithCommand.insert(keyCode)
        } else {
            pressedWithCommand.remove(keyCode)
        }
    }

    /// Returns whether a release should be sent: false when the key isn't held,
    /// so a second `keyUp` for the same press sends nothing.
    public mutating func release(_ keyCode: UInt16) -> Bool {
        pressedWithCommand.remove(keyCode)
        return held.remove(keyCode) != nil
    }

    /// The keys pressed under ⌘ that are still held, which AppKit will never send
    /// a `keyUp` for. They are forgotten here; the caller sends their releases.
    public mutating func commandReleased() -> [UInt16] {
        let stranded = pressedWithCommand.intersection(held).sorted()
        held.subtract(stranded)
        pressedWithCommand.removeAll()
        return stranded
    }

    public mutating func removeAll() {
        held.removeAll()
        pressedWithCommand.removeAll()
    }
}
