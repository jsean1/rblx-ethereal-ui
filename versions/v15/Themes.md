# Developer palettes — V14

Ethereal Default Dark remains the exact initial palette. Developers may override any semantic color for their own design, including light/custom schemes. No automatic theme toggle, forced Claude Plus preset or remote persistence is added.

```luau
local ui=EtherealUI.new({
    Palette={
        Background="#0B1220", Surface=Color3.fromRGB(18,29,45),
        Primary="#22D3EE", Text="#F8FAFC", Chart1="#22D3EE",
    },
    OnPaletteChanged=function(palette, changedTokens)
        -- Independent Color3 snapshot + sorted list of changed token names.
    end,
})
local ok,err=ui:SetPalette({Primary="#7C3AED", Border="#374151"})
local palette=ui:GetPalette()
ui:ResetPalette() -- exact original Ethereal Dark, not the developer's initial override
```

- A patch merges into the current palette. Valid colors are finite native Color3 values with channels 0–1, or exactly six hex digits with optional # (case-insensitive). Unknown tokens, alpha, named colors or malformed values reject the entire patch with false/error and no changes. The constructor validates before creating its ScreenGui.
- GetPalette and GetDefaultPalette return independent defensive snapshots; mutating one does not recolor the UI. SetPalette returns true for a valid unchanged patch and emits no callback or writes. SetPalette reentry from a palette callback is explicitly rejected.
- GetTheme/GetThemeName return Dark/Ethereal Dark when equivalent to the default, and Custom otherwise. Legacy SetTheme("Dark"), including existing aliases, restores defaults; SetTheme(table) merges a patch. Unsupported names and ToggleTheme return false and an actionable message, without changes.
- ObservePaletteChanged(owner, callback, tokenDependencies?) returns an idempotent unsubscribe function. Callbacks receive independent palette and sorted changed-token arrays. Optional dependencies are an array of semantic token names; only affected observers fire. Owner destruction unregisters them. OnPaletteChanged fires once after real updates, after semantic/derived observers have updated; OnThemeChanged receives the new name only when the Dark/Custom label changes. Callback errors do not invalidate committed palette changes.

| Token | Default sRGB |
|---|---|
| Background | #09090B |
| Surface | #121215 |
| Elevated | #18181B |
| Border | #27272A |
| Text | #FAFAFA |
| Muted | #A1A1AA |
| Subtle | #71717A |
| Primary | #3B82F6 |
| PrimaryText | #FFFFFF |
| Secondary | #27272A |
| Accent | #27272A |
| Success | #10B981 |
| Warning | #F59E0B |
| Danger | #F43F5E |
| Hover | #27272A |
| Popover | #18181B |
| Sidebar | #121215 |
| SecondaryText | #FAFAFA |
| CardText | #FAFAFA |
| Chart1 | #3B82F6 |
| Chart2 | #8B5CF6 |
| Chart3 | #10B981 |
| Chart4 | #F59E0B |
| Chart5 | #F43F5E |
| InputBorder | #3F3F46 |
| ActiveBackground | #27272A |

Base colors derive from the published [Ethereal Default dark stylesheet](https://raw.githubusercontent.com/EtherealHQ/Ethereal-UI/main/packages/ui/src/styles/globals.css). The [Ethereal Button source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/button.tsx) uses opacity-based hover colors; native primary/destructive hover blends the current role over Surface at 90%, secondary at 80%. Neutral hover uses Hover, pressed states blend against Background. Text/Muted/Primary roles color semantic icons; literal custom artwork and caller-provided Color3 swatches preserve their actual hues. HSV white/black layers and neutral black shadows/backdrop remain literal.

Palette updates evaluate semantic bindings and repaint only effective colors that really changed, including stationary hover/pressed/focus states. No interaction callback, remount, layout rebuild, mouse polling, color-animation loop or geometry change is introduced. Open portals recolor in place and future lazy pages read the current palette. All windows of one UI share its palette; separate instances are isolated.

Developer palette selection does not guarantee accessible contrast automatically. Test text/background and interactive states in the actual theme; [WCAG contrast guidance](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) is a useful design reference.
