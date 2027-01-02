# Shine Gold design

An Android app for farmers, field executives and the office. English, Telugu
and Kannada. Used outdoors, often on a small phone, often in a hurry.

## The idea

You are standing in the field. The sky is the header, a real field runs behind
the page, and the page is a light sheet in front of it. The sky follows the
clock on the phone (`SkyMoment`) in the logo's own colours: fresh green by day,
gold in the evening, soft green at night. It is always light, so dark text reads
on it at any hour. Before the app itself it is always gold.

Not allowed: dark pages, black headers, plain white and green, purple
gradients, decoration that means nothing.

## Colour (`lib/core/theme/app_colors.dart`)

Only the logo's colours: its greens, lime, yellow, gold and amber, and darker
or paler steps of them. No blue, teal, purple or pink anywhere. Red is the one
colour from outside.

- **Gold** (`sunGradient`, ink text): the one main button of a page, and the
  plus of the navigation. Nothing else is solid gold, except days and rays that are done and
  a visit that is going on.
- **Leaf**: links, lines you can act on, and a chosen filter or answer.
- **Icons at the start of a row** (`TintIcon`) are all the same: leaf on
  `leafSoft`. Only a state has a tone of its own: amber for trouble, red for
  leaving. A colour that means nothing is left out.
- **chart1 to chart6**: graphs, tiles and readings, always in this order. Every
  farm and person has a colour of their own (`identity`).
- Colour is flat. Light and shade belong to the sky, the field, the gold button
  and the drawn things (truck, scale, packs), not to tiles, icons or bars.
- Red only for errors and leaving. Never colour alone: an icon or word says the
  same.
- Every pair of text and background is checked in `theme_contrast_test.dart`.
- The field never runs behind words.

## Selection

One pill (`Glide`). It slides to the new choice in 280 ms, front edge first, and
turns round from wherever it is. It has three looks (`PillLook`):

- gold for where you are: the farmer's navigation, farmer/staff, the language
- white on the sky (`SkyTabs.quiet`)
- soft green with a leaf edge for filters and answers on a page (`ChoiceRow`,
  `PlantScale`, the grade), so the one gold thing there stays the button. Also
  for the tab you are on where the navigation has a gold plus

Answers that stand on their own look the same (`ShineChoice`), and a chosen one
takes no more room than before.

## Before the app (`EntryScene`)

The opening, the sign-in and the choice of language are one shot of one field
under a golden sky. Gold is the brand, so it does not follow the clock: people
see these pages for seconds, and one picture can be finished properly.

- The sheet is as high as its form. The button stands right under the fields,
  and everything the form does not need is field.
- Who signs in is chosen by a face (`RolePicker`), so nobody has to read: a
  farmer and a colleague, real photos without a background, looking over the
  edge of their cards. The gold slides behind the chosen one, who steps forward
  while the other steps back. A tick says it without colour.
- A word about a mistake opens above the fields. The fields and the button stay
  under the finger.
- Small phones: the greeting beside the logo under 700 high, the faces beside
  their names where the form needs the room, and out of the way while somebody
  types. Sideways the languages stand in the same line. From 900 wide the form
  stands beside the field.
- In this order: the field glides into its place while the logo flies and the
  sheet rises, then the languages, the farmer, and 100 ms later the colleague.
  The greeting is written last.

The phone's own launch screen comes before all of it, and cannot be left out. It
is the same sky with the logo on it, never an empty card, and the logo goes up
into the sunrise.

## The first page (`BehindOpening`)

Whoever is signed in gets their page from under the opening. It is made while
the sunrise plays, one part between two frames (`InTurn`), and painted once where
nobody sees it. Then the field lifts and the logo flies into its corner, and
nothing else moves. So a new part of a home page goes into its `sheet`, looks
after its own data (`Consumer`), and waits its turn. What may ask the person
something waits until the page is open (`BehindOpening.whenOpen`). The other
tabs are made when nobody has touched the page for a moment.

## Glass (`GlassPanel`)

The admin's home opens on one pane of frosted glass with every number the
company counts (`GlassBoard`): two big, three for the company, two for what is
coming up. The sky and the field are really blurred behind it, so one pane on a
page and never in a list. Words on the sheet stay on solid cards.

The executive's home is its sibling (`GlassBoard.day`): the same pane, icons and
colours, but on top stands the day itself (`DayHead`), how many farms are left
and the ring. The sheet under it starts with the next farm (`NextVisit`): the
pile, and in one row under the thumb the gold button with `SquareAction`s for
ringing the farmer and finding the way. Then one calendar of pickups and
harvests (`ComingUp`), the three places (`PlaceStrip`) and the graphs.

- On a phone under 700 high the day gets smaller, so that the gold button stays
  above the bar in every language.
- A number on the glass leads to what it counts: another tab, or further down.
- One pane. Thin lines keep the readings apart, never a pane on the pane.
- The field rises behind the glass (`AppBackground.hero(hillsBehind:)`).
- A number that is not known yet is a dash, never 0.
- No graph on top: graphs stand further down, and only when they have
  something to say.
- The sheet before sign-in is `FieldGlass`: the field shines through from a
  small blurred picture made once, so it costs nothing while the wind blows. On
  it stands one white card with all the fields, a line between them.

## Shape and space

- The 8 point scale (`AppSpacing`): 8 inside a group, 16 between things and at
  the sides, 24 between sections, 32 around the one big thing. 4 is the half
  step, for two lines that belong together. Nothing in between.
- Smooth corners everywhere through `AppTheme.shape`. Sheet 32, cards 24,
  buttons and fields 16, small things 8.
- Corners fit: what stands in a card turns round the same point as the card.
  `AppSpacing.inner(outer, gap, own:)` is outer less the gap from edge to edge,
  never under half of outer, and eases back to its own radius as the two move
  apart. A card tells what is in it (`Corners.of(context, own)`), so a button,
  photo or mark fits by itself. Never the same radius inside as outside.
- Buttons and fields are 56 high, a row 72, the navigation 72.
- Readings are small: `StatTile` is 72 to 80 high, icon and number on one line.
  A phone shows the whole set without scrolling.
- Cards lift with a soft green shadow, never a hard line.
- Everything that can be tapped is at least 48 high, whatever its icon.
- Numbers use tabular figures. Headlines are balanced over two lines.

## Movement (`AppMotion`)

- Press 120, change 200, pill 280, sheet 300, leave 150, refusal 320, landing
  420, first drawing of a graph 700. Ease out, always.
- An icon that changes its meaning swaps in place (`IconSwap`). A form that is
  refused shakes once (`Nudge`), and the words say why.
- Only the way in is a show: the logo opens in the sunrise and light runs over
  it, 2.4 s for everybody, signed in or not. A tap skips it. What the first page
  needs is loaded behind it. Signed out, the same field glides on to the sign-in
  page, and after logging out the opening plays again.
- The field is a photo that moves (`Meadow`, `shaders/scene.frag`): gusts run
  through the crop as waves of light and the clouds drift. All meadows are one
  scene with one wind. It drops while somebody types, and three minutes after
  the last touch, and then costs nothing. A touch brings a new gust.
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
  On the executive's home it chooses: the row below is for the farm on top. The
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
- `MorphText`: words that turn into other words. Letters both have slide over,
  new ones fade in. Telugu and Kannada move by whole words. Only where the same
  thing changes its name, not for new content.
- `Dissolve`: cleared words sink and leave a glow. Every search bar has it.

## Waiting and mistakes

- Saved data first, fresh data after (`SavedNotifier`). Skeletons for a page,
  `SunLoader` inside a button, never a spinner.
- A page is wrapped once in `SkeletonReveal` (done by `AppBackground` and the
  sheets): grey shapes melt into what they stood for, in 400 ms.
- A button at work stays gold, with light running over it. Its words make way
  for the sun, or turn into what is going on with `busyLabel` ("Signing in…").
  Under 300 ms nothing shows. A button never changes its size or place.
- What was refused shakes (`Nudge`), the button that was pressed does not. Red
  edge, and the reason right beside it, until somebody types.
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

- A page looks for news by itself (`QuietRefresh`): when its tab or the app
  comes back after a minute, and after something is saved. A pull does the same
  and only stretches the page. What is on the screen stays, and nothing turns
  round. Only where somebody waits for the answer itself is there a circle: a
  payment, the state of the app (`showsWork`).
- A button that looks again turns its own mark (`RefreshMark`) and says when it
  has, or why it could not.
- No location: say which of the four it is, with the button that puts it right
  (`LocationAsk`).

## Finding the way

- Executives and admins have a white pill with four tabs that floats over the
  page, each an icon with its name under it, and the gold plus beside it as a
  circle of its own (`FloatingBar`). Over the 32 above the bar the page fades
  into its own colour, and the bar stands on that (`BarFade`). No blur there.
- The plus and the pill grow together into one white card (`PlusMenu`): the
  circles under "Add" start something, the rows under "Open" lead somewhere,
  and the tabs stand at its foot, where they were. The plus turns into a
  cross and the page behind is blurred. The card follows the finger, so it can
  be pulled up and thrown down again. Back, Esc, the cross or a tap beside it
  closes it. On a wide screen the plus stands at the top of the rail and the
  card comes out beside it.
- Pages in the tabs end with a `BarSpace`, 24 above the bar, and have no button
  of their own at the bottom for what the plus already starts.
- The admin's photo in the corner of the dashboard opens their profile, where
  they also log out. An executive's profile is a tab.
- Everybody's leads open at `/leads`. An admin sees who added each one, and
  changes only their own.
- Every farm has a harvest message of its own, for admins and executives. Each
  harvest date is told once.
- Back from any tab goes to the first one, and from there out of the app. It
  also puts the lists back as they were: no words, no filters.
- The bar of a list says which list it looks in ("Search in farms"). When it
  finds nothing it offers the same words to the universal search
  (`SearchWider`).
- The universal search finds farms, farmers, visits, actions, and for admins
  the team.
- The button beside a farm search opens the filters (`showFarmFilters`): size,
  distance, crop. Its number says how many are on, and the gold button counts
  the farms while they are chosen. Everything is worked out on the phone. A farm
  that does not say its size or place is left out only when that is asked.

## Photos

Real photos, not drawn scenes: the field and clouds (`ScenePictures`), and
banners (`PhotoBanner`, `ShinePhoto`). The photo keeps to one side and melts
into light mist, and the words stand on the mist. Sources and licence are in the
README next to the files. A picture of the farm itself always comes first.
Nothing is drawn on a photo for decoration: no plants on the field.

A person's own page opens on their photo, large, with the name and how to reach
them under it (`PersonHead`), and the name moves into the bar once it has
scrolled away. A tap opens any photo of a person large (`PersonPhoto`).

The two people on the sign-in page (`assets/people`) are from a photo library.
A real farmer and a real executive of Shine Gold are better, with their written
consent: same file names, same place of the eyes, and the code stays as it is.

## Letters

One type scale (`AppTypography`): 40, 32, 24, 20, 16, 14, 12, each line a
multiple of 4 high. `test/design_scale_test.dart` keeps the sizes and the gaps.

What matters most is seen first, by size, then weight, then colour:

1. The one number or sentence the page is about: 32 or 40, bold.
2. The title of the page 24, of a section 20.
3. The name of a thing 16, semi-bold, in ink.
4. What is said about it 14, in the softer colour. Captions 12.

One gold button a page. Nothing else may be as loud as the first line.

Every Anek font file has the same line metrics, so English, Telugu and Kannada
sit in the middle of a button alike. See `assets/fonts/README.md` before
replacing one. A long word shrinks a little (`BalancedText`), it never breaks.

## Drawn, not borrowed

A picture is used where it says something faster than words, and it always
shows the real number:

- `TruckLoad`: one crate on the truck for each crate weighed; outlines are what
  was planned.
- `WeighDial`: the scale at the farm. `PickupSlip`: the paper slip with its torn
  edge and the farmer's signature. The day of a pickup is a calendar leaf.
- `PlantMark`: how a farm is doing, from flowering to wilted. The word stands
  next to it.
- `DayRing`: the logo's ring, one ray for each farm or part paid. A ray is short
  and green while it waits, and grows out in gold when it is done.
- `ProductArt`: the sack, bottle or pouch a product comes in, in its own colour,
  until there is a photo.

New pictures use the same flat shapes, the same greens and gold, and light from
the top left. No emoji.

## Build

- Page: `AppBackground` with `PageHeader`. Pages that open on one big thing:
  `AppBackground.hero`. Own page: `ProfilePage`. Before sign-in: `EntryScene`.
- Lists `RowGroup`, settings `SettingRow`, readings `StatTile`, graphs in
  `charts.dart`. Graphs show real data only.
- Check in Telugu and Kannada at 360x640 with large text.
