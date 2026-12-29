# V9 targeted showcase polish

The Controls button variants no longer have a persistent action-status label.
Opening Details, Export or Create draft shows the relevant dialog; the dialog
itself is the feedback. Refresh and confirmed Archive actions use a transient
toast. Run review opens the existing workflow and starts the local review from
its first stage. No extra visible status text remains above or below Archive.

The Controls workspace sample actions now have a concrete local effect:
Edit opens a form and updates the display name after Save, Duplicate creates
and selects a local copy, and Archive requests confirmation then marks the
selected sample archived. The linked preference preview responds to checkbox
visibility, numeric opacity, density/height, time-range caption and color.
Rating supports half-star values. Session settings and launcher behavior are
unchanged.

Workflow maintains the existing layout and widgets. Board actions update a
real local model; task add/move/removal are checked. Prompt submissions only
report success when a stage is actually added; attachment feedback similarly
reflects the returned attachment ID. The stage preview continues to show
native sample illustrations, not live AI agent activity or desktop screenshots.
All example data are local to the showcase, with no external account or game
mutations.

Run tests/run_demo.py against the combined V9 bundle. It checks the absent
stray label before/after style actions, actual modal confirmations, linked
preview state, workspace and task state, plus the previous V8 gallery, charts,
workflow, multiselect, InfoTip, settings, launcher, and cleanup tests.
