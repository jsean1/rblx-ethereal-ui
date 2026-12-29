# V13 live-reference showcase refinement

The public [Ethereal home demo](https://ethereal-ui.js.org/) and the
[Modal component demo](https://ethereal-ui.js.org/components/modal) were
opened and exercised in the cloud browser. These are actual live observations,
not inferred from source alone:

- A prompt suggestion chip filled the actual composer textarea.
- The workflow's Pause action changed the visible control to Resume.
- The Kanban New Task dialog opened with viewport-fixed dimming; adding a
  harmless local example task visibly increased the board count from six to
  seven and displayed the task title.
- The default Center Modal on the Modal documentation opened a centered
  512 × 320.5 CSS-pixel dialog. Its overlay covered the entire measured
  browser viewport (1363 × 936), fixed at x=0, y=0, using a 50% black shade
  and 4px backdrop blur. Cancel removed the open dialog.
- The live Overview reference offers Bar / Area chart choices and a
  timeframe control. V13 adds the actual chart-mode switch to the Roblox
  overview, without duplicating the plot or replacing the separate chart
  gallery.

## Native overview and local actions

The Overview's Revenue view has a compact Area / Bar segmented choice.
Area remains the default, including V10 continuous hover and V12 chart
improvements. Both modes receive the identical supplied current/previous
datasets, existing timeframe choices, unit formatting and headline. A mode
change disposes the previous renderer and mounts exactly one replacement;
the active timeframe follows the new renderer. Re-selecting the same mode is
a no-op. The mode row reserves 30px plus an 8px gap, deducted from the chart
height to preserve the chart and side-card bottom alignment.

Menus & dialogs now includes a standalone native project-settings modal
with a local project-name input and Save action, in addition to confirmation,
settings drawer and notification examples. The report export, table export,
table record drawer, control action dialogs, board's New Task form and
settings drawer all use the common native portal logic.

The component explorer includes a sample USD/EUR/SGD transfer NumberInput
with amount presets and a six-digit, non-secret OTP sample. No real
payment, authentication or external data operations are connected.

## Integration regression

The structural Luau mock verifies that choosing Bar preserves the selected
30D timeframe and actual Current/Previous values (20 and 15 for the first
supplied sample), destroys the old Area renderer, retains a single chart,
and restores Area without losing the timeframe. Same-mode selections do
not recreate the chart.

The modal checks simulate a full 840 × 540 viewport and an inset safe
rectangle [28,52]–[820,516]. The safe-area shade occupies the ordinary
portal. Four disjoint, non-interactive black extension strips cover the
top, bottom, left and right outside its safe bounds, with matching alpha.
Report export, accounts export, record detail drawer, modal and alert
dialog examples, the settings drawer, and Kanban creation all use this
coverage; closing removes the extension. Roblox native safe-area rendering
and system UI layers must still be checked separately. No whole-world blur
is substituted for a GUI backdrop blur.

The actual local Kanban form is filled and submitted in the regression:
its new item appears in the real board model and the modal backdrop is
removed. A real composer suggestion button populates its prompt input.
The V12 native visibility animation preview, V11 chart checks and existing
V10 settings/search/pagination/action regressions remain covered. The
startup marker is ETHEREAL_V13_READY and still waits for the default
entrance to settle; this is not a GPU/startup performance benchmark.

The modal Save callback was exercised with a local project name and verified
on reopening. The enhanced gallery examples were exercised as well: selecting
the first of four numeric presets changes the amount to 5,000, selecting
EUR changes the formatted currency, and the six actual OTP fields preserve a
leading zero, support Clear and first-cell focus, and distribute a pasted
six-digit fake preview code. None of these actions touches a live account.
