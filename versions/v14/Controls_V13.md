# V13 live-reference controls review

Reviewed public Ethereal's dark default in the live cloud browser, following the project's official website link, which resolves to https://ethereal-ui.js.org/. Compared runtime accessibility state and computed CSS geometry, not screenshots alone. No account sign-in or data modification.

| Live official reference | Verified observation | Native V13 adaptation |
|---|---|---|
| [Button](https://ethereal-ui.js.org/components/button) | Primary #3b82f6, Default/sm/lg heights 36/32/40px, 10px corner radius, default 12px/500 and large 14px/500. Switched size to lg and Loading on; action became disabled with inline spinner and generated TSX reflected both props. | Ordinary buttons now 10px radius. Existing matched heights, Inter role, theme colors, disabled state and native spinner retained. Compact icon buttons retain existing radius appropriate to their size. |
| [Number Input](https://ethereal-ui.js.org/components/number-input) | Clicked USD100,000 preset, amount and formatted label updated. Currency control 96×36px, steppers 32×32, preset buttons 28px height and 11px text. | Optional Currency/Currencies/Presets config adds native Select control, formatted amount display and interactive preset buttons; responsive wrap and narrow shrink. Existing default simple numeric input is unchanged in GUI/connection count; no actual currency conversion. |
| [OTP / PIN Input](https://ethereal-ui.js.org/components/otp-input) | Six individual 44px-high, 16px/700 cells; Clear reset all digits, focused first field; entering 7 moved focus to the second cell. | Native 44px cells, rounded 12px corners within compact style, individual editing/focus advance/arrow/backspace, filtered multi-character paste, Clear and completion callback. Responsive wrapping limits narrow-screen overflow. Local completion only; no credential verification. SingleField=true retains old full raw TextBox for consumers that require it. |

The visible reference also uses web box shadows, CSS hover alpha, browser-native form semantics. Roblox uses a native UIStroke and actual GuiButtons/TextBoxes; full browser semantics/OS clipboard are not claimed. TextBox's native paste is handled through its changed Text string, with no clipboard API or external access. Checkbox, switch, slider, segmented controls, color/rating/multiselect and all existing V12 shell interactions were preserved rather than changed without a concrete mismatch.

Official native references: [TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox), [GuiButton](https://create.roblox.com/docs/reference/engine/classes/GuiButton), [UI sizing](https://create.roblox.com/docs/ui/size-modifiers), [ScreenGui safe area](https://create.roblox.com/docs/reference/engine/classes/ScreenGui). Main ScreenGui opts out of automatic fullscreen extension so the modal backdrop's explicit safe-area complement does not overlap interactive geometry.

## Verification and weight

The full current-source controls regression passes: preset clicks/amount formatting/currency validation/disabled state, OTP sanitized leading zeros and paste, clear, backspace, silent callback behavior, narrow wrapping, and previous button/field/switch/multiselect/color/rating checks. Native Studio QA remains the authority for real focus behavior and final rendered geometry.

20 alternating matched headless structural runs, 100 ordinary Buttons + 100 ordinary NumberInputs in a preexisting page, ReducedMotion true:
- V12 = 1,600 new/live instances, 3,300 tracked connections; V13 identical.
- V12 p50 62.726ms; V13 p50 64.062ms (+2.13%). This is not a GPU benchmark or a claim of faster absolute loading.
- Segmented six-digit OTP intentionally has more interactive cells: V12 6 objects/8 tracked connections; V13 24/34 (only when OTP instantiated; SingleField=true available).
- Enhanced four-preset, three-currency NumberInput = 31 objects/66 tracked connections. Opt-in only; ordinary variant unchanged. Currency dropdown options remain lazy until opened.

No idle render loop or perpetual effect was introduced.
