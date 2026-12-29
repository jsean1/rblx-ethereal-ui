# Buttons, inputs and form controls

All controls are local UI; no HTTP calls, data stores, remotes, executors or polling. Components accept an options table. All handles expose `Root` and `:Destroy()`. Value controls also have `:GetValue()` and `:SetValue(value, silent?)`. Setting a different normalized value invokes `OnChanged(newValue)` unless silent is true. Initial values do not fire it. Disabled blocks ordinary UI editing, not changes initiated by your scripts.

| Component | Options and behavior |
|---|---|
| Button | Text (or Title), OnClick(), Disabled, Loading, Height, Width, Size (sm/default/lg/icon), Variant (primary, secondary, outline, ghost, destructive/danger, glow). SetLoading(bool), SetDisabled(bool), SetText(text), IsLoading(); loading blocks activation with a static activity glyph, not a permanent animation. |
| IconButton | Same; Icon is a **text glyph**, not an asset URL. |
| CloseButton | Same; defaults to ×. Supply OnClick to close the desired window. |
| ButtonGroup | Options array of labels or {Label, Value, OnClick}. Invokes option.OnClick(value) and group.OnClick(value). |
| Checkbox, Switch | Title, Value (boolean), OnChanged(boolean), Disabled. |
| RadioGroup, SegmentedControl | Options as labels or {Label, Value}; Value, OnChanged(value), Disabled. RadioGroup is vertical; segments are horizontal. |
| Input, Textarea | Value, Placeholder, Disabled, OnChanged(string), OnSubmit(string). Input member exposes the native TextBox. Textarea permits multiline editing. |
| PasswordInput | Same methods with show/hide text. This is a **visual mask, not secure storage or a login flow**; clients can inspect TextBox.Text. Never request real account credentials. |
| OTPInput | Filters to digits including leading zeros, truncates to Length (default 6, range 1–32). Single native box supports paste. Use only for fictional or in-experience codes. |
| Slider | Title, Min (0), Max (100), Step (1), Value, Disabled, OnChanged(number). Pointer drag tracks outside the rail until release; selected rail also responds to left/right keys and D-pad. |
| NumberInput | Same numeric options. Plus/minus step immediately; typing commits on focus loss. Invalid text restores the previous value. |
| Rating | Max (default 5; 1–20), Value, Disabled, OnChanged(integer). Click a star to choose that many stars. SetValue(0) clears. |
| TagInput | Value (array of unique strings), Placeholder, Disabled, OnChanged(copyOfArray). Add with Enter or Add, remove with the chip ×. Methods AddTag(string), RemoveTag(string). |
| FormField | Title, Required (visual indicator), Description, Error, Height (child area height). Parent a control inside handle.Content. SetError(messageOrNil) displays feedback; validation is your own. |
| ColorPicker | Value (Color3 or six-digit hex), Options (optional palette), Disabled, OnChanged(Color3). Pick a swatch or edit #RRGGBB and commit. No desktop eyedropper. |

Numeric stepping is measured from Min and clamps to Max. Buttons use Roblox Activated for mouse, touch and controller. The palette picker and text-glyph buttons are native adaptations; they do not depend on web CSS or external images.

Motion: Switch slides its thumb; SegmentedControl slides a shared selected indicator; Slider uses a compact rail, fill and circular thumb with eased discrete changes and direct tracking during drag; glow buttons gain an accent stroke on hover or gamepad focus. No mount-time tween. The shared context handles reduced motion and transactional tween replacement.

## V2 dark UI refinement
Buttons default to outline zinc surfaces (use Variant="primary" only for deliberate high-emphasis actions). Switch and checkbox show their state on the right of compact labelled rows, with optional Description; native focus is outlined and switch thumbs retain eased motion. Inputs, textareas, password/OTP and numeric controls support Title (or Label) and Description; text fields have padded dark surfaces and focus borders. Sliders show Title, compact rail, thumb, right-aligned value with optional Suffix, and Description. Segmented selection is a sliding neutral panel rather than a full blue fill.

## Interaction refinements
Tag chips are measured once on construction using native TextService and have fixed bounded widths so labels remain visible (long labels deliberately truncate). Textarea text is top-aligned. Selected sliders use a temporary keyboard/controller input listener with arrows, Home and End; touch drags temporarily pause the nearest scrolling ancestor, restoring its prior state at the end of the gesture. Whole controls remain callback-safe when disabled; hover and focus outlines remain active while either input mode is focused.

## V3 compact layout
- Ordinary buttons fit their text instead of occupying the complete panel. Default height 30 px, small 26 px, large 36 px, icon 30 px. Long captions are truncated to the available parent width and measured again on resize. Explicit Width/Height still override the defaults. For an intentionally full-width action set Width yourself or size the returned Root.
- Input labels retain a separate fixed-height caption and description, fields use 30 px default height, and multiline fields retain 88 px. Numeric step buttons and password reveal use fixed compact widths rather than consuming a percentage of generous panels; numeric step buttons shrink before encroaching on the text field.
- Touch-only devices use a 44 px default minimum row height on buttons, inputs, toggles and grouped selections. Explicit heights override this. Controls remain usable by controller through Activated/selection; disabled controls cannot dispatch click callbacks.
- Structural regression tests exercise long text, explicit geometry, narrow-width numeric fields, keyboard selection hooks, disabled callbacks and state normalization. Native text metrics and input responsiveness require a Studio playtest.

## V4 rounded outline system
Buttons use a fixed 8px corner radius; fields and palette swatches use 7px; segmented containers use 10px with a 7px selected inset. Switch tracks and slider thumbs intentionally remain round. Solid actions avoid redundant dark outlines; pointer hover uses a neutral border, and explicit keyboard/gamepad selection uses an accent outline. Radio and rating rows avoid unnecessary boxes, with hover or focus providing the affordance. Existing compact dimensions and Inter text remain unchanged.

Reference: [Roblox appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers) distinguish fixed-offset radii from scale-based pills; [UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke) documents border application mode; [interactive UI tutorial](https://create.roblox.com/docs/tutorials/use-case-tutorials/ui/interactive-ui) demonstrates rounded native rail/fill/thumb composition. [Material3Blox](https://github.com/NumanLUAU/Material3Blox) illustrates a modern Roblox design-system showcase with distinct controls and animated states; Ethereal V4 uses native GuiObjects, not its EditableImage implementation.

## V6 measured dark controls
V6 uses the measured Ethereal label treatment: 12px medium Inter, 13px body, and 12px muted supporting copy. The ordinary button and field corners are 8px, the segmented shell is 10px with 7px inset; switch tracks and slider thumbs are intentionally round. Fields use 8px horizontal and 4px vertical padding, related controls use 4px gaps, and form headings use a 4px vertical gap. Borders are one-pixel zinc by default, neutral on hover and blue on explicit focus; primary/selected states retain their semantic accent. Glow now thickens the outline on focus only. All button-like interactions share Core's OnInteraction observers instead of mounting duplicate hover/focus listeners; slider input capture still owns its temporary drag and keyboard subscriptions. Palette swatch hue remains stable on hover and focus.

## V7 MultiSelect
```luau
local tags=ui:MultiSelect(parent,{
 Title="Workspace labels", TriggerText="Select labels",
 Options={"Design",{Label="Operations",Value="ops"},{Label="Restricted",Value="restricted",Disabled=true}},
 Value={"Design"}, MaxSelected=3, Searchable=true,
 Width=280, OnChanged=function(values) print(table.concat(values,", ")) end,
})
tags:SetValue({"ops"},true) -- silent programmatic selection
```
This is a separate control from Dropdown, Select and Combobox. The trigger shows two selected labels plus a remaining count; the portal shows an exact count, search, scrollable checkbox list, a Clear action and Done. Selection is immediate (Done and Escape dismiss rather than roll back). Options may be primitive values or {Label,Value,Disabled}; duplicate values collapse and disabled values cannot be selected. MaxSelected is optional. Searchable can be false; Width, Height, TriggerWidth, FullWidth, DefaultOpen, Disabled, OnOpenChanged are supported. Handles provide GetValue (copy), SetValue(array,silent?), ToggleValue(value), Clear(silent?), SetOptions(array,silent?), SetQuery(string), GetQuery(), GetVisibleCount() while open, MoveFocus(direction), ActivateFocused(), Open/Close/IsOpen, Root/Trigger/Destroy. Search and selection repaint the existing options instead of reconstructing the portal; options are rebuilt only when SetOptions changes them. The shared Popover handles outside dismissal, Escape and placement. Up/Down selects visible enabled options; Enter toggles the focused row, and gamepad selection/Activated remains native. The actual native keyboard and controller paths require Studio testing, not just the mock.
Reference: [Ethereal upstream](https://github.com/EtherealHQ/Ethereal-UI) for design tokens and restrained surfaces; [Radix CheckboxItem and keyboard model](https://www.radix-ui.com/primitives/docs/components/dropdown-menu), [Roblox GuiObject selection](https://create.roblox.com/docs/reference/engine/classes/GuiObject) and [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService) for native navigation. Multi-select is an original native extension, not a claim that the upstream has an identical dedicated component.
