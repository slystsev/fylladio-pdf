import Carbon.HIToolbox
import FylladioCore

/// Maps a physical key to the character it types on the user's ASCII-capable layout (ABC, US…),
/// whatever layout is active. Lets single-key tool shortcuts work in Greek, Russian and similar layouts.
enum KeyLayout {
    static func asciiCharacter(for keyCode: UInt16) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var length = 0
        let status = data.withUnsafeBytes { raw -> OSStatus in
            guard let layout = raw.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return -1 }
            return UCKeyTranslate(layout, keyCode, UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()),
                                  OptionBits(kUCKeyTranslateNoDeadKeysBit), &deadKeys, chars.count, &length, &chars)
        }
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: chars, count: length).lowercased()
    }
}

/// Each text tool keeps its own keyboard language: starting a note switches to the one last used with that
/// tool, and finishing it records the language and switches back to the one active before the note.
enum TextInputLanguage {
    private static let storeKey = "Fylladio.textInputSources"

    /// The active keyboard input source ID. Replaced in the self-test so it never touches the real keyboard.
    static var current: () -> String? = {
        guard let s = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let p = TISGetInputSourceProperty(s, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
    }
    /// Selects an enabled keyboard input source by ID.
    static var select: (String) -> Void = { id in
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
              let s = list.first else { return }
        TISSelectInputSource(s)
    }

    private static var stored: [String: String] {
        get { FylladioDefaults.shared.dictionary(forKey: storeKey) as? [String: String] ?? [:] }
        set { FylladioDefaults.shared.set(newValue, forKey: storeKey) }
    }

    /// Called when a note editor opens. Returns the source to restore afterwards.
    static func begin(toolID: String) -> String? {
        let before = current()
        if let want = stored[toolID], want != before { select(want) }
        return before
    }

    /// Called when the note editor closes.
    static func end(toolID: String, restore before: String?) {
        guard let now = current() else { return }
        stored[toolID] = now
        if let before, before != now { select(before) }
    }
}
