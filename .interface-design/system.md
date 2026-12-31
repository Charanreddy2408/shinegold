# Shine Gold design system

Follow this on every screen. If a skill disagrees: the brief, then the logo, then this file, then the skill.

## Who and what

- **Field executive**, outdoors, bright sun, one hand, weak signal: see today's farms, start a visit, record it, move on.
- **Admin**, phone or laptop: see what needs attention, open the farm or person, act.
- Feel: a well-kept field notebook. Calm, clear, quick. Many read Telugu or Kannada.

World: rows of saplings, boundary stones, survey pegs, harvest dates, morning light, visit registers.
Colours in it: deep leaf, new leaf, noon sun, wet soil, pale morning sky.

## Signature

1. **Day ring.** The logo's crescent and rays: one ray per farm due today, filled only by finished visits. Real counts only. No farms today, no rays.
2. **Land shape.** A farm is shown by its own boundary when we have it, else its photo, else the first letter of its name. Never a stock tractor.

Rejected: gold gradient headers, rows of identical stat tiles, coloured side stripes, emoji status, icon in a tinted square on everything.

## Colour (`app_colors.dart`, checked by `theme_contrast_test.dart`)

| Token | Value | Only for |
| --- | --- | --- |
| `leaf` | `#0B5D34` | main button, brand header, finished, healthy |
| `sun` | `#FFC72C` | today and needs-you-now, always with `ink` on it |
| `ink` | `#14251B` | text |
| `canvas` | `#F5F8F2` | page |
| `warning` / `error` / `info` | `#9A3B00` / `#B3201D` / `#0F5C86` | state, always with an icon or word |

No gradients. The logo sits only on white or canvas. Light theme only: the app is used in sun.

## Type (`app_typography.dart`)

Anek, bundled, three weights: 500, 600, 700. Sizes 32, 24, 20, 17, 15, 13 (12 under nav icons only).
Tabular figures everywhere. Telugu and Kannada get taller lines through `AppTheme.forLocale`.
Order by weight and colour before size. Titles that can wrap use `BalancedText`. No uppercase labels.

## Space, shape, depth

- Steps 4, 8, 12, 16, 20, 24, 32. Page edge 16. Between groups at least twice the gap inside one.
- Corners 8 tile, 12 control, 16 card, 24 sheet, as `RoundedSuperellipseBorder`. Nested: `AppSpacing.inner(outer, padding)`.
- Depth: hairline border plus the one `cardShadow`. Sheets and floating buttons are the only things higher.

## Motion (`app_motion.dart`)

Press 120 ms to 0.96. Change 200 ms. Sheet 300 ms. Exit 150 ms. `easeOut` in and out, `drawer` for sheets, never ease-in.
Lists, tabs and search results do not animate in. Everything checks `AppMotion.reduced(context)`.

## Behaviour

- One main button per screen. 48 px targets, 8 px apart.
- Saved data first, refresh quietly, say how old it is when offline.
- Reversible action: do it, offer Undo for 5 seconds. Confirm only for permanent deletes and payments.
- Icons: Material rounded, one family. Outlined at rest, filled when selected.
- Every string in English, Telugu and Kannada. Errors say what happened and what to do.
- No made-up numbers.

## Patterns settled while building

- Forms in steps: `StepProgress`, "Step 1 of 3 · Land", one `StepAction` at the bottom, back goes one step. Problems show beside the field after "next", never by disabling it.
- `BottomAction` sits in `Scaffold.bottomNavigationBar`, so toasts float above it. It hides while typing on a tab page.
- Half-filled forms are kept on the phone with `AnswersDraft`. Never the Aadhaar number.
- Few choices: `ShineChoice` in a wrap. Lists: `FarmRow` in a `RowGroup`, past ones grouped by day. Only unusual statuses get a tag.
- Maps: `MapTiles` with `MapCredit`. Small maps are still pictures; editing happens full screen.
- Content is at most 760 wide. `isCramped` (text above 1.15x or under 340 wide) stacks what sits side by side.
- Tabs fade through in 120 ms. Headers are light. Hints are blue, never red.

## The farmer side

- **Farmer**, on a basic phone, maybe reading very little, checking what they owe, what is coming to them and what the soil report said. View only.
- Feel: the passbook and khata they already keep. Large, plain, nothing to work out.

1. **A full sun means all paid.** On the balance card the ring's rays fill with the share of bills paid. The amount is the largest thing on the page.
2. **Money is a passbook.** Dated entries, newest first, by month. Arrow up and out for money paid, arrow down and in for money received, always with the word.
3. **Sign in** with a mobile number and a 6-digit PIN on the number pad. No typing on a letter keyboard anywhere on the farmer side.
4. Five places: Home, Shop, Money, My farm, Profile. No search, no filters that hide things.
5. Body text is `bodyLarge` (17). Amounts are `displaySmall`, `titleLarge` or `titleMedium`, never smaller.
6. Ordering is a typed WhatsApp message to the executive. Only paying needs a decision, and it ends in a page that says plainly: received, not received, or still waiting (do not pay again).
