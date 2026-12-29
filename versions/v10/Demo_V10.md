# V10 targeted showcase interaction corrections

## Revenue hover

The Overview revenue chart explicitly uses continuous hover. Move the pointer
between sample points: the crosshair follows the current horizontal position,
the marker follows the displayed curve, and the tooltip includes the current
and comparison series. Values between actual sample records are labeled as
interpolated estimates (≈), not invented recorded observations. Actual source
points and tap/click selection remain discrete. Moving away clears hover.
The supplied demo data, chart layout and timeframe control are unchanged.
Area/Line charts default to continuous mode; `HoverMode="Nearest"` preserves
the discrete hover alternative.

For deterministic QA, the Overview exposes `tab.RevenueChart` and uses
`HoverAt(x,y)` (plot-local pixels), `GetHover()`, `HideHover()` and
`InspectPoint(index,seriesIndex)`. `GetHover()` returns nil when hidden, or a
snapshot containing position, value, interpolation flags and series values.
The demo regression checks two distinct between-point x positions, bounded
estimated values for source endpoints, two comparison series and hover clear.
See Charts.md for the full behavior and chart-specific verification.

## Profile-adjacent Quick Search and centered menu

The Quick Search trigger stays immediately left of the profile avatar with an
8px gap. The opened command palette is centered on the available screen
overlay, not anchored to the trigger. At tighter widths the trigger omits the
shortcut, then reduces to an icon; if no safe hit area can fit, the zero-size
inactive visual trigger retains its keyboard shortcut. Ctrl+K remains usable.
Title, breadcrumb and the sole drag strip end before the search target (or the
profile when hidden). This avoids overlap without an unused second drag strip.
See Header_V10.md for exact mode details and structural checks.

## Button Variants containment

The previous fractional native UIGridLayout could round cells to a different
number of rows than assumed, causing buttons to exceed the card's allocated
height. V10 uses explicit integer cell boundaries at 1, 2 or 3 columns.
Cell widths are calculated from actual available width, with 8px horizontal
and vertical gaps. Each actual enclosing grid/body/card height is set from
the true row count, measured header, 1px divider, two card-list gaps, and
current top/bottom padding. The layout reflows when grid width, header height
or adaptive padding changes. It does not merely clip off excess content.
The preceding Controls section remains a separate sibling in the outer
vertical list. All six variant actions and the absence of the stray action
status label are preserved.

The demo structural test exercises widths 180, 249, 250, 559, 560 and 841px:
all six button rectangles remain nonoverlapping and contained, card/body
allocation matches the computed content, and sibling hierarchy/order is
unchanged. Actual Roblox geometry needs native Studio testing and separate
sibling/card bounds checks; the mock does not perform Roblox layout.

All V9 data/widget interactions remain local to the showcase.

## Real Top Accounts pages and workflow indicator selection

The overview has 15 fictional account records (all example-domain email
addresses), displayed five per page. There are three real pages at default
filter state; use next/previous arrows to reveal the next row slice.
Searching, status filtering or sorting resets/clamps paging against the
filtered model. Revenue remains numeric for sort and dollar-formatted for
display. The regression activates the actual pager arrows, verifies each
page's row content, and verifies search/filter/page reset and numeric sort.

The Workflows page has a compact Dot / Spinner segmented indicator choice.
Dot is the default; changing it invokes the existing AgentProgress handle's
`SetActiveIndicator("Dot" | "Spinner")`. Programmatic indicator changes
synchronize the segmented control, and invalid mode values are rejected.
The sample board tasks now have distinct task references, priorities and
categories so existing move/search/filter/add/remove controls have
realistic local data. No account or provider is connected.

## Workspace icon customization

Controls → Workspace icons has one target selector for the minimized launcher,
header brand, or any of the six navigation sections. Enter a Roblox-hosted
image ID (the placeholder 123456789 is an example, not a provided asset),
then Apply image. Reset restores only the selected target's native icon.
Each target retains its own session-local setting. No network requests are
issued by the library beyond Roblox's native image content handling; actual
display requires access to the chosen asset. External HTTP URLs are rejected.

The demo calls `Window:SetRestoreImage(value)`, `Window:SetBrandImage(value)`
and `Tab:SetIconImage(value)`. Pass nil (or an empty string) to restore the
native icon. Setup accepts `CreateWindow({BrandImage=...})` and
`AddTab({IconImage=...})` as well. Existing launcher API and default
native brand/navigation artwork are preserved. The regression checks actual
ImageLabel values, independent target state, invalid input, and resets.

## Searching functions inside tabs

Quick Search now indexes 20 named showcase functions, grouped by their tab,
with descriptive paths and keywords. For example, searching “spinner” finds
the Active indicator in Workflows; “brand” finds Workspace icons in Controls;
and “pagination” finds the actual Top accounts table. Choose a result to
navigate to the tab, lazily build it if necessary, and scroll to its existing
control. Explicit command results can instead open the report dialog or
settings drawer. The search index contains metadata only and does not mount the
underlying pages to discover controls.
