# V15 — Native motion, profile actions and shortcut fallback

**Status:** exact production source and scoped native/structural QA verified; physical hardware delivery not independently verified.

## Configurable window motion

All six independent actions (Open, Close, Minimize, Restore, Maximize, Unmaximize) accept validated Slide, Outline and Instant styles. Durations, native easing, travel direction and distance are independent. UI-wide MotionDefaults and window Motion settings resolve with legacy duration options; reduced motion wins. SetMotionConfig merges atomically, GetMotionConfig returns defensive snapshots, and ResetMotionConfig restores the resolved default.

~~~luau
local ui = UI.new({
    Theme = "Dark",
    MotionDefaults = {
        Open = {Style = "Slide", Duration = .36, EasingStyle = "Cubic"},
        Close = {Style = "Instant"},
    },
})
local window = ui:CreateWindow({Motion = {Minimize = {Style = "Outline"}}})
window:SetMotionConfig({Maximize = {Style = "Slide", Direction = "Up"}})
~~~

See [WindowMotion_V15.md](WindowMotion_V15.md) for exact validation bounds, lifecycle and structural tests. Slide moves native content with fixed size where applicable; Outline is a temporary outline, not an actual full-content fade. No full-window texture grouping or perpetual frame polling is introduced.

## Native profile menu

The LocalPlayer identity header, actual thumbnail/fallback initials and status dot are retained. Optional ProfileRole and ProfileActions metadata allow actual developer-defined callbacks after menu dismissal. Use SetProfileRole, SetProfileActions and the matching getters, OpenProfileMenu, CloseProfileMenu and IsProfileMenuOpen. The library default is identity-only; showcase Appearance, Keyboard shortcuts and Session information run local, owner-aware actions, not real account/security changes. See [Profile.md](Profile.md).

## Quick Search input boundary

V14's physical Ctrl+K test failed despite synthetic input passing. Studio's own Clear Output shortcut can intercept Ctrl+K before the running experience receives it. V15 supports a configurable fallback key on UI.new (SearchFallbackKey, F1–F12 or false) and the showcase selects F4 only in Studio. Runtime default Ctrl+K behavior remains; visible Quick Search is the reliable clickable fallback. Aggregate diagnostic counters are opt-in and do not record typed text or raw keys.

~~~luau
local ui = UI.new({
    Theme = "Dark",
    SearchFallbackKey = game:GetService("RunService"):IsStudio() and "F4" or nil,
})
~~~

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted. The demo and structural tests describe simulated routes separately from native programmatic behavior.

## Verification gates

- Confirm exact standalone module and showcase source digests.
- Run integrated Luau structural tests, including all action/style combinations, profile lifecycle and independent callbacks, and F4/Ctrl+K route/gate behavior.
- Run scoped native Studio tests and report exact fixture coverage, geometry and timings.
- Compare identical paired workloads against V14; report measured opt-in overhead and limitations without implying universal performance.
- Record physical shortcut success or failure separately; do not infer physical hardware delivery from synthetic signals.

[Showcase](Demo_V15.md) · [Motion](WindowMotion_V15.md) · [Profile](Profile.md)

## Scoped release evidence

Exact scoped native Studio QA passed 137/137 factories with all extended assertions passing and zero runtime issues. Production module SHA-256 0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453, 482,024 bytes. Ten-round native startup fixture: eager median/p95 38.1154/45.2262 ms (726 objects), lazy 9.6281/10.4205 ms (231 objects), and content 9.9338/12.2119 ms (246 objects). Lazy median is 74.74% lower and initial objects 68.18% fewer than eager on this same fixture. Equal-work V14/V15 structural benchmark: 680 measured mounts, identical startup descendants and connections across all five fixtures, mixed timing results. No universal speed, FPS or rendering claim.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.
