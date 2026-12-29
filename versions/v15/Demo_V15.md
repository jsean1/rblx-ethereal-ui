# V15 showcase: per-action motion and avatar actions

V15 preserves the approved Ethereal Dark defaults, native window transitions,
all six detachable sections, palette and keybind controls, chart/gallery
behavior and the V13 full-viewport modal family.

## Developer-configured motion

The demo includes an optional developerMotion table at its entry point.
A developer can set UI-wide defaults or provide a per-window override:

    local ui = UI.new({
        Theme = "Dark",
        MotionDefaults = {
            Open = {
                Style = "Slide",
                Duration = 0.30,
                EasingStyle = "Cubic",
                EasingDirection = "Out",
                Direction = "Up",
                Distance = 56,
            },
        },
    })
    local win = ui:CreateWindow({
        Title = "Workspace",
        Motion = {
            Close = {Style = "Instant", Duration = 0},
            Minimize = {Style = "Outline", Duration = 0.28},
        },
    })

The six action keys are Open, Close, Minimize, Restore (from minimized),
Maximize, and Unmaximize (return to normal bounds). All support Slide, Outline
and Instant presets. EasingStyle uses Roblox's Linear, Sine, Quad, Cubic,
Quart, Quint, Exponential or Circular values; EasingDirection uses In, Out,
InOut. Slide takes an Up/Down/Left/Right travel direction and 0–160 pixel
distance. Duration is 0 (no animation) or 0.12–1.2 seconds, with validation by
the window API. Outline does not rely on a slide distance. Reduce motion
continues to override animated actions.

The default UI remains unchanged unless overrides are supplied. The runtime
methods GetMotionConfig(), SetMotionConfig(partial), and ResetMotionConfig()
read, update and restore the current window motion. Reset returns to the
configured UI-wide base and legacy defaults, not an unrelated visual theme.
See the Core motion documentation for exact validation and lifecycle.

## Live motion configurator and preview

Controls → Window motion contains one compact editor. Choose one of the
six actions, select a preset and easing, choose easing/slide directions,
then adjust duration and slide distance. Apply changes only that selected
action on the current window; Reset motion restores its default
configuration. The selected action's current settings are reloaded when
switching between actions.

The existing Menus & dialogs → Session settings drawer links to the actual
motion card (no nested dropdown inside a drawer). Its existing Preview
window animation action and the motion card's Preview transitions action use
one temporary preview per source window. This copies the configured
window's actual motion into a real disposable window, with Minimize,
Maximize/restore size and Close controls plus the usual header/restore
launcher. Close and reopen the preview to review entrance/exit without
closing the main showcase. Opening another preview while one exists updates
its config and returns the same child; closing a preview does not close the
source. A detached section edits only its own local window preferences.

## Avatar profile menu

The top-right avatar retains native identity and the session status dot.
The expanded profile menu adds a caller-defined Workspace member label
and three meaningful actions:

- **Appearance:** jumps to the actual Developer palette editor.
- **Keyboard shortcuts:** jumps to the real preview toggle and editable
  keybind, preassigned F8 in the main Controls view.
- **Session information:** displays read-only local role, current UI theme,
  reduced/configured motion state and selected view. It does not change
  account settings or permissions.

The demo configures the same owner-aware actions once per main or detached
window, via its SetProfileActions and SetProfileRole API. In a floating view,
navigation opens or focuses the appropriate detached Controls view rather
than changing the original application's selected tab. The label is only UI
presentation metadata; it grants no real Roblox permissions, role or
authentication.

A reusable caller action can be supplied without the showcase:

    win:SetProfileRole("Workspace member")
    win:SetProfileActions({
        {
            Id = "appearance",
            Label = "Appearance",
            IconName = "settings",
            Callback = function(owningWindow)
                owningWindow:SelectTab("Controls")
            end,
        },
    })

## Verification

The integrated structural Luau test exercises the motion editor buttons and
all six action settings independently, including a 0.45s Sine InOut Slide
with Right direction and 72px travel, separate Instant Close, Outline
Minimize, Left Restore, Instant Maximize, and Outline Unmaximize. A real
preview copies the configured source, does not duplicate on reopen, and
disposes independently on its configured Instant Exit. Reset restores the
default motion.

The profile tests activate the actual avatar and action row buttons, assert
that Appearance and Keyboard shortcuts navigate to the intended real
controls, verify a read-only Session information modal with local demo label
and full backdrop cleanup, and verify that a detached profile action stays
within its detached view. All previous V14 and V13 demo regressions remain.
The ETHEREAL_V15_READY marker waits for the native opening transition to
settle, including longer developer-configured Open durations; that delay is
not a startup-performance measurement. Rendered motion and physical input
need separate native Studio verification.

## Studio Quick Search fallback

Roblox Studio itself may consume Ctrl+K for its Clear Output command before
the experience receives the input. The showcase explicitly configures an
unmodified F4 fallback only when RunService:IsStudio() returns true.
Published/runtime play retains the normal Ctrl+K behavior and developers may
opt in to a different supported function key themselves. Click Quick Search
still opens the same palette. The Studio header hint reflects the configured
fallback.

The demo also opts into Studio-only aggregate shortcut diagnostics. These
counters distinguish recognized primary/fallback deliveries, actual opens
and closes, and blocked events; they do not store typed text or raw key
history. The structural regression verifies actual mock input routing:
F4 opens and closes the palette, a host-processed event is ignored, Ctrl+K
continues to work when delivered, and diagnostics report 1 primary and 4
fallback deliveries, 2 opens, 2 closes, and 1 processed block. This does not
guarantee that Studio or a user's OS delivers a particular physical key.
The V14 F8 toggle remains a configurable local demo keybind; Studio may
reserve some function keys, so use the editable binding or normal switch
if a physical key is intercepted.
