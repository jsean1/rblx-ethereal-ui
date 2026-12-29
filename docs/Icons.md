# Native icon catalog — V15

The runtime includes 35 lowercase, case-sensitive named icon keys (34 distinct designs: `settings` is the same design as `controls`). Icons are constructed from small, native Roblox Frames, rounded shapes and strokes in a 16×16 coordinate box only when requested. No external icon package, downloaded image, font glyph, asset purchase, or custom Roblox asset ID is required.

![Native icon gallery: all 35 named keys](../assets/icon-catalog.svg)

This static reference uses the actual 16px frame geometry from the verified native icon factory, enlarged for legibility. It is not a Roblox engine screenshot.

## Navigation & layout

| Name | Suggested use |
|---|---|
| `home` | Overview, home or dashboard |
| `grid` | Gallery, components or apps |
| `menu` | Menus, lists or navigation |
| `controls` | Controls, preferences or configuration |
| `settings` | Settings (same sliders icon as controls) |
| `chevron-left` | Previous, back or collapse |
| `chevron-right` | Next, forward or expand |
| `arrow-right` | Continue or open |

## Data, workflow & development

| Name | Suggested use |
|---|---|
| `chart` | Reports and analytics |
| `database` | Data stores and tables |
| `workflow` | Processes, boards or pipelines |
| `terminal` | Console and command output |
| `code` | Developer settings or code |
| `sparkles` | Automation or creative tools |
| `search` | Find and filter |
| `refresh` | Reload or update |

## People, status & security

| Name | Suggested use |
|---|---|
| `users` | Team or accounts |
| `bell` | Alerts and notifications |
| `shield` | Security and permissions |
| `lock` | Restricted or locked |
| `eye` | Preview or visibility |
| `clock` | History or duration |
| `calendar` | Events and scheduling |
| `check` | Confirm or complete |

## Files, connectivity & actions

| Name | Suggested use |
|---|---|
| `file` | Document or source file |
| `folder` | Projects and collections |
| `cloud` | Cloud resources or sync |
| `inbox` | Received items |
| `link` | Links or references |
| `globe` | Regions or public resources |
| `download` | Export |
| `plus` | Add or create |
| `minus` | Minimize or remove |
| `close` | Close or dismiss |
| `more` | Additional actions |

## Usage in existing native widgets

```luau
window:AddTab({Title="Developer tools", IconName="terminal", Build=function(tab)
    ui:Button(tab.Content, {
        Text = "Permissions",
        Icon = "shield",
        Variant = "outline",
        OnClick = function() print("Open local permissions view") end,
    })

    ui:IconButton(tab.Content, {
        Icon = "download",
        Size = "icon",
        OnClick = function() print("Export requested") end,
    })
end})

for _, name in ipairs(ui:GetIcons()) do
    print(name)
end
print(ui:HasIcon("folder")) -- true
print(ui:HasIcon("missing-icon")) -- false
```

`GetIcons()` returns a fresh array; modifying it does not alter the registry. The name list is metadata-only and does not instantiate the icons. Each used native icon follows the widget's color/interaction roles. `Button`, `IconButton` and `CloseButton` accept these names in `Icon`. Buttons also recognize legacy glyph aliases `+` → plus, `×` → close, `✓` → check, `−` → minus, `…` → more and `›` → chevron-right. Unknown button icon strings retain the existing literal text fallback; an unknown sidebar `IconName` draws the existing small rounded-square fallback. Check `HasIcon(name)` to avoid unintended fallbacks. The loading indicator remains separate internal geometry, not a catalog icon.

For a custom sidebar/brand/launcher image, use `Tab:SetIconImage(id)`, `Window:SetBrandImage(id)`, or `Window:SetRestoreImage(id)`. Supply a Roblox-hosted image ID or supported Roblox URI, not a web URL. The user must have access to the asset, and nil/empty resets to the native artwork. See the [V15 release guide](../versions/v15/Release_V15.md).

These are bespoke lightweight vector-like shapes, not copies of a third-party icon asset library or bundled images. Native Roblox rendering can differ across sizes/displays. The icon geometry check is structural (mock), not a screenshot certification.

Related native APIs: [Frame](https://create.roblox.com/docs/reference/engine/classes/Frame), [UICorner](https://create.roblox.com/docs/reference/engine/classes/UICorner), [UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke), [ImageLabel](https://create.roblox.com/docs/reference/engine/classes/ImageLabel).
