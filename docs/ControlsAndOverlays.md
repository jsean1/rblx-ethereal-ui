# Controls, display components and overlays — V15 developer reference

This is a source-checked reference for the **V15** native Luau library, not a
React compatibility guide. It covers the 61 canonical factories implemented in
the Controls (20), Display (25), and Overlays (16) modules, plus their public
aliases. The archived implementation notes contain additional dimensions and
release-specific tests:

- [V15 Controls](../versions/v15/Controls.md) · [Display](../versions/v15/Display.md) · [Overlays](../versions/v15/Overlays.md)
- [V15 showcase](../versions/v15/Demo_V15.md) · [V14 palette, popouts and keybind examples](../versions/v14/Demo_V14.md) · [V13 modal and numeric examples](../versions/v13/Demo_V13.md)

Use [V15 source](../versions/v15/EtherealUI.luau) as the authority when migrating
from an older release. This guide intentionally distinguishes ordinary setters
from callback-triggering operations and native UI from application-owned work.

## Common conventions

- Public factories use `ui:Component(parent, options)`, or
  `ui:Create("Component", parent, options)`. The internal context argument is
  supplied by the library, not your calling code. Factory names are
  case-sensitive; `ui:GetComponents()` returns the available names.
- Keep the returned handle. Every factory here returns `Root` (its native
  root object) and `:Destroy()`. Use the documented `Body`, `Content`,
  `Input`, `Trigger`, or other exposed members where applicable. Do not
  rely on private renderer children or methods.
- Layout is native Roblox layout. Mount children in a tab's `Content`,
  a card's `Body`, or a suitably sized GuiObject. For normal vertical
  composition, let the container's list layout manage height; set explicit
  Width/Height where a fixed control requires it. Sizes are pixel offsets
  unless the option explicitly specifies otherwise.
- Treat callbacks, renderer functions, and formatters as short non-yielding
  callbacks. Some content is rendered only once on first visit; modal content
  is rebuilt on reopening. Keep durable application state outside transient
  popup instances.
- `OnChanged` is not a universal contract. The common value controls use
  `GetValue()` / `SetValue(value, silent?)` and emit on a changed normalized
  value, except documented special cases. Overlay selects' programmatic
  setters are silent. Navigation controls instead use `OnChange`. Do not
  depend on a setter returning a Boolean unless the specific API says so.
- Use `:Destroy()` for widgets you are finished with; close overlays before
  replacing their owner. Destroying the overall UI disposes its windows and
  owned UI. State lives in the client unless you implement your own
  application storage and server-side validation. No widget grants Roblox
  permissions, performs login, or automates another game.

In the samples below, `ui` is an initialized Ethereal UI context and
`parent` is a native container (for example, the `Content` of the tab you
are building).

## 1. Interactive controls

### Actions and choices

| Factory | Principal options | Returned handle and event semantics |
|---|---|---|
| `Button` | `Text`/Title, Variant, Size, Width, Height, Icon, Disabled, Loading, OnClick | `SetText(text)`, `SetLoading(bool)`, `IsLoading()`, `SetDisabled(bool)`. Actual native activation calls OnClick; loading and disabled suppress it. |
| `IconButton` | Button options, Icon | Same Button handle. Use supported native icon names; unsupported text may render as a glyph, not a remote asset. |
| `CloseButton` | Button options; defaults to a close symbol | Same Button handle; a close action is caller-owned (pass the desired OnClick). |
| `Checkbox` | Title/Text, Description, Value, Disabled, Keybind, OnChanged | Boolean `GetValue/SetValue`; `SetDisabled`, `IsDisabled`, optional `Keybind` handle. |
| `Switch` | Same as Checkbox | Same API, with an animated thumb when motion is enabled. Alias `Toggle`. |
| `RadioGroup` | Options, Value, Height, Disabled, OnChanged | `GetValue/SetValue(value,silent?)`; vertical choice rows; option-level Disabled respected. |
| `SegmentedControl` | Options, Value, Height, Disabled, OnChanged | Same selection API, horizontal segments and shared selection indicator. |
| `ButtonGroup` | Options, Height, Disabled, OnClick | Action group: activation invokes the chosen option's `OnClick(value)` and group `OnClick(value)`; do not treat this as a persistent tab selector. |

Button variants: `primary`, `secondary`, `outline`, `ghost`,
`destructive` (or `danger`), and `glow`. Sizes include `xs`, `sm`,
default, `lg`, `icon`, and `icon-xs`; Width and Height allow fixed
geometry. Common choice records are:

```luau
local mode = ui:SegmentedControl(parent, {
    Options = {
        { Label = "Area", Value = "area" },
        { Label = "Bar", Value = "bar" },
        { Label = "Archived", Value = "archived", Disabled = true },
    },
    Value = "area",
    OnChanged = function(value)
        print("Render mode changed:", value)
    end,
})

mode:SetValue("bar", true) -- change selection silently
local activeMode = mode:GetValue()

local save = ui:Button(parent, {
    Text = "Save draft",
    Variant = "primary",
    Icon = "check",
    OnClick = function()
        print("A local Save action was requested")
    end,
})
save:SetLoading(true)     -- blocks duplicate button activation
save:SetLoading(false)    -- caller decides when the action finishes
```

### Text, numeric, and form input

| Factory | Principal options | Returned handle and events |
|---|---|---|
| `Input` | Title/Label, Description, Value, Placeholder, Disabled, Width, Height, OnChanged, OnSubmit | `Input` TextBox, `GetValue/SetValue(string,silent?)`. OnChanged on edited normalized text; OnSubmit on an Enter-committed focus loss. |
| `Textarea` | Input options; multiline | Same API; native multiline text, not a rich-text editor. |
| `PasswordInput` | Input options | Same API plus visible show/hide control. The masking is visual only; the client can read the actual TextBox value. |
| `OTPInput` | Title, Value, Length (1–32, default 6), Disabled, SingleField, OnChanged, OnComplete, OnSubmit | Default segmented mode: `Inputs` ordered boxes, `Input` first box, `ClearButton`, `GetValue/SetValue(code,silent?)`, `Clear(silent?)`, `Focus(index?)`. Digits only; leading zero preserved; OnComplete on a newly changed complete-length code. SingleField=true supplies the older ordinary field API, not the segmented handles. Alias `OtpInput`. |
| `NumberInput` | Title, Min, Max, Step, Value, Width, Disabled, Currency, Currencies, Presets, OnChanged, OnCurrencyChanged | `Input`, `GetValue/SetValue(number,silent?)`, `PresetButtons`, `CurrencyControl`, `FormattedLabel`, `GetCurrency()`, `SetCurrency(currency,silent?)`, `GetFormattedValue()`. Presets/steppers update amounts; typed values commit on focus loss. CurrencyControl and formatted label are available when configured. |
| `Slider` | Title, Description, Min, Max, Step, Value, Suffix, Disabled, OnChanged | `GetValue/SetValue(number,silent?)`; pointer drag and selected keyboard/controller rail. Programmatic values snap and clamp using Min as the step origin. |
| `Rating` | Max (1–20; default 5), Value, Size, AllowHalf/Half/Step=.5, ReadOnly, Disabled, OnChanged | `GetValue/SetValue(number,silent?)`; `Buttons` contains star targets. A half-enabled pointer can choose half stars; keyboard/controller activation chooses whole stars. Value 0 clears. |
| `TagInput` | Value array, Placeholder, Disabled, OnChanged | `GetValue()` returns array copy; `SetValue(tags,silent?)`, `AddTag(string)`, `RemoveTag(string)`. SetValue emits a new array unless silent, even if the normalized contents match. |
| `FormField` | Title, Required, Description, Error, Height | `Content` is the parent for a nested control. `SetError(messageOrNil)`. Required is a presentation mark, not a validation engine. |

OTP means a local digit-entry component, not identity verification. Do not ask
players for real Roblox, bank or third-party account credentials. Currency
selection is presentation only and does not convert amounts or authorize a
transaction.

```luau
local amount = ui:NumberInput(parent, {
    Title = "Sample transfer amount",
    Min = 0,
    Max = 250000,
    Step = 500,
    Value = 25000,
    Currency = "USD",
    Currencies = { "USD", "EUR", "SGD" },
    Presets = { 5000, 25000, 100000, 250000 },
    OnChanged = function(number)
        print("Local sample amount", number)
    end,
    OnCurrencyChanged = function(currency)
        print("Display currency", currency)
    end,
})
amount:SetCurrency("EUR")
print(amount:GetValue(), amount:GetFormattedValue())

local code = ui:OTPInput(parent, {
    Title = "Fictional verification example",
    Length = 6,
    Value = "012345",
    OnComplete = function(value)
        print("Example code has six digits") -- no authentication
    end,
})
code:Clear(true)
code:Focus(1)
```

### Color and multiple selection

| Factory | Options and returned handle |
|---|---|
| `ColorPicker` | Value (Color3 or six-digit hex), Options (swatches), Spectrum (default true), Disabled, OnChanged(Color3). Methods `GetValue()`, `SetValue(color,silent?)`, `GetHSV()`, `SetHSV(h,s,v,silent?)`; exposes Input, Spectrum, HueRail and Swatches when applicable. HSV values clamp to 0–1. Invalid color input is not committed. SetValue reports whether its displayed value changed. No OS eyedropper. |
| `MultiSelect` | Title, TriggerText, Options (primitive values or records with Label, Value, Disabled), Value array, MaxSelected, Searchable (defaults true), Width/Height/TriggerWidth/FullWidth, Disabled, DefaultOpen, OnChanged(values), OnOpenChanged(open). `Root`, `Trigger`, `Open()`, `Close()`, `IsOpen()`, `GetValue()` copy, `SetValue(values,silent?)`, `ToggleValue(value)`, `Clear(silent?)`, `SetOptions(items,silent?)`, `GetQuery()`, `SetQuery(query)`, `GetVisibleCount()`, `MoveFocus(direction)`, `ActivateFocused()`. |

MultiSelect is immediate selection, not a pending transaction: Done, Escape
and outside dismissal close the popup without undoing selected values.
Visible count describes the currently filtered open popup; duplicate option values collapse; disabled choices and selections over the
configured maximum are rejected by the control. If the application needs
transactional filters, keep a separate proposed array and apply it in your own
callback.

```luau
local filter = ui:MultiSelect(parent, {
    Title = "Workspace filters",
    Options = {
        { Label = "Design", Value = "design" },
        { Label = "Engineering", Value = "engineering" },
        { Label = "Archive", Value = "archive", Disabled = true },
    },
    Value = { "design" },
    MaxSelected = 2,
    OnChanged = function(values)
        print(table.concat(values, ", "))
    end,
})
filter:SetValue({ "engineering" }, true)
filter:Open()
filter:SetQuery("engine")
```

### Keybind

Attach an actual Keybind to a Boolean control, or use the standalone
`Keybind` factory for an application-supplied **local UI** action. No
game macro, input injection, or gameplay hook is included.

```luau
local preview = ui:Card(parent, { Title = "Local preview" })
local visibility = ui:Switch(parent, {
    Title = "Show preview",
    Value = true,
    Keybind = { Value = "G" },
    OnChanged = function(shown)
        preview.Root.Visible = shown
    end,
})
local bind = visibility.Keybind
local ok, reason = bind:SetValue("H")
if not ok then print(reason) end
```

Standalone options include Title/Label, Value, DefaultValue, Width, Height,
Compact, Disabled, Toggle (a compatible local Boolean handle), Global,
OnActivated(key,newToggleValue), OnChanged(keyOrNil), and
OnRejected(reason,key). Attached Keybind accepts true (unbound), a key
string/EnumItem, or those options.

Handle members: `Root`, `Button` capture, `ClearButton`. Methods:
`GetValue()`, `SetValue(key,silent?)` (true or false,reason),
`Clear(silent?)`, `Reset(silent?)`, `BeginCapture()`, `CancelCapture()`,
`IsCapturing()`, `IsDisabled()`, `SetDisabled(bool)`, `GetError()`,
`Refresh()` (refreshes current disabled/visible button state, normally
handled automatically).

- Click the capture chip, then press one supported key. The opening click
  does not become a binding. Escape cancels; Backspace/Delete or × clears.
  MouseButton1/2/3 are supported; do not promise arbitrary mouse buttons,
  key chords, or gamepad button binding.
- A held key is handled once until release. Duplicate bindings in one UI and
  reserved inputs are rejected, keeping the previous key. Avoid assigning a configured
  search fallback key to another Keybind; V15 does not reject that conflict automatically. Rebinding does not itself toggle the
  linked control.
- Ordinary bindings require the visible, focused owning window, respect
  disabled state, focused text inputs, popup modality, and transition
  locks. Global=true explicitly opts out of ordinary per-view gating in
  supported cases; it is not OS-wide input access or permission to
  intercept blocked/game-processed input.
- Roblox Studio/OS shortcuts can consume physical input before the experience
  sees it. V15's optional `SearchFallbackKey` configures a function key for
  Quick Search, distinct from an ordinary standalone CommandPalette shortcut.
  The showcase opts into F4 only in Studio. See
  [V15 showcase search fallback](../versions/v15/Demo_V15.md).

## 2. Display, containers, navigation and feedback

These controls present caller-supplied content or navigate a caller-supplied
collection. They do not fetch data or provide a server-backed view.

### Cards, status and text

| Factory | Options | Returned handles / behavior |
|---|---|---|
| `Card` | Title, Description, Content, Eyebrow/Kicker, Icon, Padding, Separated, Footer, Action, OnAction | `Header`, `Body`, `Title`, optional `Description` and `Footer`. Content accepts a string, native GuiObject, or function(parent). Native GuiObjects are reparented, not cloned. |
| `Alert` | Title, Description/Text, Variant, Dismissible, OnDismiss | `Title`, optional `Description` labels; dismiss hides Root then emits callback. Variants info/success/warning/danger/error. |
| `Announcement` | Alert options and Action, OnAction | Same inline notice with caller-defined action button. |
| `EmptyState` | Title, Description, Icon, Action, OnAction | `Title`, optional `Description`; empty placeholder and optional local action. |
| `Badge` | Text/Label, Variant, Dot, Inline, Width | `Label`, `SetText(text)`, `SetVariant(variant)`, `SetActive(bool)`, `GetActive()`; visual status badge. |
| `Kbd` | Text/Label, Variant, Size xs/sm/md, Inline, Width | Same badge methods (including SetActive/GetActive), keycap visual only. Use Keybind for actual shortcut routing. |
| `Chip` | Text/Label, Variant, Active, Dot, Width, Inline, Disabled, OnChange(active), OnClick(active), OnRemove() | `Label`, `Trigger` and optional `RemoveButton`; `SetText`, `SetVariant`, `GetActive`, `SetActive(bool)`. User activation toggles then emits both OnChange and OnClick; SetActive only updates state. OnRemove hides chip and calls the supplied callback. |
| `Avatar` | Name, Initials/Fallback, Image, Size, Tint, Status, Items, Max | Single avatar: `SetStatus(status)`; group: `Track` scroll container. Native Roblox asset content only; no automatic remote lookup or external photo fetch. |
| `DescriptionList` | Items (Term/Value or Label/Value records or pairs), Inline, Divided | Static term/value layout; zero and false are valid values. |
| `Timeline` | Items (Title/Label, Description/Content, Time, Variant) | `Events` row collection for a local ordered activity/audit trail. |
| `Divider` | Thickness | Static semantic rule with Root and Destroy. |
| `AspectRatio` | Ratio (default 16/9), Content | `Body`, `SetRatio(number)`. Native width-dominant constraint; use a sized parent. |

Status variants are component-specific. Most badges/chips use
default/neutral, secondary, primary/blue, emerald, amber, rose, muted,
outline, mono or glow. Kbd also supports solid. Unknown values fall back to
the component's neutral style. Avatar Status accepts online, busy, away,
offline or none; these are caller-supplied indicators, not verified presence.

```luau
local card = ui:Card(parent, {
    Title = "Workspace",
    Description = "Local sample",
    Separated = true,
})
ui:Badge(card.Body, { Text = "Draft", Variant = "amber", Dot = true })
ui:DescriptionList(card.Body, {
    Items = {
        { Term = "Status", Value = "In review" },
        { Term = "Completed", Value = false },
    },
    Divided = true,
})
ui:EmptyState(card.Body, {
    Title = "No reports yet",
    Action = "Create draft",
    OnAction = function() print("Create local draft") end,
})
```

### Navigation and expandable content

| Factory | Options | Returned handles / behavior |
|---|---|---|
| `Breadcrumb` | Items (labels or records with Label, Disabled), DefaultIndex, OnChange(index,item) | `Buttons`, `GetIndex()`, `SetIndex(index)`; valid programmatic selection emits OnChange. One-based. |
| `Collapsible` | Title/Label, Open, Disabled, Content, OnChange(open) | `Body`, `Trigger`, `SetOpen(bool)`, `IsOpen()`. Content is lazily built once; changed programmatic state emits OnChange unless disabled. |
| `Accordion` | Items with Title/Content/Description/Disabled, DefaultIndex, Multiple, OnChange(index,open) | `Sections` array of Collapsible handles. With Multiple off, opening one closes others, whose callbacks may also fire. |
| `Tabs` | Items (Label, Content, Disabled), DefaultIndex, Variant (segmented/underline/pill), Scrollable, OnChange(index,item) | `Body`, `Navigation`, `Buttons`, `SetPage(index)` / `Select(index)`, `GetPage()`, Previous(), Next(). Pages mount once on first visit and remain cached. |
| `Stepper` | Tabs options, Linear | Same handle. Linear=true restricts advancing beyond the next step; it is presentation/navigation, not validation of a real workflow. |
| `Carousel` | Items, DefaultIndex, Loop, Dots, OnChange(index,item) | Same page API, manual arrows and indicators; no autoplay or browser swipe contract. |
| `Pagination` | Pages, Page, Loop, OnChange(index,item) | Same index methods; pagination bar only, not data fetching. In this mode the selected item is nil because there is no item array. |

Navigation indexes are one-based. SetPage clamps to the valid range and emits
OnChange only when the index actually changes; disabled targets and Linear
Stepper restrictions may prevent navigation. Do not assume Next automatically
skips disabled items.

```luau
local tabs = ui:Tabs(parent, {
    Variant = "underline",
    Items = {
        { Label = "Overview", Content = "Local summary" },
        {
            Label = "Details",
            Content = function(body)
                ui:DescriptionList(body, { Items = { { Term = "ID", Value = 42 } } })
            end,
        },
    },
    DefaultIndex = 1,
    OnChange = function(index, item)
        print(index, item.Label)
    end,
})
tabs:Select(2)
```

### Progress, tables and utility

| Factory | Options | Returned handles / behavior |
|---|---|---|
| `Progress` | Value, Max (default 100), Circular, Label, ShowValue, Size, StrokeWidth (circular), Variant, Animate | `GetValue()`, `SetValue(number)`; optional `Caption`, linear `Track` and `Fill`, Label where supplied. Values clamp to 0–Max; caption shows percent. No task timing or network polling. |
| `Skeleton` | Lines (1–100), LineHeight | `SetLoading(bool)` controls visibility of static placeholders; no perpetual shimmer. |
| `Spinner` | Animate (default false) | `Start()`, `Stop()`. Starts one native rotating tween if motion is enabled. Explicitly stop when the activity ends or when hiding a standalone spinner; destruction stops it. |
| `Table` | Columns (labels or Key/Label/Tone/Align/Weight/Format), Rows, RowHeight, MaxHeight, Sortable, Striped, Caption, ShowCount, Query, EmptyText, OnSort | `Header`, `Body`, optional `Caption`, `VisibleCount`; `SetRows(rows)`, `GetRows()`, `SortBy(index,ascending,silent?)`, `SetQuery(text)`, `GetQuery()`. Source data remains local; query matches formatted cell text and returns normalized lowercase query. |
| `CopyButton` | Text, Label, OnSelect(text) | `Field`, `Button`, `SetText(text)`. Reveals/selects a native readonly TextBox so the user may use platform Copy; no direct OS clipboard API. |
| `Tooltip` | Label, Text, Delay, Width, Side (top/bottom/left/right), Inline | `Trigger`, `Hint`, `SetOpen(bool)`, `IsOpen()`, `SetText(text)`. Delayed local hover/focus hint, with floating positioning and native trigger activation; no rich content. |

Table weights are relative positive shares; Align uses lowercase left/right/
center, and Format(value,row) should return non-yielding display text. The
simple table sorts raw values but filters the displayed formatted strings.
GetRows returns a shallow copy of the sorted backing array (row tables are
not cloned); VisibleCount reports rows matching the query, not total rows.
SetRows preserves applicable sort state and rebuilds body rows. Use DataTable
from the Blocks module for paged selection, richer table tooling, and details
drawers. Neither table implements server pagination or remote fetching for you.

```luau
local report = ui:Table(parent, {
    Columns = {
        { Key = "Name", Label = "Account", Weight = 2 },
        {
            Key = "Revenue", Label = "Revenue", Align = "right",
            Format = function(value) return string.format("$%d", value) end,
        },
    },
    Rows = {
        { Name = "Studio", Revenue = 4200 },
        { Name = "Example", Revenue = 2850 },
    },
    Sortable = true,
    MaxHeight = 160,
    ShowCount = true,
})
report:SortBy(2, false, true)
report:SetQuery("studio")
print(report.VisibleCount)
```

## 3. Overlays and pickers

Menus and true dialogs use native overlay layers. Opening an ordinary popup
creates its content lazily; a new exclusive popup can replace the previous
one. Popup/dialog handles expose `Root`, `Trigger`, `Open()`,
`Close()`, `IsOpen()`, and `Destroy()` except the inline Calendar,
metadata FileUpload, and Toast facilities described separately below.

Common options include TriggerText, Width, Height, TriggerWidth, FullWidth,
DefaultOpen, OnOpenChanged(open), DismissOnOutside, DismissOnEscape,
PassThrough (when applicable), and alignment/placement options. Width and
height are constrained to the available safe area. Avoid opening a Select or
another exclusive portal from inside a Drawer/Modal if you need the first
popup to remain open; use inline Switch, RadioGroup, SegmentedControl, and
Slider for drawer-local settings instead.

### Choice menus and search

| Factory | Behavior and handle |
|---|---|
| `Select` | Single choice; closed trigger displays chosen label. `GetValue()`, `SetValue(value)`, `SetOptions(items)`. |
| `Dropdown` | Action menu; trigger keeps its menu caption. Same choice methods, callback invoked on actual option activation. Alias DropdownMenu. |
| `Combobox` | Searchable single-choice selector with literal, case-insensitive filter. Same handle methods. |
| `ContextMenu` | Action menu with right-click positioning or normal trigger activation. Same methods; alias ContextMenuBox. |
| `CommandPalette` | Searchable, normally centered modal with grouped function results and optional collapsible groups. Same methods plus SetGroupCollapsed(group,bool) and IsGroupCollapsed(group). The standalone shortcut defaults to Ctrl+K; disable with Shortcut=false when Core's Quick Search already owns the accelerator. |

Choice options accept Options/Items, Value, OnSelect(value), OnChanged(value),
and individual option records with Label, Value, Disabled or
Action=function(value). Destructive marks an individual menu label; Separator
is a nonselectable divider. Activating a valid choice closes the portal then
dispatches the option Action, OnChanged, and OnSelect if supplied. Choose a
single callback when you only need one effect. SetValue is silent and may
store a value missing from Options; do not treat this as a verified user
selection. SetOptions replaces the choices and refreshes the open menu without
calling selection callbacks. Supply your own validation for domain data.

Named command search supports Group/Category, Path (string or array),
Description, Keywords, Icon and Shortcut hints. Its search matches individual
case-insensitive terms across metadata; the supplied Value is forwarded
unchanged. Ordinary Combobox uses literal substring matching; Select and Dropdown
do not include a search field by default. Shortcut is a display hint, not a new global binding. Optional
CollapsibleGroups, DefaultGroupsCollapsed, and CollapsedGroups initialize the
group headings. Search can reveal matching rows from collapsed groups while
preserving the saved empty-query state.

```luau
local commands = ui:CommandPalette(parent, {
    TriggerText = "Search local commands",
    Shortcut = false,
    CollapsibleGroups = true,
    Options = {
        {
            Label = "Inspect settings",
            Group = "Workspace",
            Path = { "Controls", "Appearance" },
            Keywords = { "palette", "theme" },
            Value = "settings",
        },
    },
    OnSelect = function(value)
        print("Selected command", value)
    end,
})
commands:Open()
```

For window-aware navigation and lazy named target indexing, prefer the
Window's Quick Search and registered result API documented in
[V15 source](../versions/v15/EtherealUI.luau), demonstrated by
[V13 showcase](../versions/v13/Demo_V13.md). The standalone command palette
does not build application pages merely because you enter text.

### Dialogs, drawers and explanatory content

| Factory | Options and behavior |
|---|---|
| `Modal` | Title, Description/Content, Render(body,handle), ConfirmText, CancelText, OnConfirm(), OnCancel(), HideFooter, Destructive, Size, Position, Width, Height, CenterWithin. Centered by default; top anchoring optional. Alias Dialog. |
| `AlertDialog` | Modal options; always renders a confirmation and cancellation footer. |
| `Drawer` | Same content/callback options, Side (left/right/top/bottom), Size (sm/default/lg/xl/full), Width/Height. Native side/top/bottom sheet; alias Sheet. |
| `Popover` | Dialog content and Render, anchored near trigger; no full-viewport modal dim. |
| `HoverCard` | Popover content, OpenDelay, CloseDelay; pass-through by default, opens after hover delay or normal trigger activation. |
| `InfoTip` | Title, Description or Render, IconSize (24 default), Width, Height, OpenDelay, CloseDelay, OnOpenChanged. Compact ringed information icon. Also exposes `IsPinned()`, `SetPinned(bool)`; Open pins it. Alias InfoButton. |

Modal/AlertDialog support Size sm/default/lg/xl/full and Position center/top;
explicit Width/Height win over size presets, with safe viewport clamping.
CenterWithin optionally takes a GuiObject to center the popup in a movable
window. Drawer has its own edge positioning. Confirm and cancel footer actions
close **before** invoking their callbacks. A header close icon, Escape, or
outside dismissal closes without invoking the footer OnCancel/OnConfirm;
use OnOpenChanged(false) to observe all closing paths. HideFooter is ignored
when an AlertDialog or explicit confirmation requires a footer.

```luau
local visible = false
local settings = ui:Drawer(parent, {
    TriggerText = "Session settings",
    Title = "Appearance",
    Side = "right",
    Size = "default",
    Render = function(body)
        ui:list(body, 8, false)
        ui:Switch(body, {
            Title = "Show sample preview",
            Value = visible,
            OnChanged = function(value) visible = value end,
        })
        ui:Slider(body, { Title = "Sample opacity", Min = 0, Max = 100, Value = 65 })
    end,
})
settings:Open()
-- settings:Close() disposes the just-opened drawer content.
```

A window or modal cannot claim authority over platform CoreGui. V13+ true
modal, alert, drawer and command-search portals visually dim the complete
game viewport where the inset API is available: the original interactive
safe-area layer plus four noninteractive complement strips in a temporary
ScreenGui. This is a native dark backdrop, not DOM-style backdrop blur,
not a change to whole-world Lighting, and not control over Roblox system
menu/chat. Ordinary dropdowns/popovers/hover cards do not create the full
modal companion. On unsupported inset APIs the implementation retains the
ordinary safe-area shade rather than guessing system dimensions.

InfoTip's transient hover details are distinct from clicked/tapped pinned
details. Pinning and unpinning, Escape, outside dismissal, hidden or destroyed
owners, and replacement by another exclusive popup are handled by its
native lifecycle. The unpinned info tip and pass-through HoverCard should not
block unrelated controls.

### Dates, file metadata and notifications

| Factory | Options and returned methods |
|---|---|
| `Calendar` | Value ISO YYYY-MM-DD, OnChanged(isoDate); inline day/month/year views. GetValue(), SetValue(isoDate), MoveMonth(signedInteger). Initial date viewport uses client-local date; nil selection may exist initially, but SetValue expects a valid ISO date. Alias DateCalendar. |
| `DatePicker` | Value ISO date or nil, placeholder/trigger options, OnChanged(isoDateOrNil). Popup methods plus GetValue(), SetValue(dateOrNil). Single day selection closes; clear resets. |
| `DateRangePicker` | Value={Start=isoDate,End=isoDate}, OnChanged(range). Popup methods plus GetValue(), SetValue(range). Two clicks commit an inclusive range in chronological order; mid-selection dismissal cancels. GetValue returns a fresh table. |
| `FileUpload` | Label, Value={Name,Size?}, OnRequest(handle), OnChanged(metadataOrNil). Root/Trigger, SetFile(metadataOrNil), GetFile(), SetProgress(0..1), GetProgress(). SetFile resets progress and emits OnChanged; an initial Value also calls SetFile. Only Name/Size metadata is retained. Alias FileDropzone. |
| `Toast` | Title, Description, TriggerText, Duration seconds (0 sticky), DefaultOpen. Root/Trigger, Show(optionalDescription), Close(), Destroy(). Separate handles stack; repeat Show on one handle replaces it. |

Date setters are silent; invalid calendar strings may be rejected with an
assertion rather than silently normalized. Keep date validation in your
application. Gregorian years 1–9999, leap years, and device-local dates are
supported; no time zone conversion or storage service is implied.

FileUpload/FileDropzone represents selection and progress of **caller-supplied
in-experience metadata**, not OS file access, drag-and-drop file contents, or
a network uploader. SetProgress displays a value supplied by your code; the
library does not simulate progress or initiate a transfer.

```luau
local selection = ui:FileUpload(parent, {
    Label = "Choose local sample",
    OnRequest = function(handle)
        handle:SetFile({ Name = "Example asset", Size = 2048 })
    end,
    OnChanged = function(metadata)
        print(metadata and metadata.Name or "Cleared")
    end,
})
selection:SetProgress(.5) -- presentation of caller-reported progress

local notice = ui:Toast(parent, {
    Title = "Local example",
    Duration = 4,
})
notice:Show("The selection is ready.")
```

## 4. Alias quick reference

These names resolve to the same implementation, rather than separate
behavior:

| Alias | Canonical factory |
|---|---|
| Toggle | Switch |
| OtpInput | OTPInput |
| Dialog | Modal |
| Sheet | Drawer |
| ContextMenuBox | ContextMenu |
| DropdownMenu | Dropdown |
| InfoButton | InfoTip |
| DateCalendar | Calendar |
| FileDropzone | FileUpload |
| ToastCard | Toast |

Other aliases (charts, enterprise blocks, templates) are outside this
guide; use `GetComponents()` or the pinned V15 source.

## 5. Native interaction, performance and testing

Use native GuiButton activation and visible focus states; keyboard selection,
mouse, touch, and gamepad paths differ by component. Do not claim web ARIA
equivalence or universal device support. Ensure touch hit targets fit within
the viewport, avoid overlapping interactive children, test actual physical
input on target devices, and respect `UI:SetReducedMotion(true)` when
configured. Developer-supplied colors need enough contrast; a custom palette
is not automatically accessibility-certified.

Avoid reconstructing an entire container or large table when a small state
setter will suffice. For example, update Progress via SetValue, retain a
MultiSelect handle across query updates, close an inactive popup, and reuse
a cached Tabs view. Stop standalone looping indicators when their activity
ends. Use lazy tab builders for expensive content. Avoid a new listener or
unbounded timer for every value update; ownership, cancellation, and
connection cleanup depend on the library and your callbacks both observing
their lifecycle.

The pinned module docs include structural Luau regression and native Studio
evidence where applicable. These tests distinguish the modeled API and
instance counts from visual/pointer/timing measurements on actual hardware.
For developer changes, compile your Luau, run the appropriate V15
`tests/run_*.py` fixtures, and finally open the supplied Studio showcase to
exercise your target viewport and input method. Do not label a synthetic
benchmark as native rendering performance or claim pixel-perfect parity
with the browser version.
