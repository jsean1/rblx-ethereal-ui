# V14 floating views, semantic palettes, and local shortcuts

**Status:** 13 integrated suites plus Blocks pass; scoped native Studio QA and exact-source performance evidence verified. Physical Ctrl+K is a known issue.

## Floating views

Tabs can opt into an independent native window using PopoutEnabled=true and a Build or BuildPopout callback. The source page is never reparented, cloned, selected or implicitly built. A floating view shares the UI palette/motion settings but has its own local widgets and one tab. Explicit Model sharing is caller-owned.

~~~luau
local reports = window:AddTab({
    Title = "Reports",
    IconName = "chart",
    PopoutEnabled = true,
    Build = function(tab)
        ui:Badge(tab.Content, {Text = "Local report"})
    end,
})
local floating, view = reports:PopOut()
if floating then floating:Focus() end
~~~

See [Popout_V14.md](Popout_V14.md) for lifecycle, six-window cap, dedicated BuildPopout(view, context), close/destroy ownership and shared keyboard focus.

The selected sidebar stripe is full 28px row height, two pixels wide and flush to the highlighted row's left/top edge. A single shared focused-window header Ctrl+K router supports both controls, tracks begin/end and native IsKeyDown, excludes processed/typing/capture/modal/hidden inputs and releases after the last window. Physical Studio shortcuts may intercept outside the running client; signal tests are not a physical input guarantee.

## Semantic custom palettes

~~~luau
local ui = UI.new({
    Theme = "Dark",
    Palette = {Primary = "#7C3AED", Border = "#374151"},
})
local ok, reason = ui:SetPalette({Primary = Color3.fromRGB(59, 130, 246)})
ui:ResetPalette()
~~~

Dark is the default. Explicit token patches are validated atomically; invalid input changes nothing. Defensive snapshots, scoped dependency-aware observers and selective actual color writes update visible and lazy components, including shared floating views and charts. Palette changes do not remount the interface or dispatch unrelated input callbacks. Custom image assets and literal color swatches preserve their actual hues. Separate UI instances remain isolated. Developer palettes require their own contrast validation; see [Themes.md](Themes.md).

## Local UI keybinds

~~~luau
local visible = ui:Switch(parent, {
    Title = "Preview visible",
    Value = true,
    Keybind = {Value = "F8"},
    OnChanged = function(value) preview.Visible = value end,
})
visible.Keybind:SetValue(Enum.KeyCode.F7)
~~~

Native keyboard and mouse capture for declared local UI actions and Boolean controls; conflicts, processed input, capture click suppression, held-key repeat, hidden/inactive windows, focused TextBox and modal state are guarded. One lazy shared keybind router per UI, released when the last binding goes away. Existing default Ctrl+K is reserved; chords and unsupported mouse/gamepad capture are not implemented. See [Controls.md](Controls.md) for API and input limitations.

## Structural evidence

13 integrated suites plus Blocks PASS, including native-object constructions, lazy popout building, no original page changes, existing-window focus with no duplicate allocation, native palette state and scoped key capture signal pathways. A ten-cycle popout structural fixture created 1,060 transient instances and retained zero GUI instances or connections, with 19.920ms total measured on that headless mock run. This is not device timing, native render, or a universal-performance claim.

## Native result and benchmark

Exact scoped native Studio QA passed 137/137 factories with zero extended failures and runtime issues. Native checks verified detached source/child single builds, zero unrelated builds, independent showcase MB3/F8 and preview state, zero retained object/connection delta and focus restoration; semantic chart-gradient update (142 actual property writes, zero created instances), no-op/reset; full-height selected stripe left offset 0, height 28 and width 2. Ten-round native startup fixture: eager median 37.3607 ms / 726 objects, lazy median 9.4439 ms / 231 objects, content median 9.617 ms / 246 objects. This is scoped engine/programmatic evidence, not physical input, screenshot parity, FPS, or a universal timing claim.

680 paired headless mounts were measured with all five equal-work initial object counts unchanged from V13; timings were mixed. See [Performance_V14.md](Performance_V14.md).

**Known issue (V14):** Ctrl+K did not work in a physical Studio test despite passing simulated input and native programmatic checks. Use the Quick Search button beside the avatar. A fix is in development for V15; physical keyboard behavior is not certified.
