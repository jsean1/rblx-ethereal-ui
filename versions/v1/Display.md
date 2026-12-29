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
| Badge / Kbd | Text or Label, Variant (default/secondary/blue/primary/emerald/amber/rose/muted), Dot | SetText(text), SetVariant(variant); compact status pill or keycap. |
| Breadcrumb | Items (strings or label records), OnChange(index,item) | Selectable path segments. |
| Chip | Text or Label, Active, OnChange(active), OnClick(active), OnRemove | SetText(text), SetActive(boolean), GetActive(), SetVariant(variant); separate removal target. |
| Card | Title, Description, Content | Body container; Content accepts string, GuiObject, or function(parent). An existing GuiObject passed here moves under Body. |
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
| Table | Columns (labels or {Key,Label}), Rows (arrays or keyed records), RowHeight | SetRows(rows). Static table; paginate large datasets before rendering. |
| Tabs / Stepper | Items, DefaultIndex, Variant (segmented/underline/pill), Linear (Stepper click restriction), OnChange(index,item) | Select(index), SetPage(index), GetPage(), Previous(), Next(), Body. Each item can be Disabled and Content mounts on first selection. Stepper marks earlier steps complete. |
| Tooltip | Label, Text, Delay (0.25s), Width (220), Side (top/bottom), Inline | SetOpen(boolean); delayed hover/gamepad hint, activation toggles immediately; floating overlay constrains coordinates to the canvas and repositions on changes. Inline mode also available. |
| Timeline | Items (Title/Label, Description/Content) | Ordered vertical sequence. |
| EmptyState | Title, Description, Action (button label), OnAction | Centered empty-state panel with optional action. |
| DescriptionList | Items ({Term,Value}, {Label,Value}, or two-element arrays) | Term/value pairs accommodate wrapping. |

**Lifecycle and performance.** Content renderer functions run synchronously only when first needed and should not yield. Tabs revisit the same panel rather than rebuilding it, retaining state until Destroy. Table updates replace the old rows; do not call SetRows every frame. The default controls perform no per-frame polling. Avatar images are the caller's assets; latency depends on Roblox asset delivery. Unicode glyph coverage, focus, clipboard shortcuts, and text wrapping should be checked on target devices.

Reference feature notes: [Avatar](https://ethereal-ui.js.org/components/avatar), [Badge](https://ethereal-ui.js.org/components/badge), [Chip](https://ethereal-ui.js.org/components/chip), [Tabs](https://ethereal-ui.js.org/components/tabs). Native Roblox color tokens and status dots approximate the web styles; variant behavior is not a literal React/CSS or ARIA implementation.
