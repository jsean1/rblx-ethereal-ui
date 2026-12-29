# V15 developer-selected window motion

V15 retains V14's default native effects and adds independently configurable motion for Open, Close, Minimize, Restore (from minimized), Maximize and Unmaximize (from maximized). It does not introduce a full-window CanvasGroup, a fake fade, or a per-frame animation loop.

```luau
local ui=EtherealUI.new({
    MotionDefaults={
        Open={Style="Slide",Duration=.36,EasingStyle="Cubic",EasingDirection="Out",Direction="Up",Distance=64},
        Close={Style="Slide",Duration=.24,EasingStyle="Quad",EasingDirection="In"},
        Minimize={Style="Outline",Duration=.32},
        Restore={Style="Slide",Direction="Right",Distance=40},
        Maximize={Style="Outline",Duration=.35},
        Unmaximize={Style="Instant"},
    },
})
local window=ui:CreateWindow({Motion={Open={Duration=.30}}})
local ok,err=window:SetMotionConfig({Close={Style="Instant"}})
print(window:GetMotionConfig().Open.Style)
window:ResetMotionConfig()
```

Each action can configure:
- Style: Slide, Outline or Instant. Names are case-insensitive.
- Duration: finite nonnegative seconds; positive values clamp to .12–1.2, zero means snap.
- EasingStyle: Linear, Sine, Quad, Cubic, Quart, Quint, Exponential, Circular (native Enum.EasingStyle or names; Expo/Circ aliases resolve to official names). Overshooting Back/Bounce/Elastic are intentionally rejected.
- EasingDirection: In, Out, InOut (native Enum.EasingDirection or names).
- Direction: Up, Down, Left, Right is the actual travel direction (e.g. Up entrance starts below).
- Distance: finite nonnegative pixels, clamped 0–160.

GetMotionConfig returns independent resolved action tables with canonical names. SetMotionConfig merges validated fields atomically, rejecting unknown or invalid values with false/error; no action is triggered. A changed currently-running action settles before the new config applies. Reset restores UI MotionDefaults plus existing legacy window duration options. UI defaults override legacy options, individual window Motion options override UI defaults. Existing WindowOpenDuration/WindowCloseDuration/WindowTransitionDuration remain supported with their previous .12–.60 caps. AnimateVisibility=false still disables Open/Close; ReducedMotion wins for all actions, including those in-flight. Constructors reject invalid configurations before creating ScreenGui/window instances. Unsupported Fade or arbitrary custom renderers are not advertised.

## Effects and default behavior

- Open/Close Slide moves the actual complete native window at a fixed Size. Close keeps content until completion, blocks input through a temporary shield, and restores exact rest Position when hidden. Default Up/Down travel is 56px, .30/.24s, Quad Out/In respectively.
- Slide for Minimize moves the actual visible launcher into its resting position after the expanded window hides. Restore/Maximize/Unmaximize apply final Size once and move the visible root at that fixed size, then settle Position. Default explicit geometry Slide distance is 32px. It is not a window shrink animation.
- Outline moves the existing noninteractive rounded rectangle surrogate while actual content geometry is committed once. This is the default .28s Quad Out for Minimize/Restore/Maximize/Unmaximize. Open/Close Outline likewise shows/hides actual root immediately while outline moves into/away from its bounds; this is not full-content movement/fade. A confirmed DestroyOnClose still waits for its animated exit.
- Instant applies final state with no motion objects. Any zero duration, ReducedMotion, or the applicable legacy opt-out settles immediately.

OnClose remains once per confirmed close; direct Destroy is immediate. Reopening an in-flight exit cancels pending destruction. Scoped motion locks keep keyboard/portal/input state safe; explicit resize/hide/destroy/reduced-motion settle current objects. A deferred event for the already committed final Size does not cancel a maximize/unmaximize position-only slide. No chart-size tween, texture grouping or repeated layout remount is used.

## References and validation

Based on [Material Design 3 easing/duration](https://m3.material.io/styles/motion/easing-and-duration) and [Radix animation lifecycle](https://www.radix-ui.com/primitives/docs/guides/animation), adapted to official [Roblox TweenService UI animation](https://create.roblox.com/docs/ui/animation), [EasingStyle](https://create.roblox.com/docs/reference/engine/enums/EasingStyle) and [EasingDirection](https://create.roblox.com/docs/reference/engine/enums/EasingDirection). Full-window CanvasGroup textures are avoided because the [official CanvasGroup docs](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup) warn about resizing and memory limits.

The controlled structural test covers all 18 action/style combinations, actual native TweenInfo argument construction, stable Size and final state, atomic validation, defaults/legacy merging, defensive snapshots, runtime config settlement, rapid close/reopen during maximize movement, reduced motion and temporary shield removal. Existing V14 drag/visibility/sidebar/search/close regressions also pass. Native Studio QA is the authority for actual render timing and visual geometry.
