# V6 showcase notes

The Overview uses a 2/3 revenue chart and 1/3 usage/activity column with a
24px horizontal gap and 16px stacked gap. It stacks under an 810px content
width. The chart follows the native resolved height of the independent
right-side cards on wider layouts (clamped 330–540px), while stacked mode
uses a fixed 360px chart. Height is event-driven and does not poll. Usage
and activity are compact dark cards with 20px inner padding. Headline usage
is 24px semibold, with 11–12px supporting metadata. Negative churn direction
is tagged as favorable, rather than a warning.

## Window sizing and four-corner interaction

The showcase starts as a movable, resizable window, centered at 88% of the
available canvas (initial size capped at 1240 × 800). Drag any of its four
invisible 20 × 20px corner hit areas to resize, keeping the opposite corner
anchored. The hit areas do not draw permanent resize markers. The maximize
control in the top-right fills the safe viewport with an 8px margin on each
edge; click its overlapping-square restore icon to return to the previous
normal position and size. While maximized, dragging and resize hit areas
are disabled. Minimizing from maximized mode preserves that mode when restored;
if the viewport gets smaller, normal geometry is constrained to the new
visible area rather than stranding the window off-screen.

Window options: `Draggable`, `Resizable`, `Position`, `Size` (UDim2) and
`MinSize`/`MaxSize` (Vector2; default minimum 480 × 340, normal maximum
limited by the viewport unless explicitly supplied). `MaxSize` limits normal
resizing only, not maximize. The native API exposes
`window:SetMaximized(boolean)`, `window:SetMinimized(boolean)`,
`window.MaximizeButton`, and
`window.ResizeHandles.TopLeft` / `TopRight` / `BottomLeft` / `BottomRight`;
`window.ResizeHandle` remains the bottom-right alias for compatibility.

## Launcher picture

The Controls tab has a local launcher image setting. Enter a Roblox image
asset ID and choose Apply image, then minimize to review the actual launcher.
Reset returns to the default native Ethereal mark. Invalid external URLs are
rejected without replacing the previous setting. Applying an accepted asset ID
configures its URI, but does not guarantee Roblox can load an inaccessible
or nonexistent asset. No external HTTP loading or tooltip is added. The initial option is
`RestoreImage` and the runtime setter is `window:SetRestoreImage(value)`
(number or Roblox asset URI; nil/empty restores the default icon). A rejected
value returns false and a validation message.

The V5 local workflow preview, V4 lazy chart navigation, and full library catalog
remain unchanged. Run `tests/run_drag.py` and `tests/run_demo.py` after building the combined V6 bundle
for structural regression and launcher validation. Roblox Studio testing is
necessary to verify the actual visual gutters, fonts, and loaded asset rendering.
