[layout] Accept rounding card/row radius 14 -> 16 and row padding 14/10 -> 16/12 app-wide (R7)? Recommended yes.
[layout] Should size, stroke and motion tokens (`AppSizes.minTapTarget`, `AppStroke.*`, duration 150 ms) be a follow-up task or part of M5?
[layout] Section headers: store l10n values in sentence case and uppercase in the widget (proposed), or ship uppercase strings in the arb?

## Answers (Marcus, 2026-11-15)
- Dark accent split: ACCEPTED (`primary` #4B93FF text, `primaryFill` #2563EB with white label).
- Badge darkening and amber merge: ACCEPTED.
- R7 (radius 14→16, row padding 14/10→16/12): ACCEPTED, so R7 is DECIDED.
- `AppSizes.minTapTarget` (48), `AppStroke.hairline`/`selected` (1/2), `AppMotion.fast` (150 ms): add in M5.
- Section headers: store in sentence case in `.arb`; the widget uppercases them.
