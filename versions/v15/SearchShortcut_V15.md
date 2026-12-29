# Quick Search shortcut in Studio

Ctrl+K remains the normal experience shortcut. Roblox Studio also assigns Ctrl+K to [Clear Output](https://create.roblox.com/docs/studio/output). Roblox's documented [Respect Studio shortcuts when game has focus](https://create.roblox.com/docs/release-notes/release-notes-313) setting can intercept a host shortcut before the experience receives it; no LocalScript can act on an event never delivered. We do not change Studio's settings or intercept global Roblox/Studio actions.

For Studio review the showcase opts in to unmodified F4 as a fallback. The [official testing shortcuts](https://create.roblox.com/docs/studio/testing-modes) list F5/F7/F8 rather than standalone F4. This is not a guarantee against customized host/plugin shortcuts. Click the Quick Search button if neither key is delivered. In a published game the showcase keeps Ctrl+K without the added Studio fallback.

```luau
local ui=EtherealUI.new({
    SearchFallbackKey="F4", -- opt-in function key F1–F12 (or native Enum.KeyCode); false/nil disables
    SearchShortcutDiagnostics=true, -- opt-in only works in Studio
})
print(ui:GetSearchFallbackKey())
local results=ui:GetSearchShortcutDiagnostics()
ui:SetSearchShortcutDiagnostics(false)
```

The header hint shows Ctrl K / F4 in full-width mode if configured. Narrow modes retain keyboard routing and trigger icon. The configured fallback key is reserved from the library's local Keybind controls, not from other experiences or the OS. Both routes require actual UserInputService delivery; no ContextActionService sink. Already processed input, other modifiers, focused unrelated text inputs, other modal, keybind capture, Core menu and moving/hidden windows are not overridden. Ctrl+K/F4 can close the currently open search through valid unprocessed events; Escape also closes it.

The optional Studio-only diagnostics retain only aggregate outcomes for recognized Ctrl+K or configured fallback actions, not text, unrelated keys, raw events, timestamps, clipboard or usernames. GetSearchShortcutDiagnostics returns a defensive counter snapshot; disabling clears it. Counters distinguish delivered, opened/closed, processed, typing, modal, capture, motion, Core menu, and unavailable focused window. If a physical Ctrl+K press yields no PrimaryDelivered increment while F4 works, the likely boundary is host interception or lost game focus, not library routing. Current user-reported V14 physical failure was not logged, so the precise delivery path is unverified.

Dedicated controlled event-routing tests verify both accepted shortcuts, processed and focused-text blocking, other modal, key capture, movement lock, Core menu, extra modifiers, no counters for unrelated keyboard events and default non-reservation. Native Studio programmatic checks passed; structural mock results are not hardware evidence.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.
