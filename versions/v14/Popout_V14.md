# V14 floating tab views and window focus

A developer may opt a tab into independent floating views. The main tab stays exactly where it is: its page, local widget state, selection, scroll position and existing callbacks are not reparented or cloned. The floating view shares the library UI instance (palette and reduced-motion policy) but has a separate native window and independent content tree.

~~~luau
local reports = window:AddTab({
    Title = "Reports",
    IconName = "chart",
    PopoutEnabled = true,
    Model = model, -- optional caller-owned shared data
    Build = renderReports,
    BuildPopout = renderFloatingReports, -- optional dedicated builder
})

local child, view = reports:PopOut({
    Size = UDim2.fromOffset(720, 480),
})
if child then
    child:Focus()
    -- child:RequestClose() follows normal confirmation and exit motion
    -- child:Destroy() disposes immediately
end
~~~

Window:PopOutTab(tabOrIndexOrTitle, options) is equivalent. Returns a child Window and its only Tab, or nil plus a diagnostic string. The builder is options.BuildPopout, tab BuildPopout, or tab Build (first available); receives (view, context) with SourceTab, SourceWindow, Window, UI, IsPopout=true and optional Model. Existing one-argument builders remain valid. Use a dedicated builder or context-aware closure if it previously captured a particular main window. Imperatively mounted source children without a builder cannot be recreated automatically. Builder errors dispose the failed floating view. Source view is never lazily instantiated as a prerequisite.

An opt-in sidebar row contains a separate 20px native arrow button (Tab.PopoutButton) with an independent hit target; it does not select the source tab. Set Popouts=true on a parent window to opt tabs in, and PopoutEnabled=false to exclude one. While the rail is collapsed, the button is hidden; Quick Search group **Floating windows** exposes the Open [tab] in floating window action without navigating the source page.

Each source Tab owns at most one floating window, up to six per UI instance. Repeating the action restores and focuses the existing view. A child has full-width native content, no visible sidebar, draggable/resizable/maximize/minimize/launcher shell, optional CloseConfirm=false and a separate local search index. Closing destroys the child after exit motion. Destroying the source closes its owned children. Closing a focused child returns focus to its still-visible source where possible; otherwise the most recently raised visible window takes focus. Hiding/minimizing a source does not hide an independent child. Child popouts cannot be nested.

## Focus, keyboard, and selection

Sibling window roots share one ScreenGui; focus raises the whole root as a unit. Pointer hit uses native PlayerGui GUI hit testing when available, with topmost visible rectangle fallback in the test fixture. Window:Focus requests raise/reveal, UI:GetFocusedWindow returns the focused visible expanded window. Keyboard/gamepad selection belongs to its window. An active portal blocks switching focus to an underlying window; dismiss it first. Floating window overlays stay centered on their owning window and retain the exclusive portal.

Header **Ctrl+K** has one UI-scoped dispatcher, not one listener per window. Both LeftControl/RightControl are recognized through native IsKeyDown and tracked input begin/end; tracked modifiers clear on window focus loss. Processed input, hidden/minimized/transitioning window, focused TextBox, active key capture and unrelated modal prevent opening. A palette already open on the focused window can close through the same shortcut. Clicking the visible search trigger is equivalent. Dispatcher disconnects once no windows remain. A Studio editor shortcut or OS shortcut may intercept physical input outside the running Roblox client; native API and simulated signal checks do not certify physical keyboard delivery in a specific environment.

The selected navigation stripe spans the full native highlighted 28px row height, 2px wide, flush to its left/top edge. The negative local offset explicitly compensates UIPadding so the stripe does not protrude. Its animated ghost uses the same full-height geometry. Selected native icon remains blue; no pointer-hover recoloring was reintroduced; collapsed rail hides the stripe, and scrolling/resize/hide/reduced motion stops animation.

## Verification boundary

The standalone structural test tests/run_popout.py checks cold-source and child page state, exact builder calls, repeated-open zero allocations, cap, actual native button activation, left/right modifier events, processed/focus/key-capture exclusion, topmost pointer focus, collapsed-search action, minimize/reopen, externally destroyed root and source-owned cleanup. Ten matched structural open/close cycles check zero retained GUI and connections. Existing Drag and Lifecycle suites remain intact. Native Roblox layout and actual keyboard input require separate Studio testing.

References: [VS Code copy into new window](https://code.visualstudio.com/docs/configure/custom-layout), [Roblox sibling ZIndex](https://create.roblox.com/docs/reference/engine/enums/ZIndexBehavior), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [Instance.Clone](https://create.roblox.com/docs/reference/engine/classes/Instance#Clone). The implementation does not clone a live GUI's external closures or magically share arbitrary mutable data.

**Known issue (V14):** Ctrl+K did not work in a physical Studio test despite passing simulated input and native programmatic checks. Use the Quick Search button beside the avatar. A fix is in development for V15; physical keyboard behavior is not certified.
