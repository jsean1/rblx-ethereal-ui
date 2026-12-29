# Ethereal Dark only — V4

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
| Hover | #2D2D31 |
| Success | #10B981 |
| Warning | #F59E0B |
| Danger | #F43F5E |
| Chart palette | #3B82F6, #8B5CF6, #10B981, #F59E0B, #F43F5E |

Base colors are taken from the published [Ethereal Default dark stylesheet](https://raw.githubusercontent.com/EtherealHQ/Ethereal-UI/main/packages/ui/src/styles/globals.css). Hover and active navigation shading are deliberately adapted from the dark reference. Roblox uses native Gotham typography rather than browser Inter. The hover treatment increases neutral contrast and font weight; toggle/slider effects use short native Tweens, with ReducedMotion available.

`GetThemeName()` returns Ethereal Dark. V1 compatibility calls to SetTheme("Light") and ToggleTheme return false without changing any colors.
