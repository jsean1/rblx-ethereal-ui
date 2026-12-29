# Documentation

**Readable source variant:** [V15 formatted source](../versions/v15/readable/) retains the V15 API and original source archive, with pinned formatting and separate verification evidence.

[Home](../README.md) · [Changelog](../CHANGELOG.md) · [Release source integrity](../versions/MANIFEST.md)

**Latest verified release: [V15](../versions/v15/)**. 

## Developer documentation

| Guide | Coverage |
|---|---|
| [Developer API](Developer.md) | Usage, exported factories, configurations, object methods, examples and lifecycle |
| [Controls, display and overlays](ControlsAndOverlays.md) | Input, state, menu and dialog contracts |
| [Charts and dashboard blocks](ChartsAndBlocks.md) | Data inputs, handle methods and composition examples |
| [Build and test](Development.md) | Source layout, reproducible build, regression tests and performance methodology |

## Learn and build

| Guide | Purpose |
|---|---|
| [Visual showcase](Showcase.md) | Illustrated component layouts and icon previews |
| [Getting started](GettingStarted.md) | Set up the ModuleScript and a matching showcase, then build an interface |
| [Architecture](Architecture.md) | Understand source modules, lifecycle, state, lazy mounting and tests |
| [Native icon gallery](Icons.md) | Visual reference for all 35 native icon keys, customization and aliases |
| [Themes](../versions/v15/Themes.md) | Dark default with developer palettes and typography roles |

## Component reference

| Families | Documentation |
|---|---|
| Inputs and actions | [Controls](../versions/v15/Controls.md) |
| Layout and presentation | [Display](../versions/v15/Display.md) |
| Menus, search and dialogs | [Overlays](../versions/v15/Overlays.md) |
| Data visualization | [Charts](../versions/v15/Charts.md) |
| Dashboard compositions | [Blocks](../versions/v15/Blocks.md) |

## Verify and extend

- [V15 release notes](../versions/v15/Release_V15.md) and [showcase](../versions/v15/Demo_V15.md).
- [Native Studio QA](../versions/v15/QA.md): engine behavior and geometry assertions.
- [Performance methodology](../versions/v15/Performance_V15.md): matched structural benchmark and limitations.
- [All version snapshots](../versions/MANIFEST.md): exact source provenance, checksums and preserved history.
- [Upstream attribution](../versions/v15/NOTICE.md): applicable MIT notice.

- [Feature survey](FeatureSurvey.md): existing coverage and future UI improvements.

**Physical shortcut status:** Physical delivery of Ctrl+K and the configurable F4 fallback has not been independently verified. Studio may intercept shortcuts before the experience receives them. Use the visible Quick Search button if a host shortcut is intercepted.

[Popout API](../versions/v15/Popout_V14.md) · [Palette API](../versions/v15/Themes.md) · [Local keybinds](../versions/v15/Controls.md)

## V15 window motion, profile and shortcuts

[Motion configuration](../versions/v15/WindowMotion_V15.md) · [Profile actions](../versions/v15/Profile.md) · [Studio shortcut fallback](../versions/v15/SearchShortcut_V15.md)

V15 supports six validated native per-action motion configurations, actual caller-defined profile actions, and an opt-in function-key fallback for Quick Search. Scoped native and structural checks passed; physical keyboard delivery remains unverified.
