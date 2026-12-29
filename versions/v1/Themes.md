# Two built-in themes
The top-right theme control animates its thumb over 180 ms, updates semantic color bindings and adjusts corner radii without reconstructing the window. Theme defaults are **Ethereal Default Dark** and **Claude Plus Light**, exactly the two presets requested. `GetThemeName()` returns the displayed name, while `GetTheme()` returns Dark/Light for compatibility.

| Role | Ethereal Dark | Claude Plus |
|---|---|---|
| Background | #09090B | #FAF9F5 |
| Card surface | #121215 | #F5F4EF |
| Popover | #18181B | #FFFFFF |
| Elevated / muted control | #18181B | #EDE9DE |
| Text | #FAFAFA | #3D3929 |
| Card text | #FAFAFA | #141413 |
| Muted foreground | #A1A1AA | #6E6D68 |
| Primary | #3B82F6 | #C96442 |
| Primary text | #FFFFFF | #FFFFFF |
| Secondary | #27272A | #E9E6DC |
| Secondary foreground | #FAFAFA | #535146 |
| Accent | #27272A | #E9E6DC |
| Destructive | #F43F5E | #141413 |
| Border | #27272A | #DAD9D4 |
| Sidebar | #121215 | #F5F4EE |
| Input border | #3F3F46 | #B4B2A7 |
| Chart palette 1–5 | #3B82F6 / #8B5CF6 / #10B981 / #F59E0B / #F43F5E | #B05730 / #9C87F5 / #DED8C4 / #DBD3F0 / #B4552D |
| Reference radius | 10 CSS px | 16 CSS px (1.6×) |

Claude Plus source [published theme CSS](https://ethereal-ui.js.org/themes/claude-plus.css), author Luis Llanes, from the Ethereal theme catalog; its light :root tokens are mapped here. OKLCH D65 → OKLab → linear sRGB → gamma-corrected sRGB → clamped 8-bit channel rounding. Ethereal black values come from the [upstream stylesheet](https://raw.githubusercontent.com/EtherealHQ/Ethereal-UI/main/packages/ui/src/styles/globals.css). Success/warning are native semantic fallback colors where the CSS doesn't define them. Roblox uses native Gotham fonts as a substitute for Inter/Outfit and does not implement CSS shadows; individual native widgets map closest semantic roles rather than reproducing browser typography or geometry pixel-for-pixel.

```luau
ui:SetTheme("Claude Plus")
ui:ToggleTheme()
print(ui:GetThemeName()) -- Ethereal Dark
ui:SetReducedMotion(true) -- instant movement for motion-sensitive users
```

No external theme requests or dynamically loaded style dependencies at runtime. Optional Palettes overrides let a developer adjust contrast locally without introducing additional built-in presets.
