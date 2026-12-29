# Ethereal V6 premium visual fidelity
Independent native Roblox Studio implementation. The V5 place is untouched. No executor loaders, external HTTP execution, hidden filesystem features, or game automation imported from the reviewed libraries.

## Measured upstream visual reference
The public dark Ethereal interactive analytics preview was inspected directly, including computed styles, and the [upstream stat cards](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/stat-cards.tsx), [table](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/data-table.tsx) and [application shell](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/app-shell.tsx) were reviewed. At a roughly 972px workspace: 16px KPI gutter; ~231×172px cards, 20px padding, 13.5px radius, 1px border; 12px/500 labels, 24px/600 metrics, 11px secondary text; 11px compact tinted trend badge; thin native line sparkline replacing V5 bar strips. Title is 18px/600; section 14px/600. The reference chart/side cards use roughly a 2:1 width ratio and 24px gap. Main page section spacing 20–24px, not densely stacked 12px.
V6 maps these values to native Roblox constraints: Inter regular/medium/SemiBold, adaptive ~14–20px padding, compact controls, appropriately sparse stroke, and visibly rounded outer window (26px per user preference, independent of the inner 14px cards). Native shadows are optional and limited to window/popup elevation; UIShadow is protected by a fallback when unavailable. No claim of exact CSS or GPU pixel parity.

## Other reviewed Roblox UI references
- [Linoria](https://github.com/violin-suzutsuki/LinoriaLib): compact settings groups, tabs and scrollable control layout.
- [Fluent](https://github.com/dawid-scripts/Fluent): predictable layout, title/subtitle and secondary descriptions.
- [Orion documentation/fork](https://github.com/Qanuir/orion-ui): compact tab navigation/icon customization; original author repository availability was uncertain.
- [WindUI](https://github.com/Footagesus/WindUI) and [public docs](https://github.com/Footagesus/WindUI-Docs): icon consistency and configurable identity.
- [Rayfield docs](https://docs.sirius.menu/rayfield): clean control states and visual hierarchy.
- [Material3Blox](https://github.com/NumanLUAU/Material3Blox), [Fusion animation](https://elttob.uk/Fusion/0.4/tutorials/animation/springs/), [Roblox Foundation web](https://github.com/rbxinfra/foundation-web/blob/master/packages/foundation-ui/README.md): distinct selection shape, coherent spacing and responsive layouts, short interruptible motion.
- [Roblox appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers), [UIShadow](https://create.roblox.com/docs/reference/engine/classes/UIShadow), [Font](https://create.roblox.com/docs/reference/engine/datatypes/Font): native features and constraints.
No separate Roblox UI repository named “Gloria” was verified; it may be a transcription of Linoria, but that is not assumed.

## Custom image-only launcher
`window = ui:CreateWindow({Title="Workspace", RestoreImage=123456789})`.
`window:SetRestoreImage("rbxassetid://123456789")` updates immediately; nil or empty string restores the local mark. Roblox-hosted images only (numeric ID, rbxassetid, rbxasset or rbxthumb URI); normal Roblox asset permission/moderation requirements apply. No external web URL, darkening, hover tooltip or text. The stable 48×48 ImageButton retains drag threshold, no accidental restore and previous window position/selection. The showcase Controls tab contains local apply/reset examples.
