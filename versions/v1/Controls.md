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
