# Viaggi: The Great Race – project notes

Working notes for picking the project up again. Last updated 10 October 2026.
The README covers how to run it and the file layout; this file covers what was
decided, why, and what is still open.

## What it is

A travel race game for iOS, prototyped as a web app. Inspired by Waddingtons'
Go, the BBC's Race Across the World and Ticket to Ride. One player (two-player
planned) gets a list of cities, a time limit and a budget; they collect a
passport stamp in each city and get home before either runs out. The heart of
the game is the departure board: you see what leaves from where you are and
choose under pressure.

- Folder: `/Users/garycrook/TravelGo` (still the old name; the game is "Viaggi: The Great Race")
- Run: `npm start`, then http://localhost:5173 (preview config `travel-go` in `~/.claude/launch.json`)
- Version control: its own git repository, pushed to https://github.com/GaryCrook/Viaggi (branch `main`). GitHub CLI is not installed on this Mac; plain `git push` works.
- The preview server must be `tools/serve.py` (no caching, IPv4 and IPv6). Plain `python -m http.server` served stale files.

## Name

- "Travel Go" was dropped: Go belongs to Hasbro (ex-Waddingtons) and clashes with Go / Pokémon Go.
- "Race Across the World" and "Race Around the World" are out: BBC show title, and an official board game is on sale under it.
- Current name: **Viaggi: The Great Race**. A web search found no blocking use of "Viaggi" for a game. "The Great Race" is a common phrase already used by other games (including a travel-race board game), so it is weak and unprotectable.
- Not done: a proper search of the UK IPO, TMview and USPTO registers (classes 9, 28, 41), and the App Store / Google Play.

## Rules as built

- **Stamps, not souvenirs.** Each listed city gives a passport stamp (90 minutes in town, small fee) with a postcard fact.
- **Clock.** Game time, not real time. The clock jumps when you travel, with a time-lapse on the map. Analogue clock in the header with four faces chosen from Menu > Clock style (stored as `tg-clock`): Platform classic (default, Gary asked for a traditional station clock), Continental station, Ticket hall brass, Modern. Traditional faces are lit amber at night. The Swiss railway clock design was deliberately not copied: it is licensed.
- **Night.** Nothing departs 22:00–06:00. At night the player is automatically booked into a hotel (room, meals, shuttle). No free bench option. Cannot afford the room = journey ends "Out of money".
- **Berths.** An overnight ferry or sleeper train of 7h+ includes a berth: no hotel that night.
- **Disruption.** Forecast strike on day two (8 hours only in single-country games), forecast storms, sudden airport closure with diversion (air only), traffic jams into town. Rail strikes do not stop ferries.
- **Run for it.** A departure you are slightly too late for can be gambled on with a shown chance. Miss it on a standard ticket and the fare is lost; you must buy again. Miss it on a flexible ticket (+25%) and you are moved to the next departure to the same place that day, paying any fare difference (nothing back if it is cheaper); you can cancel for a refund, and if there is no later departure the fare is refunded. Gary's rule, 11 October 2026.
- **Bonus tickets.** Two secret objectives drawn at the start, keep one or both, ±75 points.
- **Scoring.** Three stars (finish, under 80% of budget, under par time) plus points.
- **Route map.** Belongs to the Routes tab (Gary, 12 October 2026, from an airline route-map screenshot). Opening the tab draws spokes from the city you are in to every place served direct, labelled (airport codes by air, names by rail; orange air, green rail, blue ferry), with a caption strip above; the panel keeps the fastest / cheapest / best-value list. With the tab open, tapping another city moves the route map there; tapping it again returns to your own. Outside the tab, tapping a city opens today's departures to it and offers a "Route map from …" button. This replaced the look-up of another city's departure board; that code is dormant.
- **Information.** Own board only, tomorrow's board shown read-only, and a Routes tab giving fastest / cheapest / best-value ways to each listed city.
- **Changes from Gary's iPad testing (11 October 2026).** Tablet-landscape panel scrolls as a whole; tapping a city flips between departures to it and departures from it (repeat look-ups of the same city are free that day); stamps can be collected at any hour, and a late arrival gets the stamp before the hotel; the stamp button and passport slot pulse when a stamp is waiting; the map and clock only go dark from 22:00, matching the no-departures rule.
- **Clarity fixes (11 October 2026).** Departures that leave before you can reach them stay on the board greyed out, labelled "TOO LATE · NEED 1H 20M", with the reason in the detail. After the last stamp a green "Hurry home" banner shows and the home pin pulses. A failed run opens a "You missed it" screen: what it cost, a reminder that you are not rebooked (standard fare lost, flexible fare refunded), and the next departures to the same place with book buttons.
- **Left without a stamp.** On Easy journeys and in training the game asks before you leave ("Leave Amsterdam without your stamp?", with "Get it stamped first" or "Travel on anyway"). On Medium, Hard and the daily challenge, travelling on from a listed city without its stamp shows a "Doh!" alert on arrival ("You left Paris without your stamp ... you will need to go back"), with the number of departures back today; the passport slot is marked in red with ↩ until stamped. Gary, 12 October 2026.
- **Out of money.** The game ends as soon as you cannot afford any departure, a waiting stamp or a hotel room (`stranded` in `game.js`), not only at bedtime. The end screen shows an animated traveller trudging home past a signpost with the distance.
- **Passport stamps** are drawn as border stamps: Schengen rectangle with country letter in a ring of stars, native country name, date, crossing point and a plane, train or ship for how you arrived; UK, Ireland, Türkiye and Serbia have their own shapes.
- **Travel sounds** (`src/sfx.js`): quiet synthesised jet, train or sea sound during the time-lapse; switch in the menu.
- **Thinner flight network (12 October 2026).** The route map showed small cities were over-connected (Tallinn had 35 direct destinations). Route likelihood now depends on the size of both ends: major hubs reach every large city but only about a quarter of regional ones; low-cost carriers concentrate on big cities from big bases. Every city keeps a guaranteed link to its nearest major hub. Averages are now about 37 destinations for a major hub, 27 for a large city and 16 for a regional one. Nearby places are favoured (Gary, 12 October 2026): a network carrier always serves everything within 700 km of its hub, and other routes become less likely with distance. Averages are about 35 / 27 / 17 destinations by city size. London has no direct flight to Nice, Palma, Naples, Valletta, Tallinn, Vilnius, Sofia, Belgrade, Dubrovnik or Ljubljana.
- **Remote cities (tier 4)** have flights only to their own country's hub, so they always need a connection: Tromsø, Kiruna, Oulu, Akureyri, Innsbruck, Ponta Delgada, Ioannina. Edges of Europe (Hard) now uses three of them. Gary's example for a future USA pack: London to Savannah, Georgia.
- **Splash and training.** The game opens on a splash page (purpose, how to play). "Training Flight" is a guided London–Paris–Amsterdam trip with no disruption or tickets; a coach box and a pulsing highlight show the next step, worked out from the game state (`coachStep` in `src/main.js`).
- **No time limit mode.** Chosen on the journey list. No deadline, no bonus tickets, fixed disruption per journey so times compare; the budget still applies. The finish time goes on a top-ten board per journey, stored on the device only (`tg-times-*` in localStorage). A shared online leaderboard needs a server and is not built.
- **Lifelong passport (17 October 2026).** `src/journal.js` keeps a record across all games on the device (`tg-journal` in localStorage): every city ever stamped (first date, how you arrived), totals (distance, journeys won, flights/trains/ferries, nights on board, hotel nights) and nine special stamps for feats (made a run, diverted, sleeper berth, overnight ferry, stamp after 22:00, three stars, win under 60% of budget, ten countries, seven-day streak). "My passport" (splash, journey list, menu) shows the totals, special stamps, progress by country and every stamp on passport pages. The end screen lists what is new.
- **Streaks and daily archive (17 October 2026).** The streak counts consecutive days the daily challenge was won on the day itself; current and best are shown on the daily card, the end screen and the splash button. The archive plays any of the last 30 days' journeys; replays never count towards the streak. The share text now draws the route as stops joined by mode icons and includes the streak. In the iOS app the archive is intended to be part of the paid unlock.
- **Daily challenge.** Four cities from the date, same timetable and disruption for everyone, limits calibrated automatically, best score stored locally, copyable result.

## Air and surface are separate games

Decided by Gary: no mixing flights with trains.

- **By air:** 52 cities on **real routes** (12 October 2026). `src/data/europe-routes.js` lists which airline flies between which game cities and whether it is seasonal; it is generated by `tools/fetch-routes.mjs` from the "Airlines and destinations" tables on 65 Wikipedia airport pages (CC BY-SA 4.0, credited on the splash page). Cities with several airports are merged; far-out secondary airports are excluded. About 2,270 airline routes over 1,000 city pairs and 74 airlines. Frequency is NOT in the data: it is estimated in `realAir` in `world.js` (network carriers daily from their hubs, low-cost routes between small places a few days a week). Seasonal routes fly April–October, or November–April for winter resorts (Innsbruck, Kiruna, Tromsø, Akureyri). Times, flight numbers and fares are still generated. The older invented network (`CARRIERS`, with the thinning and nearby-favoured rules) remains as a fallback if a region has no route list. Airports need a paid transfer into town.
- **What the real data showed:** Europe is densely connected. London reaches 47 of 51 cities in summer; Tallinn really has 34 direct destinations. Only Ioannina, Kiruna, Oulu and Akureyri are truly remote all year. Connections matter mainly through seasons and low-frequency routes.
- **AeroDataBox (for real frequencies, later):** Gary has signed up. Pricing read 12 October 2026: Basic free 400 units/month (no commercial use), Pro about $8 for 5,000, Ultra about $40 for 50,000; calls cost 1, 2 or 6 units by tier. A one-off snapshot of about 65 airports is a few hundred units. The constraint is the terms, not the price: default caching is 7 days and permanent copies are not allowed; keeping data for the subscription period needs Ultra 2 ($75), Mega, Growth ($99) or Scale; resale of raw data is never allowed. Shipping a snapshot inside the game needs their confirmation. The game must never call the API per player.
- **Rail and sail:** trains, sleepers and ferries only, station to station.
  - `rail: 'international'` – only cross-border trains between major cities (tier 1–2), plus cross-border ferries.
  - `rail: 'IT'` / `'ES'` – one country's domestic network only.
  - `domestic: ['ES']` with `rail: 'international'` – international journey with one country's home network open (used for London into Spain).
  - Ferries sail port to port. A ferry is only included if both ports are easy to reach from the station: a taxi (within about 10 miles, nominal fee) or a direct train under two hours (normal fare). Decided by Gary on 11 October 2026; this removed London–Dublin, Dublin–Paris, Amsterdam–Edinburgh, Berlin–Copenhagen and Venice–Athens.
  - Only the part of the network reachable from the journey's home city is shown.
- Rail and ferry fares were cut on 11 October 2026 after Gary found the Baltic Run dearer than real life: rail fares now grow with journey time to the power 0.75 and only partly with local prices; ferries are about a quarter cheaper. Budgets for all rail journeys were reset to match.
- Rail-only cities (`railOnly: true`): Lille, Strasbourg, Lyon, Marseille, Bordeaux, Toulouse, Nantes, Stuttgart, Nuremberg, Leipzig, Dresden, Hanover, Cologne, Hamburg, Turin, Bologna, Florence, Genoa, Palermo, Gdańsk, Seville, Valencia, Zaragoza, Bilbao, Santander.

## Journeys

Air: Daily Challenge, Weekend Dash, The Grand Tour, Edges of Europe (Tromsø, Oulu, Ioannina: no summer flight from London).
Rail and sail: The Channel Triangle, The Alpine Loop, The Iron Road, Biscay or Barcelona (international + Spain), Sol y Sombra (Spain), Il Bel Paese (Italy), L’Hexagone (France), Kreuz und Quer (Germany), The Baltic Run (from London, no flights, international + Germany: Copenhagen, Stockholm, Helsinki, Tallinn, via Cologne and Hamburg as Gary described).

Limits come from `npm run solve`; difficulty is sanity-checked with `node tools/bot.mjs` (30 seeds each).

## Known weaknesses

- **All timetable data is modelled or estimated**, not taken from operators. Rail and ferry durations and frequencies need checking against published timetables. Airline names are real but flights are invented: use licensed data or fictional carriers before release.
- **Difficulty is rough.** Biscay or Barcelona, Il Bel Paese and the Baltic Run are too easy (bot wins 27–30 of 30). Edges of Europe is very hard (5 of 30). The Iron Road is long (about five game days).
- **Helsinki to Gdańsk is a borderline ferry**: the train to Hanko is 1h45, just inside the two-hour rule. Gary said on 11 October 2026 to leave it in for now.
- **The Routes tab weakens the fog of war** and makes look-ups less useful. Could be limited to a few uses a day.
- **Map uses MapLibre with free OpenFreeMap tiles**, not Mapbox (no token). One-line swap in `src/main.js`.
- **The map does not draw while the preview pane is hidden**, which makes screenshots look blank; it is not a bug in the game.

## Parked or not built

- Music: generated location music exists in `src/audio.js` but is not wired in. Gary found it annoying.
- Two-player mode.
- Real timetable data (AeroDataBox snapshot for air; GTFS for rail).
- Timetable versions: routes with start and end dates, seasonal updates, version stamped on each daily challenge.
- Paris–Milan sleeper and a Cologne stop were asked about; left out pending confirmation that the services run.
- iOS app itself.

## Expansion thinking

- Sellable add-ons: Rail Europe (needs about 10 international journeys and 4–5 country networks), World by air (per region), possibly Japan by rail.
- Features, not products: ferries, sleepers, single countries on their own, coaches.
- Free: disruption, seasonal journeys, two-player.
- Later idea: an "Overland" mode (no flying, tight budget).

## Likely next steps

1. Check the name against the trademark registers and app stores.
2. Tune the easy rail journeys; decide whether to limit the Routes tab.
3. Add more international journeys and another country network (Germany, France or Britain).
4. Verify rail and ferry data against real timetables.
5. Add a second training lesson for rail and sail (ferries, sleepers, running for a departure, bonus tickets).
6. Decide the open design questions below.

## Open questions for Gary

Answered 11 October 2026:
- Running out of money ends the game. Settled.
- Subtitle stays "The Great Race" for now.
- Routes tab: undecided. Leave as it is until he has played more.
- Long port connections: settled by the taxi-or-easy-train rule above.

Still open:
- France and Germany networks added 11 October 2026 at Gary's request. Britain is the obvious next one. Should Italy be opened inside international journeys the way Spain is?
- No UK to Scandinavia passenger ferry exists (checked 11 October 2026: Harwich–Esbjerg closed 2014, Newcastle–Bergen 2008, Newcastle–Gothenburg 2006; a Newcastle–Bergen revival is discussed but unconfirmed). Not in the game.

## iOS app and paid packs

### Decisions (Gary, 14 October 2026)
- **Native SwiftUI**, universal app for iPad first and iPhone. The web prototype stays as the design lab.
- **Free version:** training, Weekend Dash and the **daily challenge** (moved to free to bring players back daily).
- **Paid "Europe" unlock:** the other European flight journeys (and the no-time-limit mode).
- **Add-ons:** **Rail & Ferry Europe next**, then **North America flights** soon after; later Asia & Australasia, South America, Africa (consider a Middle East hub pack, and "Round the World" journeys for owners of several regions).
- **Pricing:** to be discussed later. No subscription for now.
- **Android:** wanted later if the iOS version succeeds. The shared JSON data and the fixture tests are designed so a Kotlin port can be checked the same way.
- **iPhone foldable ("iPhone Duo"):** will need its own design; wait until the device is available. Build layouts on size classes so most of it adapts.

### Phase 1 done (14 October 2026): the game rules in Swift
- `data/*.json` is the shared data for iOS and Android, generated from the web prototype's modules by `node tools/export-data.mjs` (also copies them into the Swift package). The JS modules remain the source of truth for now: edit them, then re-export.
- `ios/ViaggiKit` is a Swift package with no user interface: `Util`, `Models`, `World`, `Events`, `Tickets`, `Game`, `Planner` (including route options and the daily challenge), each matching its JS file.
- `node tools/make-fixtures.mjs` records reference results from the JS engine; `cd ios/ViaggiKit && swift test` checks the Swift engine against them. All pass: the 3,060 sample departures, disruption, bonus tickets, 27 whole bot-played games move for move, calibration, route options and daily challenges are identical.
- Porting notes: JavaScript's Math.round, stable sort and Map insertion order are reproduced (`jsRound`, `stableSorted`, `OrderedMap`); storm and closure times are rounded up to whole milliseconds; untimed games get no time bonus in the score (the JS gives Infinity).
- The invented flight network (`CARRIERS` model) was not ported; Swift uses the real route list only.

### iPhone Duo (29 November 2026)
Gary now has the iPhone Duo (foldable: 5.4-inch outer screen, about 466 x 678 points; 7.6-inch inner screen, about 951 x 669 points held open sideways in the Xcode 27.1 simulator, which may not match hardware). The web version now has: safe-area padding for corners, Dynamic Island and home bar; a "paperback" layout when opened sideways (map on the left page, board on the right, dialogs on the right page so nothing sits on the fold); and the Viewport Segments media query, used if the browser reports the fold. Outer screen and inner screen held upright use the existing phone layout. Tested only by resizing a browser, not on the device. For the native app: link against the iOS 27 SDK so it is resizable (apps built with older SDKs are letterboxed), and use size classes (outer compact width, inner regular width).

### Travel agent and travel diary (29 November 2026)
Gary chose these from the "latest Claude models" suggestions, with the rule: no Claude calls during play; use iOS 27's on-device capabilities where possible.
- **Travel agent** (`src/agent.js`): a button above the board opens a chat; the game is paused while it is open (the clock never moves without an action, and the dialog blocks the board). Answers come only from the game's own planner, so it cannot suggest routes that do not exist: ways to a city (fastest, cheapest, best value), whether you can still make it home in time and in what order, where you can sleep on board, the news, and money left. Questions are matched by keywords and city names, with suggestion chips. Not offered in training. In the iOS app: Apple's on-device Foundation Models can understand free-form questions and call these same functions as tools.
- **Travel diary** (`src/diary.js`): the game records the story of each journey (departures, runs, misses, diversions, stamps with their postcard facts, hotels, news, the ending) and writes a day-by-day diary from templates with varied wording. "Read your travel diary" on the end screen; the last ten are kept under My passport. In the iOS app: the on-device model can polish the same notes into freer prose, with the templates as the fallback.

### Native app, first playable build (29 November 2026)
Gary asked for a native app tested through TestFlight, for iPad and iPhone Duo, in place of the web link.
- `ios/Viaggi/Viaggi.xcodeproj`: SwiftUI, iOS 27 deployment target (needed so the Duo gets a resizable app), iPhone and iPad, bundle `com.garycrook.Viaggi`, team A6YZUQQ7BF, linked to the local `ios/ViaggiKit` package. The Viaggi folder is synchronised, so new Swift files there are included automatically.
- Screens: home (training button, journeys by air and by rail and sail), game (MapKit map with pins, route lines, a plane or train that crosses the map during a time-lapse, HUD with time, budget, stamps and menu), panel (news, place, station clock, passport strip, stamp and hotel buttons, departure board with tap-to-open options and Go or Run buttons), and sheets for stamp, night, missed, left without stamp, menu and end. Wide screens (iPad landscape, Duo open) put map and panel side by side; otherwise they are stacked.
- Tested on the iPad Air 13-inch simulator: start Weekend Dash, open Berlin, fly, arrive, stamp, and landscape layout all work. No Duo simulator yet (it comes with Xcode 27.1).
- TestFlight set-up done: display name "Viaggi", export-compliance flag (no non-exempt encryption), category Board Games, privacy manifest (no tracking or data collection), app icon (plane and train joined by an arc, from Gary's sketch; drawn by `tools/make-icon.swift`).
- ViaggiKit loads its JSON from the bundle root: a folder called "Resources" inside the package bundle breaks iOS code signing.
- Build 1 (version 1.0) uploaded to App Store Connect on 29 November 2026. Upload: archive with `-allowProvisioningUpdates`, then `xcodebuild -exportArchive` (method app-store-connect, destination upload) run with `PATH=/usr/bin:/bin:/usr/sbin:/sbin`, because MacPorts rsync breaks the copy step. Each new upload needs a higher build number (`CURRENT_PROJECT_VERSION`). Build 1 (made with Xcode 27.0) never appeared in TestFlight and Apple sent no email; build 2 was made with Xcode 27.2 and uploaded on 2 December 2026. Build 3 (2 December 2026) adds the iPhone Duo fixes: compact outer-screen layout (smaller map, board above the passport strip, icon-only menu when tight), book layout split exactly on the hinge, and board rows clipped inside the board. Tested on the Duo simulator folded and open, including folding mid-flight.
- Build 5 (21 December 2026): fixed the crash on leaving a journey (views unwrapped `model.game!` after `leave()` had cleared it; they are now handed the game), and added the route map: tap a city to draw its direct routes, tap again to clear. It shows only what you can still catch on this leg, today or tomorrow, and nothing that would land after the deadline (Gary, 21 December 2026): thick 3+ departures left today, medium 2, dashed last one, grey dotted if the next is tomorrow. Build 6 took the departure times off the map labels: with them Gary could not see the map. It also added a handle between map and board (drag to resize, double-tap to reset; remembered, separately for the open Duo), made the passport and hotel buttons shallower, and pinned them to the top while the board scrolls. The page returns to the top on arrival in a new city. For another city it counts from the earliest you could arrive there direct. The web version does not have this yet.
- Not yet in the native app: training coach, passport page art, Routes tab (its fastest / cheapest / best-value list), travel agent, diary, clock styles, sounds, journal and streaks, StoreKit, Game Center.

### Next steps (Phase 2 onwards)
1. ~~Create the Xcode app project~~ (done, see above).
2. Screens: map with MapKit (pins, route map, travel animation), departure board, passport and stamps, clock faces, modals (night, missed, left without stamp, out of money, end), splash and training coach. iPad: map and board side by side; iPhone: stacked.
3. StoreKit 2: free tier, "Europe" unlock, "Rail & Ferry Europe" pack, Family Sharing, restore purchases.
4. Game Center leaderboards (daily challenge, no-time-limit times) and iCloud sync of progress.
5. TestFlight, App Store listing, privacy details.
6. Then North America flights (Wikipedia importer can be reused; needs cities, airlines table, journeys, stamps).
7. Before selling: name and trademark search, airline-name advice, keep the route data CC BY-SA and credited, Apple paid-apps agreement.

## Ideas for later

- **USA by air, with a roads expansion** (Gary, 11 October 2026). A new region pack for flights, and a road mode (car or coach) as its surface counterpart, the way rail and sail is for Europe. Not started.

## State at last save (11 October 2026)

Everything described here is built, tried in the preview, committed and pushed.
The public test site is https://garycrook.github.io/Viaggi/ (GitHub Pages from `main`, root); every push updates it within a minute or two.
Nothing is half-finished.

Waiting on Gary's playtesting: whether the travel sounds are right (they could not be heard during development), whether to hide too-late departures instead of greying them, whether to limit the Routes tab, and how the rail and sail journeys feel. Several are known to be too easy (Baltic Run, Biscay or Barcelona, Kreuz und Quer, Il Bel Paese).
