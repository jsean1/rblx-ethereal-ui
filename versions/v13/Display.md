# Display, navigation, and containers

All constructors accept a Luau options table. All handles expose `Root` (a Roblox GuiObject) and `:Destroy()`. Parent a new widget to an exposed `Body` to nest it. Public labels are plain text, not rich text. Navigation indices are one-based. Example option records:

```luau
local cardOptions = {Title = "Inventory", Description = "Locally displayed items"}
local tabsOptions = {
    Items = {
        {Label = "Overview", Content = "Your items at a glance."},
        {Label = "Details", Content = function(parent)
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 0, 32)
            label.Text = "Mounted on first visit."
            label.Parent = parent
        end},
    },
    DefaultIndex = 1,
    OnChange = function(index, item) print(index, item.Label) end,
}
```

| Constructor | Options | Handle / behavior |
|---|---|---|
| Alert | Title, Description or Text, Variant (info/success/warning/danger/error), Dismissible, OnDismiss | Themed heading and dismissible inline message. |
| Announcement | Alert options plus Action (button label), OnAction | Inline notice with a call to action. |
| Avatar | Name, Initials/Fallback, Image (Roblox asset URI), Size (16–160 or xs/sm/default/lg/xl), Tint (neutral/blue/emerald/amber), Status (none/online/busy/away/offline), Items (avatar option records), Max (group limit) | Circular image or initials, status marker, grouped overlapping avatars with overflow count. SetStatus(status) for a single avatar. Roblox has no photo URLs or automatic remote avatar fetch here. |
| Badge / Kbd | Text or Label, Variant (default/secondary/blue/primary/emerald/amber/rose/muted), Dot, Inline | SetText(text), SetVariant(variant); compact status pill or keycap. |
| Breadcrumb | Items (strings or label records), OnChange(index,item) | Selectable path segments. |
| Chip | Text or Label, Active, OnChange(active), OnClick(active), OnRemove | SetText(text), SetActive(boolean), GetActive(), SetVariant(variant); separate removal target. |
| Card | Title, Description, Content, Eyebrow/Kicker, Icon, Padding, Separated, Footer, Action, OnAction | Layered Header and Body, optional Footer, separated with subtle rules. Content accepts string, GuiObject, or function(parent). An existing GuiObject passed here moves under Body. |
| Spinner | Animate (false by default) | Start(), Stop(); one native tween only while running; Stop when hidden. |
| CopyButton | Text, Label, OnSelect(text) | SetText(text), Field. Selects text in a native TextBox; user presses Ctrl/Cmd+C or uses platform copy. This is not a programmatic clipboard write. |
| AspectRatio | Ratio (default 16/9), Content | Body, SetRatio(number); native aspect constraint. Provide a sized parent. |
| Collapsible | Title/Label, Open, Content, OnChange(open) | Body, SetOpen(boolean), IsOpen(). Content created once, on first expansion. Chevron has a short reduced-motion-aware tween; body visibility changes immediately rather than clipping interactive content. |
| Accordion | Items (Title, Content/Description), DefaultIndex, Multiple, OnChange(index,open) | Sections array of Collapsible handles. Closing a sibling also emits its change. |
| Carousel | Items, DefaultIndex, Loop, Dots (default true), OnChange(index,item) | SetPage(index), GetPage(), Previous(), Next(), Body. Manual navigation and clickable indicators for 1–20 items; no autoplay or swipe gestures. |
| Divider | Thickness | Single themed rule. |
| Pagination | Pages, Page, Loop, OnChange(index) | SetPage(index), GetPage(). For page numbers without content. |
| Progress | Value, Max (default 100), Circular | SetValue(value). Circular uses 24 segments and numeric percent; linear uses a single fill. |
| Skeleton | Lines, LineHeight | SetLoading(boolean). Static placeholders, no permanent shimmer loop. |
| Table | Columns (labels or {Key,Label,Tone,Align,Weight,Format}), Rows (arrays or keyed records), RowHeight, MaxHeight, Sortable, Striped, Caption, ShowCount, Query, EmptyText, OnSort(index,ascending) | SetRows(rows), GetRows(), SortBy(index,ascending,silent), SetQuery(text), GetQuery(), VisibleCount, Header, Body. Distinct header, alternating body rows, optional constrained vertical scrolling, stable sortable rows, formatted case-insensitive filtering and count caption. Paginate large datasets before rendering. |
| Tabs / Stepper | Items, DefaultIndex, Variant (segmented/underline/pill), Linear (Stepper click restriction), OnChange(index,item) | Select(index), SetPage(index), GetPage(), Previous(), Next(), Body. Each item can be Disabled and Content mounts on first selection. Stepper marks earlier steps complete. |
| Tooltip | Label, Text, Delay (0.25s), Width (220), Side (top/bottom/left/right), Inline | SetOpen(boolean), IsOpen(), SetText(text), Trigger, Hint; delayed hover/gamepad hint, activation toggles immediately; floating overlay flips at edges, constrains coordinates to canvas, repositions on resize, closes if ancestor is hidden, detached or scrolled out of view. Inline mode also available. |
| Timeline | Items (Title/Label, Description/Content, Time, Variant) | Ordered vertical sequence with themed status markers and connecting rules; Events contains row frames. |
| EmptyState | Title, Description, Action (button label), OnAction | Centered empty-state panel with optional action. |
| DescriptionList | Items ({Term,Value}, {Label,Value}, or two-element arrays), Inline, Divided | Term/value pairs accommodate wrapping, optional right-aligned inline values and separators. False/zero display as values. |

**Lifecycle and performance.** Content renderer functions run synchronously only when first needed and should not yield. Tabs revisit the same panel rather than rebuilding it, retaining state until Destroy. Table updates replace the old rows; do not call SetRows every frame. The default controls perform no per-frame polling. Avatar images are the caller's assets; latency depends on Roblox asset delivery. Unicode glyph coverage, focus, clipboard shortcuts, and text wrapping should be checked on target devices.

Reference feature notes: [Avatar](https://ethereal-ui.js.org/components/avatar), [Badge](https://ethereal-ui.js.org/components/badge), [Chip](https://ethereal-ui.js.org/components/chip), [Tabs](https://ethereal-ui.js.org/components/tabs). Native Roblox color tokens and status dots approximate the web styles; variant behavior is not a literal React/CSS or ARIA implementation.

## V2 dark visual treatment and Studio acceptance checks

The V2 display system uses distinct elevated headers, restrained border rings, semantic low-opacity badge colors, compact labels, stronger title/body hierarchy, horizontal breadcrumbs, alternating table rows and overflow scrolling. It uses the core's semantic dark palette, avoiding fixed white backgrounds. See Roblox's native [UI styling](https://create.roblox.com/docs/ui) and [ScrollingFrame](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame), Ethereal's catalog, and Linoria's public [readme](https://github.com/violin-suzutsuki/LinoriaLib) for the general groupbox/scrolling interaction patterns. No implementation from the latter was imported.

Native Studio verification (manual, not claimed executed):
1. Mount a Card with Eyebrow, Title, Description, Content and Footer. Verify clear header rule, 12 px content inset and no clipping at narrow width.
2. Put three Inline badges (emerald, amber, rose) under a horizontal list. Verify distinct tinted pills and dot markers.
3. Make a sortable table with Columns={{Key="Name",Label="Name"},{Key="Score",Label="Score",Align="right"}}, Rows={{Name="B",Score=10},{Name="A",Score=2}}, MaxHeight=80. Click Score twice. Assert table:GetRows()[1].Score == 2 ascending and == 10 descending, and verify scrolling reveals remaining rows without moving the header.
4. Make 6 tabs of long labels; ensure horizontal scroll reaches the final tab, and its content persists after selecting an earlier tab and returning. Set Scrollable=true to force scrolling with fewer than four tabs.
5. Test collapsible and button focus with keyboard/gamepad as well as mouse. Check narrow mobile viewport, local no-network mounting, and destruction of native instances.

Limitations: the table sorts the local visible dataset only and mixed cell types place numbers before text in ascending order; explicit columns are recommended. AutomaticSize and ScrollingFrame layout are engine-level features and must be visually checked in Studio. Exact web layout/pixel equivalence is not asserted.


### Extended V2 notes

Table column Weight is a positive relative share, clamped to 0.1–20; Align can be left/right/center; Format(value,row) may return display text (formatters should be deterministic and non-yielding). SetQuery matches displayed strings literally, case-insensitively. Sorting uses raw values, preserves relative order of ties, and keeps NaNs at the end; ascending places numeric values before text, descending reverses group order. SetRows never calls OnSort while preserving sort state. GetRows returns an array copy of sorted records (record tables themselves are not cloned). Header and body column widths are aligned with the dedicated scrollbar inset for MaxHeight. Use DataTable for server-style pagination, multi-select, column management and larger datasets.

Tooltip visibility monitors ancestor state only while the floating overlay is open and removes those temporary listeners when closed/destroyed. It responds to visibility, resize, scrolling via position changes, and reparenting; no per-frame polling. Tooltips do not display arbitrary rich UI content, and they are not a literal Radix implementation. Native Studio should be used to verify final clipping, touch activation, and layout at unusual viewport sizes.

Acceptance regression: compile Display.luau with Luau CLI; run tests/run_display.py against the rebuilt bundle. The structural test now covers stable equal-key sorting, mixed numeric/text sorting, formatted case-insensitive query, no callback on SetRows, dynamic column count, footer card structure, terminal timeline connector visibility, and tooltip close/reopen on a hidden ancestor. Structural tests do not emulate actual GUI layout or render output. QA2 Studio geometry reconstructions were inspected (not photographs or screenshots); final typography, scrolling, and native hover still warrant a fresh actual-engine check after rebundling.

### V3 display density and layout

- Cards use 12px padding and 8px body rhythm; headings have a medium weight for a flatter hierarchy.
- Badge, chip, and Kbd shells use a compact 20px height and 11px typography; the row remains 24px. Use `Width=96` on a badge when state changes must not move adjacent content. That optional width truncates long values rather than overflowing the reserved cell. `Inline=true` still enables intrinsic row width.
- Tables use 32px header/row heights by default (rows minimum 28px), 8px cell insets, and explicit cell layout order; a centered column's header and data align identically. Cell text truncates within its assigned share. Set `RowHeight` to customize vertical density and column `Weight` to preserve important columns.
- Tabs and steppers default to horizontally scrollable navigation, so narrow windows or long labels do not squeeze every tab equally. Set `Scrollable=false` to opt into evenly divided tabs.
- Structural tests cover state, stable sorting and cleanup, not actual rendered text sizing.

### V5 rounded surfaces and interaction checks
- Card, alert and other standalone panels: 16px corners. A single inset at the card root aligns transparent header/body/footer and interior separators; content does not paint rectangular sections over curved outer edges. `Padding` applies to the whole card.
- Table: 16px outer corners with an 8px inset; 10px rounded header, striped rows and caption, transparent normal rows. This keeps corner pixels visible without relying on UICorner to mask descendant objects.
- Buttons and navigation segments: 10px roundness; segmented background 14px, four-pixel inset; badges remain 20px pills. Small keyboard tags are 6px. Native [Roblox appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers) and [UICorner](https://create.roblox.com/docs/reference/engine/classes/UICorner) are the implementation basis.
- Breadcrumb has selected-state `GetIndex()`, `SetIndex(i)`, `Buttons`, and honors disabled segments. Chips toggle on activation even without callbacks; optional `Disabled` prevents toggle/remove. `Trigger` and `RemoveButton` are exposed when appropriate for input testing. Disabled collapsibles and accordion sections are visually/input disabled. Linear steppers enforce the next-step limit in both click and programmatic selection.

### V6 measured Ethereal dark refinement

- Standalone display panels have a 14px radius, a restrained 1px border and transparent sections. Card padding responds once per width class: 20px at width ≥360px, 14px below; explicit `Padding` always wins. Body gaps remain 8px and section gaps 12px. Cards use 14px semibold, 20px line-height titles and 12px muted subtitles with a 16px line-height baseline. These values are native adaptations of measured Ethereal dashboard styles, not a CSS rendering claim.
- Compact display actions are 12px type, 8px corners and 32px high. Hover uses a neutral stronger border, and keyboard focus uses the primary border; shared interaction subscriptions are reused.
- Tables keep a 14px outer radius and a 12px inset. Header and footer are transparent against the card; the inset separator, optional softly rounded stripes and aligned data preserve the reference's hierarchy without individually framing every row.
- Reference: [Ethereal dark dashboard preview](https://ethereal-ui.js.org/#templates) shows 13.5px web card radii, 20px insets and semibold 14px section headings. Roblox implementation rounds that radius to 14px and adapts card padding for smaller in-game windows.

### V7 restrained interaction and vector icons

- Breadcrumb separators and collapsible chevrons are native, low-object line glyphs rather than font-dependent Unicode symbols. Collapsible arrows retain their existing tween and reduced-motion behavior.
- Segmented tabs have a modest neutral border on the selected segment only; underline and pill variants avoid extra surrounding outlines. Keyboard focus has a visible primary stroke while an ordinary hover uses the shared neutral treatment. These are based on the [Ethereal dark dashboard preview](https://ethereal-ui.js.org/) and [official Roblox UI appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers).
- Animated spinners remain static when the library's reduced-motion option/default is enabled; this uses the same setting as other controls instead of running an autonomous looping tween by default.

### V8 action surfaces

Ethereal's upstream [button primitive](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/button.tsx) specifies 32px small controls, medium 12px labels, 10px horizontal padding, neutral accent hover for outline and ghost, and primary/destructive 90%-opacity hover. The native Display actions retain 32px compact buttons and match these semantic surfaces: outline uses a single border, ghost/primary remove idle outlines but show the accent focus edge, and short compact actions use a bounded measured intrinsic width. Empty-state action is centered; pagination/carousel arrows are fixed 32px square native line icons instead of variable-width bars, and disabled arrow icons dim. The shared press feedback is opt-in solely for action buttons, creates gesture-only release/focus/destruction listeners, does not change geometry or dispatch a click, and preserves Roblox's [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Activated) as the actual action event.

### V8 focused low-weight evidence

Run `python3 tests/run_display_perf.py /path/to/luau`. To compare another exact Core/Display source snapshot, pass its directory as a second argument. A deterministic structural fixture (12 read-only columns × 30 rows, twelve identical normalized filter calls, 2,000 primary hover pairs and 2,000 pressed color resolutions) measured:

| Metric | V8 before | V8 optimized |
|---|---:|---:|
| Created/live instances, read-only table | 854 | 830 |
| Tracked table event connections | 84 | 0 |
| Newly created instances across 12 unchanged-query calls | 4,764 | 0 |
| Color3.new calls across 2,000 primary hover pairs | 2,000 | 1 |
| Color3.new calls across 2,000 pressed color resolutions | 4,000 | 1 |

Static headers are visually identical native labels rather than disabled interactive buttons; sortable headers still use real buttons. Column shares are computed once per render, identical normalized queries skip reconstruction, and semantic hover/press values are lazily cached and invalidated upon relevant token changes. These are **allocation/connection counts in the structural mock**, not Roblox startup timings or FPS claims. Teardown and the existing functional regressions remain mandatory.

## V13 upstream fidelity audit (Badge, Chip, Kbd, Tabs, Progress)

The current public Ethereal [components index](https://ethereal-ui.js.org/components) and live [Badge](https://ethereal-ui.js.org/components/badge), [Chip](https://ethereal-ui.js.org/components/chip), [Kbd](https://ethereal-ui.js.org/components/kbd), [Tabs](https://ethereal-ui.js.org/components/tabs), [Card](https://ethereal-ui.js.org/components/card) and [Progress](https://ethereal-ui.js.org/components/progress) documentation were revisited. Their official [badge](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/badge.tsx), [kbd](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/kbd.tsx), [tabs](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/tabs.tsx), [card](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/card.tsx) and [progress](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/progress.tsx) sources establish specific differences from the earlier Roblox port.

- Badge and chip were previously rendered as the same visual shape and most color variants were approximated. The native Badge now has a 6px rounded rectangle, 12px medium label, 8px horizontal inset, 6px accessory gap and source-matched semantic solid/tinted/transparent variants (including glow, outline and mono). The status dot uses the foreground for solid primary. Chip remains rounded but active selection is a subtle primary tint and border rather than solid blue. Existing 20px shells/24px rows and optional fixed width are preserved for compact Roblox layouts. Kbd has native neutral/outline/solid states and optional xs/sm/md sizes; omitted size retains compact 20px height. Its typography and badge mono use the native Code font.
- Segmented tabs now use a 36px container, 4px inset/gap, 8px rounded group and 28px trigger. Underline uses the 24px source gap; pill/pills uses 6px gap and restrained primary active tint, rather than flat solid blue. The existing scroll and disabled/lazy content behavior remains. Selecting while hovered now repaints the actual selected state on mouse exit, avoiding the previous stale transparent active tab. Keyboard focus remains an explicit outline.
- The upstream Progress playground exposes size, semantic color, label and percent visibility. Native linear tracks now support size sm/default/lg (6/8/12px), variants blue/indigo/emerald/amber/rose/white, optional Label, ShowValue, and GetValue(). A header exists only if requested. Circular uses a 48px default with optional numeric Size/StrokeWidth, native 24 tangent segments and percent label; unlike the web SVG, progress advances in 24 bounded segments. There are no newly allocated GUI objects on steady updates.
- The upstream full card uses larger section padding (24px) and an 18px title; the compact approved dashboard card remains responsive 14/20px, title 14px semibold. A caller can explicitly supply Padding=24. Do not interpret Roblox-native compact adaptation as exact CSS or pixel rendering parity.

Structural fixture checks existing Display behavior, actual native semantic tokens, badge variants, Kbd states, 36/28px segmented geometry, hover-selection release, progress size/labels and circular color/fraction. One hundred value/variant/navigation update cycles allocate zero additional GUI instances. These tests do not measure live GPU rendering or establish a screenshot match; native QA remains separate.
