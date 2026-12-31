# Shine Gold design

An Android app for farmers, field executives and the office. English, Telugu
and Kannada. Used outdoors, often on a small phone, often in a hurry.

## The idea

You are standing in the field. The sky is the header, the hills run behind the
page, and the page is a light sheet in front of them. The sky follows the clock
on the phone (`SkyMoment`): blue morning, clear day, peach evening, pale blue
night with a moon. It is always light, so dark text reads on it at any hour.

Not allowed: dark pages, black headers, plain white and green, purple
gradients, decoration that means nothing.

## Colour (`lib/core/theme/app_colors.dart`)

- **Gold** (`sunGradient`, ink text): the one main button of a page, and
  whatever is chosen. Nothing else is solid gold, except days and rays that are
  done.
- **Leaf**: links, icons and lines you can act on.
- **chart1 to chart6**: graphs, tiles and the icon of a setting, always in this
  order. Every farm and person has a colour of their own (`identity`).
- Red only for errors and leaving. Never colour alone: an icon or word says the
  same.
- Every pair of text and background is checked in `theme_contrast_test.dart`.
- Hills never run behind words.

## Selection

One gold pill (`Glide`). It slides to the new choice in 280 ms, front edge
first, and turns round from wherever it is. Used in the navigation, `SkyTabs`,
`ChoiceRow` and farmer/staff. A choice that matters less gets the white pill
(`quiet`). Answers that stand on their own turn gold in place (`ShineChoice`).

## Shape and space

- Smooth corners everywhere through `AppTheme.shape`. Sheet 28, cards 20,
  buttons and fields 16. Radii shrink inwards.
- Steps of 4, sides 16. Cards lift with a soft green shadow, never a hard line.
- Everything that can be tapped is at least 48 high, whatever its icon.
- Numbers use tabular figures. Headlines are balanced over two lines.

## Movement (`AppMotion`)

- Press 120, change 200, pill 280, sheet 300, leave 150. Ease out, always.
- Only the way in is a show: sunrise, 2.1 s signed out and 1.1 s signed in, a
  tap skips it. Wind blows about 9 s, then everything stands still and costs
  nothing. A touch brings a new gust.
- What is finished is kept as a picture (`Freeze`), so only what moves is drawn.
- Reduced motion: the finished picture, no movement.

## Waiting and mistakes

- Saved data first, fresh data after (`SavedNotifier`). Skeletons for a page,
  `SunLoader` inside a button, never a spinner.
- The change shows at once and goes back if the server says no.
- Undo in a toast instead of "Are you sure?".

## Build

- Page: `AppBackground` with `PageHeader`. Pages that open on one big thing:
  `AppBackground.hero`. Own page: `ProfilePage`. Before sign-in: `EntryScene`.
- Lists `RowGroup`, settings `SettingRow`, readings `StatTile`, graphs in
  `charts.dart` and `trend_chart.dart`. Graphs show real data only.
- Check in Telugu and Kannada at 360x640 with large text.
