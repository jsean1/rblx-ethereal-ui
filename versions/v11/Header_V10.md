# Header V10, with V11 correction: profile-adjacent Quick Search trigger, window-centered menu

The Quick Search trigger stays immediately left of the account avatar, as requested for the V9-style header. The **opened command palette**, rather than its trigger, is centered on the actual resizable window; the available ScreenGui overlay clips its placement to safe bounds. Trigger layout updates when the window changes size or maximizes/restores; modal placement follows window position and size while open, rather than the independent screen center. No frame polling.

Trigger is capped at 194px with an exact 8px gap before the profile:
- Full: 184–194px, icon, text and Ctrl+K hint.
- Label: 116–183px, icon and text.
- Icon: 32px magnifier if space is limited.
- Fallback icon: 32px magnifier with shorter title allocation when a viewport falls below the normal minimum.
- Hidden: zero-size, clipped and inactive trigger retains visible ancestry for the existing Ctrl+K accelerator.

Title/breadcrumb and drag strip end at least 8px before the visible search target. When the trigger is hidden, those regions end before the profile. The drag strip is inactive while maximized or when Draggable is false. No unused second drag strip is mounted.

Structural checks cover widths 240–2400, exact avatar adjacency, modal center on moved/resized/maximized windows with viewport-edge clamping, mode transitions, non-overlapping allocations and hidden Ctrl+K. Native appearance and device input remain separate QA.

## Brand and sidebar artwork

```luau
local win=ui:CreateWindow({BrandImage=123456789,RestoreImage="rbxassetid://987654321"})
local tab=win:AddTab({Title="Overview",IconName="home",IconImage="rbxassetid://234567890"})
win:SetBrandImage("rbxassetid://345678901")
tab:SetIconImage(nil) -- restore the original native icon/glyph
win:SetBrandImage(nil) -- restore the new interlocking-diamond native mark
```

Custom artwork is shown unmodified, with native ImageLabels and no external fetches or tint changes. Numeric Roblox IDs, numeric strings, and the supported Roblox content URI forms are accepted; external URLs are rejected without changing existing artwork. BrandImage and RestoreImage are independent. The default brand and launcher share the original native interlocking-diamond mark; no external image asset is used for that mark. Sidebar custom icons stay 16px and aligned when expanded/collapsed.

## Window lifecycle

Minimize/restore/maximize commit the actual root and launcher state and exact final geometry synchronously. A non-interactive outline surrogate animates for about 160ms above the interface and disappears; chart sizes are not tweened. New gestures, hide, viewport change, state reversal, owner destruction and runtime ReducedMotion cancel it. `UI:ObserveReducedMotion(owner,fn)` returns an unsubscribe function, automatically disconnects at owner destruction, and calls fn only after a real change.

The X button requests confirmation by default. V11 centers the confirmation on the actual current window, with viewport-safe clamping, and follows window movement/size while open. `window:RequestClose()` opens a lazy AlertDialog, `window:CancelClose()` dismisses without side effects and `window:ConfirmClose()` executes a pending close once. `CloseConfirm=false` bypasses confirmation when explicitly desired. OnClose and DestroyOnClose retain their original semantics. Minimizing, maximizing, hiding or destroying cancels any pending confirmation. Global UI hiding preserves per-window logical visibility/minimized state while cancelling active gestures and transient menus.

## Quick search: actions and targets

```luau
local item=win:RegisterSearchItem(tab,{
 Label="Export report", Keywords={"csv","download"}, Path="Reports › Export report",
 TargetName="ExportButton", Focus=true,
 Action=function(tab,target) print("Explicit registered export action") end,
})
-- Alternatively tab:RegisterSearchItem({...}) or win:RegisterSearchItem("Reports",{...})
item:Activate() -- same registered-result path used by Quick Search
item:Remove()
```

Registration adds metadata only: it does not build a lazy tab or traverse its descendants. Selecting a result navigates/builds that tab, then resolves TargetName or ResolveTarget(tab) if supplied. Targets must be that tab's own page or its descendants. Scroll uses the actual ScrollingFrame viewport extent and at most two one-shot layout-frame corrections; explicitly requested focus happens on the final correction; focus only applies to a visible selectable native target. An Action is invoked only when explicitly registered and the entry is still valid. Removing a record refreshes the search index. Group and Path make results searchable without flattening the UI hierarchy; no generic code execution or arbitrary event dispatch is performed.

## Lazy registration performance

A 120-tab benchmark caught unnecessary closed-menu index recompilation. Tab metadata now uses a constant-time insertion cursor; function records append to the shared option table, and the palette indexes that table once on open (immediate refresh only for changes while already open).

Forty matched alternating before/after headless samples using identical surrounding modules measured:

| Fixture | Before p50 | After p50 | Closed SetOptions calls |
|---|---:|---:|---:|
| 120 lazy tabs | 46.794 ms | 10.535 ms | 120 → 0 |
| 120 lazy tabs + 360 registered actions | 611.699 ms | 11.046 ms | 480 → 0 |

Both versions created 710 instances, retained 709 live instances and 913 connections, and built exactly one tab in each fixture. These are controlled structural mock timings, not Roblox FPS/latency claims. They isolate the unnecessary indexing work before the corrected header removes its now-unused second drag strip.

## V11 window transitions

Minimize, restore, maximize and unmaximize commit their final native window/launcher geometry once, then animate a noninteractive outline surrogate over 280 ms by default. The strong moving outline holds its visibility through the first 45% of travel, then fades; this avoids repeated chart redraws during resize tween frames. Optionally set `WindowTransitionDuration=0.4` in CreateWindow (finite seconds, clamped 0.12–0.60); reduced motion remains immediate. Cleanup occurs after duration plus 20 ms and interruption cancels existing geometry/fade effects. The animation is a visual outline, not animated layout of live chart content.
