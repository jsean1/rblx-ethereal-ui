# Ethereal Dark only — V8

The Claude Plus preset and top theme toggle have been removed, as requested. One fixed palette is used across controls, cards, hover surfaces, charts, overlays and dashboard screens. No mixed theme states can be requested.

| Role | sRGB |
|---|---|
| Background | #09090B |
| Card | #121215 |
| Elevated / popover | #18181B |
| Border | #27272A |
| Input border | #3F3F46 |
| Text | #FAFAFA |
| Muted | #A1A1AA |
| Primary | #3B82F6 |
| Secondary | #27272A |
| Hover / Accent | #27272A |
| Success | #10B981 |
| Warning | #F59E0B |
| Danger | #F43F5E |
| Chart palette | #3B82F6, #8B5CF6, #10B981, #F59E0B, #F43F5E |

Base colors are taken from the published [Ethereal Default dark stylesheet](https://raw.githubusercontent.com/EtherealHQ/Ethereal-UI/main/packages/ui/src/styles/globals.css). Outline and ghost actions use the upstream neutral Accent hover. Primary/destructive use 90%-opacity color composited over the dark card; secondary uses 80%, matching the [Ethereal Button source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/primitives/button.tsx). Roblox uses the native Inter family where available, with Builder Sans fallback. Hover preserves font weight and geometry; press feedback darkens the interacting surface without dispatching the action. Toggles and sliders use short native Tweens, with ReducedMotion available.

`GetThemeName()` returns Ethereal Dark. V1 compatibility calls to SetTheme("Light") and ToggleTheme return false without changing any colors.
