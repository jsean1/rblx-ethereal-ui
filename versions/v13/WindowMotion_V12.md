# V12 live-window entrance and exit

The actual native window moves vertically by 56px. It enters with a 300ms decelerating Quad-Out position tween, and closes with a shorter 240ms accelerating Quad-In position tween. The window's size, content tree, chart geometry, scroll, selected tab and logical rest position are preserved. Unlike the minimize/maximize outline surrogate introduced earlier, this moves the actual visible window.

## Configuration and compatibility

```luau
local window=ui:CreateWindow({
    Title="Dashboard",
    AnimateVisibility=true,  -- default
    WindowOpenDuration=0.30, -- seconds
    WindowCloseDuration=0.24,
    WindowTransitionDuration=0.28, -- existing minimize/restore/maximize outline duration
})
window:SetVisible(false) -- logically hidden immediately; slide out, then Root.Visible=false
window:SetVisible(true)  -- slide in; interrupts an in-progress close from its current position
print(window:IsVisible(),window:GetPosition())
```

Durations accept finite numbers and clamp to 0.12–0.60 seconds. ReducedMotion and AnimateVisibility=false produce immediate visibility throughout. The first entrance uses the same motion. SetVisible on an already minimized window retains launcher behavior. OnClose is dispatched once when a close is confirmed; DestroyOnClose waits for dismissal to finish. Direct Destroy remains immediate. Explicit reopening cancels the pending animated destruction. The stable logical GetPosition is returned during motion. A closing window keeps Root.Visible true while drawing the exit, while IsVisible already returns false; use IsVisible for logical state.

A transient transparent input shield covers the actual window during movement; selection and focused text inputs are cleared. During dismissal, existing actionable/selectable descendants are made noninteractable or nonselectable only when needed, and newly added descendants are guarded by a temporary listener. Their prior enabled state is restored on completion/interruption. A root lock attribute prevents command palette/overlay shortcuts from opening during motion. Motion state is token-guarded, so prior completion timers cannot destroy reopened windows. Direct size changes, viewport resize, global hide, reduced-motion changes and destruction settle or cancel the current movement. No RenderStepped loop, CanvasGroup texture or per-frame chart resize is introduced.

## Research and rationale

- [Radix animation guide](https://www.radix-ui.com/primitives/docs/guides/animation): controlled visual exit retains rendered content until animation is complete; adapted to native Roblox rather than copying web CSS.
- [Material Design 3 easing and duration](https://m3.material.io/styles/motion/easing-and-duration): entry and exit use distinct pacing; [transition patterns](https://m3.material.io/styles/motion/transitions) include slide transitions without fading. The direction and durations here are intentionally adapted to the compact dark desktop window, not claimed as exact M3 duration tokens.
- [Roblox native UI tweens](https://create.roblox.com/docs/ui/animation): TweenService interpolates GUI properties. [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup) warns about dynamic texture recreation and blank textures on memory exhaustion; the [Roblox rendering explanation](https://create.roblox.com/docs/learn/more/rounded-corners) documents group texture resolution limitations. This implementation does **not** claim a true fade or allocate a full-window CanvasGroup.
- [Roblox accessibility](https://create.roblox.com/docs/production/publishing/accessibility): respect reduced-motion preference; this library settles immediately in reduced-motion mode.

## Regression coverage

The structural suite runs the previous V11 drag/sidebar/search/confirmation regressions and adds a controlled TweenService fixture for actual start/end positions, 56px offset, sizes, active motion, input shielding, logical visibility, interruption from intermediate coordinates, restoration, reduced-motion and viewport/size settlements, delayed DestroyOnClose, callback once, and duration configuration. A no-completion-signal adapter falls back immediately rather than leaving a window locked. Native Roblox Studio QA separately observes intermediate real positions and timing; structural tests are not GPU/visual performance evidence.
