# V14 showcase: popouts, semantic palette and keybinds

All earlier showcase pages, modal full-viewport coverage, chart switching,
window visibility transitions and the lazy chart/component previews remain.
V14 adds three developer-facing features demonstrated with real local state.

## Detachable tab views

All six showcase sections opt in to the window's popout feature:
Overview, Controls, Menus & dialogs, Charts, Workflows and Components.
A detached view mounts the same section builder in its own child window;
it is not a screenshot or a second copy of the entire application.
These builders use their provided tab.Window for window-specific actions
rather than implicitly changing the original main window.

- The original view remains available, with its own local widget values.
- Opening a detached Overview, Charts or Workflows creates its own chart,
  selection, progress and local data models.
- Detached Controls uses its own compact navigation preference and icon
  settings. Its preview shortcut starts unbound to avoid conflicting with
  the main view's F8.
- A detached view's cross-section action opens the related detached section
  instead of changing the original main window's selected tab.
- The semantic palette and Reduce motion setting are intentionally shared
  within the UI session, so visual preferences are consistent across both.
  Local notifications and dialogs use the single existing UI portal.
- The ordinary close action applies to the temporary child, not the source
  tab or whole application.

In reusable code, opt in per tab using PopoutEnabled=true when adding it.
Use the supplied detached tab and its Window in Build or BuildPopout.
If the original Build function captures state intended only for your main
window, provide an explicit BuildPopout(view, context) instead. Do not capture
the main window for detached-specific actions unless the action really is meant
to target it. Window and tab handles support PopOutTab and PopOut, respectively.
See the window API documentation for supported context, lifecycle and limits.

## Developer palette configuration

At the top of the demo script, developerPalette is an optional override table.
For example:

    local developerPalette = {
        Primary = "#8B5CF6",
        Chart1 = Color3.fromRGB(139, 92, 246),
    }
    local ui = UI.new({
        Theme = "Dark",
        Palette = developerPalette,
        Name = "MyShowcase",
    })

Omitted semantic colors use the Ethereal Dark defaults. The demo ships with an
empty override table, retaining the approved default dark appearance. Only
known role names and valid Color3 or six-digit hexadecimal values are
accepted.

Controls → Developer palette exposes all semantic role names through a
searchable selector and a native ColorPicker. Drag or choose a pending color,
then Apply color commits the selected role to the actual current UI, including
already-mounted views and future components. The pending choice alone does
not mutate the global palette. Reset dark restores the exact Ethereal Dark
defaults (not the initial custom configuration). Nothing persists beyond
this local UI session unless the developer supplies their own storage.

The example uses UI:GetDefaultPalette(), GetPalette(), SetPalette(partial),
ResetPalette() and scoped ObservePaletteChanged callbacks. Quick Search
can find the Developer palette card.

## Click-to-bind preview toggle

Controls → Preferences has a real Show color preview Switch with an inline
Keybind. The default F8 toggles the existing local color preview, in either
direction, without polling, macros, external input or gameplay effects.
Click the displayed key then press another supported key to change it.
Pressing the new key is a binding action only; subsequent presses operate
the switch. The old key no longer triggers. The small clear button unbinds
the shortcut; the regular switch remains usable.

Focus on a text box, conflicting shortcuts and unavailable controls are
handled by the keybind implementation. Detached Controls is unbound by
default, allowing its developer to choose an independent shortcut. The
component explorer also contains an unbound Keybind example to try capture
and activation without a predefined global assignment.

The primary example is configured directly on the real Switch:

    local switch = ui:Switch(parent, {
        Title = "Show preview",
        Value = true,
        Keybind = { Value = "F8" },
        OnChanged = function(visible)
            preview.Visible = visible
        end,
    })
    local bind = switch.Keybind

The V14 readiness marker waits for the main window entrance to settle.
The regression simulates actual key-capture/button and input events to verify
F8 → F7 rebind, retiring F8, no activation during capture, actual switch and
preview state, and suppression while typing. The palette tests use actual
Apply/Reset button activations and prove that two semantic role updates
recolor the existing window without replacing it, then restore Dark.
These are structural tests, not GPU or physical keyboard measurements.

The integrated detached-view test activates the real Overview popout button,
then opens each of the six real tab builders through the public API. It
verifies one child per source, no change to the original selected tab, a
different chart/table model, independent Controls switch and image state,
independent menu selection, chart gallery selection, workflow task model and
component preview. Palette changes intentionally update both existing window
roots, and destroying each child leaves the original window untouched. The
source's popout trigger appears next to the expanded navigation row. Compact
navigation retains access through Quick Search's floating-view actions.
All V13 regression cases and final instance cleanup also passed.

**Known issue (V14):** Ctrl+K did not work in a physical Studio test despite passing simulated input and native programmatic checks. Use the Quick Search button beside the avatar. A fix is in development for V15; physical keyboard behavior is not certified.
