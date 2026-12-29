# V5 showcase workflow and local actions

Workflow stages now have a summary, expanded detailed description, status metadata,
and a distinct illustrative icon. The requested image-like preview uses small native
GUI compositions (document, palette, dashboard revenue cards and bars, or account table).
These are illustrations of sample activity, not screenshots of a user's desktop,
not fetched assets, and not evidence of an actual AI agent executing work.
Selecting another stage destroys the prior preview; repeated selection does not
rebuild it. Workflow Preview remains in its fixed clipped 100px slot.

The composer includes complete sample asset metadata. Its submission queues a local
follow-up stage, resumes the progress demonstration, adds a trace and notification, and
shows brief feedback. Attachment actions add fictional sample assets, no local file or
account access. The overview Export action displays an actual static CSV text preview
(no upload or file write), and New Report opens a local draft confirmation. Gallery
action callbacks show a reusable toast rather than only writing in Output. Toast and
header dialogs are lazily mounted on first use. Account rows show fictional example
email subtitles, initials, status, and properly formatted revenue.

See the V4 chart navigation notes for usage data source and lazy selection. This V5
test includes stage switching and cleanup, details expansion, pause and submit,
local queue, resume and notification state; the mock does not prove rendered layout.
