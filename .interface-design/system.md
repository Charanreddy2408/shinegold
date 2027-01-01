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

## Glass (`GlassPanel`)

The admin's home opens on one pane of frosted glass with every number the
company counts (`GlassBoard`): two big, three for the company, two for what is
coming up. The sky and the hills are really blurred behind it, so one pane on a
page and never in a list. Words on the sheet stay on solid cards.

- The hills rise behind the glass (`AppBackground.hero(hillsBehind:)`).
- A number that is not known yet is a dash, never 0.
- No graph on top: graphs stand further down, and only when they have
  something to say.

## Shape and space

- Smooth corners everywhere through `AppTheme.shape`. Sheet 28, cards 20,
  buttons and fields 16. Radii shrink inwards.
- Readings are small: `StatTile` is about 80 high, icon and number on one line.
  A phone shows the whole set without scrolling.
- Steps of 4, sides 16. Cards lift with a soft green shadow, never a hard line.
- Everything that can be tapped is at least 48 high, whatever its icon.
- Numbers use tabular figures. Headlines are balanced over two lines.

## Movement (`AppMotion`)

- Press 120, change 200, pill 280, sheet 300, leave 150, refusal 320, landing
  420, first drawing of a graph 700. Ease out, always.
- An icon that changes its meaning swaps in place (`IconSwap`). A form that is
  refused shakes once (`Nudge`), and the words say why.
- Only the way in is a show: sunrise, 1.5 s signed out and 0.65 s signed in, a
  tap skips it. It covers loading and never adds to it. Wind blows about 9 s, then everything stands still and costs
  nothing. A touch brings a new gust.
- What is finished is kept as a picture (`Freeze`), so only what moves is drawn.
- Reduced motion: the finished picture, no movement.

### The motion kit (`lib/shared/motion`)

Motion comes before drawings: when a page needs life, move what is already
there. Springs (`AppSprings`), because a spring can be caught and turned round
half way.

- `SlideToConfirm`: for what cannot be taken back (money arrived, money paid,
  order delivered). In a sheet through `SendSheet(slide: true)`; the keyboard
  does not get round it. The gold follows the finger, a flick is enough, then the tick is
  drawn. With a screen reader it is a button. One on a page, at its foot.
- `CardDeck`: what waits for somebody, as a pile to flick through. Only with
  real work in it, never as decoration.
  On the executive's home it chooses: the button is for the farm on top. The
  first pile after the app opens leans aside once to show that it moves.
- `RollingNumber`: a sum that changes while somebody looks at it. Not for
  numbers that only load.
- `Rise`: the first six parts of a page come in once, 40 ms apart. Never again
  when scrolling back.
- `Unroll`: the new bill comes out like paper. Once, when it is new.
- `GrowIn`: a row that was just added opens up. The rows around it stand still
  otherwise.
- `VoiceWave`: what the microphone hears, while it records. Flat means it is
  covered.
- `DrawnCheck`, `Springy`: the pieces the others are made of.

Not allowed: movement that somebody has to wait for, two things that call for
the eye at once, movement on a list that is scrolled. Reduced motion puts
everything in its place at once.

Spring values and the ideas for the deck, the slide and the rolling digits come
from beUI (beui.dev, MIT licence). The code is our own.

## Waiting and mistakes

- Saved data first, fresh data after (`SavedNotifier`). Skeletons for a page,
  `SunLoader` inside a button, never a spinner.
- The change shows at once and goes back if the server says no.
- Undo in a toast instead of "Are you sure?".
- Every empty or broken page is a window on the field (`WeatherArt`,
  `ShineEmptyState`): sun for nothing yet, cloud for no signal, storm for no
  answer, spade for closed for work, signpost for a lost link. The way out is
  always a button under it.
- A strip at the top says the signal or the server is gone, and opens the
  status page. Work goes on and is sent later.
- Never "0 farms" when the list could not be loaded (`Saved.caption`).
- A refused weighing is kept with its reason. Nothing typed is ever lost.

## Drawn, not borrowed

A picture is used where it says something faster than words, and it always
shows the real number:

- `TruckLoad`: one crate on the truck for each crate weighed; outlines are what
  was planned.
- `WeighDial`: the scale at the farm. `PickupSlip`: the paper slip with its torn
  edge and the farmer's signature. The day of a pickup is a calendar leaf.
- `PlantMark`: how a farm is doing, from flowering to wilted. The word stands
  next to it.
- `DayRing`: the logo's ring, one ray for each farm or part paid.
- `ProductArt`: the sack, bottle or pouch a product comes in, in its own colour,
  until there is a photo.

New pictures use the same flat shapes, the same greens and gold, and light from
the top left. No stock illustrations, no emoji.

## Build

- Page: `AppBackground` with `PageHeader`. Pages that open on one big thing:
  `AppBackground.hero`. Own page: `ProfilePage`. Before sign-in: `EntryScene`.
- Lists `RowGroup`, settings `SettingRow`, readings `StatTile`, graphs in
  `charts.dart`. Graphs show real data only.
- Check in Telugu and Kannada at 360x640 with large text.
