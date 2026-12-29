# V15 native account/profile menu

The account menu combines the identity header of Ethereal's [Sidebar block](https://ethereal-ui.js.org/blocks/sidebar) with the visual hierarchy of its [Dropdown component](https://ethereal-ui.js.org/components/dropdown). The actual dropdown sample uses compact rounded rows and managed focus; its example web account actions are not copied as inert Roblox functions. [Radix Dropdown Menu](https://www.radix-ui.com/primitives/docs/components/dropdown-menu) provides the focus/disabled/keyboard design reference. Roblox's [Players](https://create.roblox.com/docs/reference/engine/classes/Players), [Player](https://create.roblox.com/docs/reference/engine/classes/Player) and [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService) provide the native identity and GUI focus APIs.

## Developer API

```lua
local window = ui:CreateWindow({
    Title = "Workspace",
    ProfileRole = "Workspace member", -- optional caller-supplied text
    ProfileActions = {
        {
            Id = "appearance",
            Label = "Appearance",
            IconName = "settings",
            Callback = function(ownerWindow)
                -- navigate through your actual registered settings action
                appearanceEntry:Activate()
            end,
            Group = "Preferences",
        },
        { Separator = true },
        {
            Id = "local-help",
            Label = "Local shortcuts",
            IconName = "controls",
            Callback = function(ownerWindow) showLocalHelp(ownerWindow) end,
        },
        { Id = "later", Label = "Not available", IconName = "lock", Disabled = true },
    },
})
window:SetProfileRole("Analyst")
window:SetProfileActions(newActions)
window:OpenProfileMenu()
window:CloseProfileMenu()
```

ProfileRole is display-only optional text, not a permission or rank. Use nil or empty string to remove it. SetProfileRole and SetProfileActions return success, optional reason; they close an open profile menu before applying changes. GetProfileRole and GetProfileActions return current metadata, with defensive copies of each action. The actions array supports up to 64 entries. Each real action requires a nonempty Label and enabled actions must have a function Callback (Action alias). Id is optional, unique if provided; IconName or Icon names the existing local icon catalog (unrecognized names fall back to arrow-right). Optional Group, Separator, Disabled. Invalid updates are rejected atomically; no callback invented. Callback receives the owning Window and runs only after the menu closes. The avatar button is exposed as Window.ProfileButton; IsProfileMenuOpen reports state. Floating windows default to an identity-only profile instead of silently targeting the source window's settings. Developer can set actions on the floating owner separately.

The menu displays actual local Roblox DisplayName and @Name, the existing header thumbnail (no additional profile-menu network request), initials until a real image is available, and a session indicator. If no local player is available it shows Local preview and Studio session; no fake Administrator role, account verification, clipboard operation, login/logout, email or security settings. Default library profile is identity-only. The showcase may supply actual Appearance, shortcuts and locally read-only session actions.

## Behavior and proof

- Width 236 px preferred, aligned to avatar right edge, 5 px gap; flips above when space requires, clamps within the safe overlay with 6 px margins. Long labels truncate; fixed identity header and scrollable grouped actions at normal sizes; tiny viewport prioritizes accessible actions. 38px portrait with session dot; optional role badge; 30px menu rows and thin separators.
- Actual pointer/touch Activated, enabled row navigation, disabled rows skipped, Up/Down, Return/A, Escape/B and outside tap close. A selectable action invokes once and menu dismisses first. Native focus restores the profile button when still usable.
- Visible, enabled, unlocked window required. Profile is a proper PopupLayer, so ordinary local shortcuts cannot activate behind it. Opening a regular portal closes the profile before capturing focus. Profile-to-profile replacement, minimize/close/hide/destroy, external popup destruction, locked transition and owner destruction dismiss correctly. No CoreGui modifications.
- Theme-bound labels, surfaces, border, icons and status honor app palette without remembering stale fixed colors; avatar image and literal initials remain local identity. No extra idle objects or listeners for configured action metadata. Rows/listeners mount only on open.

`python tests/run_profiles.py /path/to/luau` runs a structural Luau mock against current source modules. Verified actual local identity strings and already-loaded image, asynchronous image property updates and fallback, atomic action validation, 100–2400px viewport placement including flip/resize, no allocations or listener changes during reflow, correct keyboard focus/disabled behavior, callback once, outside/Escape/portal-close selection restoration, actual PopOutTab isolation, root lock, global-hide and complete destruction. With three supplied action rows plus groups/separator, 30 complete opens/closes created 3,240 transient native mock instances (108/open); live instance count 127→127 and active tracked connections 98→98 after all cycles. This is structural geometry/lifecycle evidence, not measured Studio GPU/frame latency. Native review is separate.
