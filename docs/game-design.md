# Grand Prix — Game design document (v0.1)

December 13, 2026 · Sébastien

> English translation of the original French Claude Doc, which also holds two diagrams missing here: https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8

## Vision and pillars

Grand Prix (working title) is an original single-seater racing game: a driver's career that starts in a small team and ends, if the player earns it, behind the wheel of the best car on the grid. The spirit comes from early-90s F1 games (career, rivalries, sense of speed) and the readable polygonal 3D of that era, without reusing any existing name, track, character, visual or music.

Five pillars guide every decision:

1. **Speed is felt.** Low camera, rising engine sound, scenery rushing by, 60 frames per second minimum.
2. **The seat is earned.** You don't pick your car, you win it by beating rivals and signing with better teams.
3. **Two depths, one game.** Arcade mode is picked up in 30 seconds; simulation mode adds tyres, fuel, pit stops, setup and damage without changing games.
4. **Readable before beautiful.** Low-poly 3D with flat colors: every car, corner and sign reads at a glance, even on the Switch's handheld screen.
5. **Play together.** Local split screen and online races, with leaderboards.

**Target audience (assumption):** players aged 25 to 50 nostalgic for arcade racers, and F1 fans who want strategy without the complexity of an official simulation.

### Inspirations

These games inspire the spirit and some mechanics, never the names, tracks, drivers, visuals or sounds.

| Game | What we keep |
| --- | --- |
| Super Monaco GP | Career, duels against rivals, moves to better teams, sense of speed |
| Formula One Grand Prix | Faithful simulation, detailed setup, driving aids switchable one by one, pit stops and strategy |
| Virtua Racing | Readable polygonal 3D, camera choice, arcade punch |
| Horizon Chase Turbo | Modernized retro homage: bright colors, very readable stylized scenery, sense of speed, instant pick-up, split screen |

The list remains open.

## Setting: F1 in an alternate reality

The game takes place in an alternate reality where the equivalent of F1, the Grand Prix championship (working title), kept open technical regulations. Teams defend very different philosophies, inspired by solutions that really existed or were tried in motor racing.

### Regulations that set limits, not solutions

The Grand Prix Commission, a fictional body, enforces a minimum weight, a maximum fuel flow, maximum dimensions and safety standards. Everything else is free: number of wheels, forced induction, drivetrain, aerodynamics. To balance the field, the Commission adjusts a few parameters each season, for example +15 kg for all-wheel drive or a reduced flow for the turbine. It can also ban a solution deemed dangerous.

### Technologies inspired by real ones

| Technology | Real inspiration | Advantage | Drawback |
| --- | --- | --- | --- |
| Six wheels | 1970s single-seater with four small front wheels | More braking surface and front grip | Weight, wear of the small tyres |
| Turbocharger | 1980s turbo engines | High power | Lag, fuel consumption, reliability |
| Ground effect with skirts | Late-1970s wing cars | Huge downforce without drag | Sudden loss of downforce if the car lifts |
| All-wheel drive | Late-1960s four-wheel-drive experiments | Traction, especially in the rain | Weight, understeer, complexity |
| Gas turbine | Turbine single-seaters raced in the late 1960s | Very smooth power, reliability | Huge lag, fuel consumption |
| Continuously variable transmission | Gearbox tested in F1 in the early 1990s | Engine always at its best rpm | Limited top speed, monotonous sound |
| V12 engine | Large naturally aspirated engines | Linear power, sound | Weight, fuel consumption |

### Tone

The world stays serious: every technology obeys the same physics as the others, with realistic strengths and weaknesses, no magic bonus and no gadget. Originality comes from the alternate history and the technical choices, not from fantasy effects. Humor stays in the scenery and national clichés, never in the driving.

## Career: championship, rivals and transfers

The player earns a seat in the best teams by beating designated rivals, race after race; this is the heart of the game.

### Season structure

- **16 rounds** per season (assumption; 8 in "short season" mode), on 16 fictional tracks.
- Each weekend: free practice (optional), qualifying, race. 28 drivers are entered but only 22 start: the 6 slowest in qualifying fail to qualify. For a player starting at the back of the grid, qualifying is already a goal. In arcade, qualifying comes down to one flying lap.
- Points for the top 10, plus 1 point for the fastest lap. Drivers' and constructors' championships.
- The career lasts as many seasons as the player wants; a "title" is the goal, not a mandatory ending.

### Rivals

Before each race, the player can challenge a better-ranked driver. Beating that rival several times (for example 2 races out of 3) builds reputation and can open up the rival's seat. Losing too often to a driver from a small team lowers the player's standing. Rivals have a personality (aggressive, consistent, cracks under pressure…) that changes their behavior on track.

### Reputation and contract offers

- **Reputation** (0 to 100): rises with results, duel wins and clean overtakes; drops with retirements, caused collisions and defeats against smaller teams.
- **Transfer windows**: mid-season and end of season. Teams whose requirement is below the player's reputation make an offer (length, first or second driver status, objectives).
- **Team objectives**: each contract sets a goal ("finish in the points 6 times"). Missing it can mean being sent back to a weaker team.
- **Teammate**: first opponent to beat, decides first-driver status and access to the best upgrades.

### Car development

Each team has a level per area: engine, chassis, aerodynamics, reliability, pit crew. Constructors' championship points feed a budget that upgrades the car between races. This development is automatic: the player is a driver, not a team manager. Changing teams remains the fastest way to get a better car; lifting a small team is a challenge for loyal players.

### End of career (assumption)

No driver aging in v1. A "Legend" mode after the first title offers to start again at the back of the grid with a cosmetic bonus.

## Game modes

Arcade and simulation are two settings of the same game engine: career, tracks and multiplayer exist in both. The player picks a level at the start of the career and can toggle each system separately ("Custom" mode).

| System | Arcade | Simulation |
| --- | --- | --- |
| Driving aids | ABS and traction control on, racing line shown | Off by default, switchable one by one |
| Gearbox | Automatic | Manual (paddles), automatic possible |
| Tyre wear | No | Yes, depending on compound, style and temperature |
| Fuel and weight | No, infinite tank | Yes, the car gets lighter as it burns fuel |
| Pit stops | No (except light repairs) | Yes: tyres, fuel, front wing |
| Car setup | 3 presets (speed, balance, downforce) | Full setup (see below) |
| Damage | Visual, no lasting effect | Mechanical and persistent, retirement possible |
| Collisions | Forgiving, quick return to track | Physical, race penalties |
| Race length | 5 laps (adjustable) | 25%, 50% or 100% distance |
| Weather | Visual | Affects grip and tyre choice |

### Other modes

- **Quick race**: one track, one team, drive.
- **Practice**: free session under simulation rules (tyres, fuel, damage), with unlimited rewind. Work on lines, braking points and setup before a career weekend: lap telemetry, comparison with your best lap or a ghost, setup changes without going back to the pits.
- **Time trial**: ghost of the best lap, online leaderboards per track.
- **Free championship**: a season without progression, with the team of your choice.
- **Challenges** (assumption, after v1): short scenarios, for example "win with a puncture on the last lap".

### Race options

- **Performance spread**: realistic field (top teams ahead), all cars equal, or random levels. The "equal" option also serves fair online races.
- **Accelerated time** during practice and qualifying sessions, to skip the moments the player sits in the pits.
- **After a retirement**, either: simulate the end of the race at high speed, or watch it from another driver's cockpit.

### Multiplayer

- **Local**: 2-player split screen on every platform, 4 players on PC and home consoles (assumption to validate against Switch performance). Another local option, taking turns on a single machine: each player drives their car for a set number of laps, then the AI takes over while another player drives; in qualifying, everyone takes their turn.
- **Online**: races with up to 12 human drivers, filled up by the AI to a 22-car grid. Private lobbies with a code, and ranked quick matches.
- **Championship with friends**: an asynchronous season or one played over evenings, results stored server-side.
- **Cross-play**: wanted between PC, Mac and browser; with consoles, it depends on each manufacturer's rules (to be confirmed).

| Platform | Local (split screen) | Online, for the player | Online, for the studio |
| --- | --- | --- | --- |
| PC, Mac, Linux | Free | Free | Our servers; optional Steam services (friends, invites) |
| Browser | Free | Free | WebSocket or WebRTC to our servers |
| Switch | Free | Nintendo Switch Online subscription (about $20 a year) | Mandatory Nintendo services, certification |
| PS5 | Free | PS Plus Essential (about $80 a year) for a paid game | Mandatory PlayStation services, certification |
| Xbox | Free | Entry-level Game Pass subscription (about $60 a year) for a paid game | Mandatory Xbox services, certification |

On consoles, a free-to-play game usually escapes the subscription. Cross-play is now accepted by all three manufacturers, provided their rules are followed (accounts, friends, parental controls). Prices taken in [February 2026](https://www.vice.com/en/article/ps-plus-xbox-game-pass-and-nintendo-switch-online-compared-prices-perks-and-the-best-deals/), to check again before release.

## Driving and simulation systems

The physics aims for "believable and playable": a car that reacts to weight, tyres and downforce, without the complexity of a professional simulator. All figures below are starting assumptions, to tune in testing.

### Vehicle physics, the project's priority

- 4-wheel model with weight transfer (braking, acceleration, cornering) and aerodynamic downforce growing with speed.
- Playable with a gamepad (priority, because of the Switch), keyboard and wheel (force feedback on PC).
- Slipstream behind a car and loss of downforce in dirty air: overtakes have to be set up.

A single physics model serves both modes: arcade doesn't simplify the laws, it adds aids (ABS, traction control, stability, assisted steering). The car therefore behaves the same everywhere, and an arcade player who removes the aids discovers the simulation without changing games.

> *"One simulation step" diagram (7 steps, one loop): see the [online version](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).*

Braking, accelerating or steering shifts the weight; each wheel's load changes its grip at the next step.

**Mass and inertia.** Total mass adds up the car, the driver and the fuel, each at its position. The center of gravity and the front-rear distribution move as the tank empties. Yaw inertia decides how fast the car rotates: a six-wheeler or a V12, longer or heavier, turn in more slowly.

**Weight transfer.** This is the heart of driving:

- under braking, load moves to the front: the front bites, the rear goes light and can let go if you turn in too early;
- under acceleration, load moves to the rear: more traction, lighter front, understeer on exit;
- in a corner, the outside wheels load up; anti-roll bars split that transfer between front and rear, which sets the balance;
- its magnitude depends on the center of gravity height, the wheelbase and the track; its speed depends on springs and dampers, simulated wheel by wheel.

**Tyres.** Each tyre's grip depends on its load, slip, temperature, wear, pressure and camber. It grows more slowly than the load: doubling the load doesn't double the grip, which makes the car's balance decisive. A tyre shares its grip between braking, accelerating and cornering: braking hard while steering takes you over the limit. Target model: a simplified Pacejka-style tyre curve, tuned per compound.

**Drivetrain.** Torque curve per engine, turbo or turbine lag, gearbox and adjustable limited-slip differential. Three layouts exist:

- **rear-wheel drive** (most teams): possible oversteer on corner exit, rear tyres worked hard;
- **all-wheel drive**: torque split between both axles, better traction in the rain, but extra weight and understeer;
- **front-wheel drive**: ruled out, unrealistic on a single-seater with this much power; the setting can mention it as a historical failure.

**Aerodynamics.** Downforce and drag grow with the square of speed, with a front-rear balance adjusted by the wings. Ground effect depends on ride height and pitch: under braking, the nose dives and downforce changes. Behind another car, the slipstream reduces drag but the turbulent air reduces downforce.

**Brakes.** Adjustable front-rear bias, disc temperature (cold or overheated brakes work less well), wheel lock-up with flat spots. No ABS in simulation.

**Track and suspension.** Bumps, kerbs and compressions are modeled; a car set too low bottoms out and loses downforce or breaks. Rubber and rain change local grip.

**Grip by zone.** Each section of a track has its own surface: smooth asphalt, bumpy, road joints in street circuits, slippery paint in the rain. This base grip adds to the rubbered-in line.

**Dirty tyres.** After a trip through grass, gravel or over a dirty kerb, the tyres lose grip for a few corners, until the rubber cleans up. A trip off track therefore costs more than the time lost at that moment.

**Engine.** Over-revving wears the engine in simulation: missed shifts or downshifting too early shorten its life, up to failure.

### Understeer and oversteer

The car's balance comes down to one question: which axle reaches its grip limit first?

- **Understeer**: the front slides first. The car "pushes straight on", the steering feels light, adding lock doesn't make the car turn more.
- **Oversteer**: the rear slides first. The rear steps out, the car rotates and needs countersteer; without correction, it spins.

The causes all come from the physics described above:

| Cause | Tends to understeer | Tends to oversteer |
| --- | --- | --- |
| Weight transfer | Accelerating in a corner (front goes light) | Braking while steering, lifting mid-corner (rear goes light) |
| Aerodynamics | Too much rear downforce compared with the front | Too much front downforce; loss of rear downforce in dirty air |
| Anti-roll bars and springs | Stiff front | Stiff rear |
| Limited-slip differential | Heavily locked on corner entry | Heavily locked under acceleration |
| Tyres | Worn, cold or overheated front tyres | Worn, cold or overheated rear tyres |
| Drivetrain | All-wheel drive | Rear-wheel drive with lots of power |
| Fuel | Full tank if the tank sits ahead of the center | Lighter car late in the race if the rear loses load |

The player feels it without looking at a gauge: front or rear tyre squeal, steering going light in understeer, gamepad rumble on the side of the sliding axle, camera following the rotation in oversteer. In simulation, style matters: braking in a straight line and feeding in the throttle calm the car down. In arcade, the stability aid corrects most of it. The setup diagnosis table below shows how to fix each case.

**Feel.** The player must feel the physics: gamepad rumble and force feedback according to load and slip, tyre squeal rising before the limit, camera diving under braking and rolling in corners.

**Implementation (assumption).** The simulation runs at a fixed step, 240 times per second, independently of rendering. Multiplayer requires it too. Godot's built-in vehicle is too simple for this goal: a custom model is planned, with one ray per wheel, the tyre model above and the suspension. Godot's physics engine only handles collisions. An in-game telemetry page (loads, slip, temperatures) will help tune the physics and explain it to players in Practice mode.

### Tyres

- 3 dry compounds (soft, medium, hard) and 2 wet (intermediate, wet). Qualifying adds a very grippy tyre that lasts only 2 or 3 laps, with a limited number of sets per session: every attempt counts.
- Wear from 0 to 100%: grip drops progressively, then falls sharply past a threshold (the "cliff").
- Temperature: cold tyres out of the pits, overheating if the player slides too much. Lock-ups create flat spots (vibration, loss of grip).
- Puncture possible after contact or extreme wear.

### Fuel and weight

- Refueling during the race is allowed, in the spirit of the 90s: the player chooses the amount of fuel at the start and at each stop.
- Every kilo costs time: about 0.03 s per lap per kilo (assumption based on real orders of magnitude). A full tank makes the car slower and heavier under braking.
- Consumption depends on the engine mode (economy, normal, attack) chosen during the race. Running dry = retirement.

### Pit stops

- Tyre change, refueling, front wing replacement, light repairs.
- Calculated duration: team base (pit crew level) + fuel added + repairs. Risk of crew error, higher in small teams. Both cars of a team share the same pit box: if the teammate is already stopping, you have to wait, and a light warns that the box is busy.
- Pit lane speed limit; exceeding it = penalty.
- The race engineer suggests a strategy (1 or 2 stops) that the player can change during the race.

### Co-driver engineer

The race engineer can also call out the road, like a rally co-driver: upcoming corner, its difficulty and the advised speed ("tight left, 90").

- Short voice call, backed by a pictogram at the top of the screen (direction, difficulty from 1 to 6, advised speed).
- Arcade: on by default, it is the main aid to learn a track.
- Simulation: off by default; when on, the advised speed accounts for tyre wear, fuel and rain.
- Calls are configurable: corners only, corners and speed, or nothing. They give way to urgent messages (damage, flags, pits).
- Calls are placed by hand on each track in the editor, to be accurate and well timed.

### Setup

| Setting | Main effect |
| --- | --- |
| Front and rear wings | Downforce versus top speed |
| Gear ratios | Acceleration versus top speed |
| Suspension and anti-roll bars | Stability, kerbs, understeer or oversteer |
| Ride height | Downforce versus risk of bottoming out |
| Camber and tyre pressure | Cornering grip versus wear |
| Brake bias | Stability under braking, lock-ups |

A "setup assistant" turns the player's feedback ("the car understeers on corner entry") into concrete changes, so that setup isn't reserved for experts.

Principle: each setting must have a clear effect, easy to feel and explain. The list is richer than in the reference games, so the assistant and the table below are essential.

| Symptom | Likely cause | Main fix | Other options |
| --- | --- | --- | --- |
| Understeer on corner entry | Overloaded front or saturated front tyres | More front wing | Brake earlier, softer front bar |
| Understeer on corner exit | Front goes light under acceleration | Less differential lock on throttle | Less rear wing, smoother throttle |
| Oversteer under braking | Light rear, too much rear brake | Brake bias to the front | Brake in a straight line, softer rear bar |
| Oversteer under acceleration | Too much torque for the rear tyres | More rear wing | Longer gears on exit, more open differential, traction control in arcade |
| Slow in a straight line | Too much downforce or gears too short | Less wing | Longer gears |
| Weak pull out of slow corners | Gears too long | Shorter gears | Softer compound if the wheels spin |
| Front wheels locking | Too much front brake | Bias to the rear | Brake earlier and less hard |
| Unstable over bumps and kerbs | Suspension too stiff or too low | Softer suspension | Higher ride height |
| Tyres wearing too fast | Compound too soft or car sliding | Harder compound | Fix the balance, adjust camber |

**Setups per track.** Each track keeps two separate setups, one for qualifying and one for the race, saved automatically. The player thus builds a library of setups, which can be shared online and rated (with the API and the time trial leaderboard).

**Steering.** Maximum steering angle depends on the device: reduced on a gamepad to avoid jerky inputs, full on a wheel. This setting is independent of the aids.

### Damage and crashes

In simulation, a mistake costs you. Damage hits specific parts: front wing (loss of downforce), suspension (car pulling to one side), engine (loss of power, possible failure), gearbox (lost gears). A heavy impact at high speed means retirement. No rewind in simulation career; it remains available in arcade, in Practice mode and in modes outside the career.

### Race rules

Flags (yellow, blue, black) and the safety car frame the race. Penalties are set on three levels, then rule by rule in Custom mode, to choose between fun and rigor.

| Offence | None | Lenient | Strict |
| --- | --- | --- | --- |
| Cutting a corner to gain time | Nothing | Warning, then automatic slowdown for a few seconds | Lap deleted in qualifying; 3 warnings = 5 s penalty |
| Causing a collision | Nothing | Warning if the impact is heavy | 5 to 10 s depending on severity, or drive-through |
| Speeding in the pit lane | Nothing | Automatic speed limiter | Drive-through |
| Ignoring blue flags | Nothing | Warning | 5 s, then drive-through if repeated |
| Overtaking under yellow flag | Nothing | Warning, give the place back | Drive-through if the place isn't given back |
| Jump start | Nothing | Nothing | Drive-through |
| Repeated dangerous driving | Nothing | Nothing | Black flag, disqualification |

- Default: Lenient in arcade, Strict in simulation.
- A time penalty is served at the next stop: the car stays still for X seconds before the mechanics start. If the player doesn't stop again, the seconds are added to the final time and the classification is recalculated at the finish. The interface shows the pending penalty ("+5 s") next to the position. A drive-through requires going through the pit lane at limited speed, without stopping, within 3 laps.
- Online, the host of a private lobby chooses the level; ranked matches enforce Strict.
- Stewarding takes the culprit into account: a player pushed by another isn't penalized. This is the trickiest part, to refine in testing.

## Content: teams, drivers, tracks

All content is invented: 14 teams, 28 drivers and 16 fictional tracks, without license or deliberate resemblance to real names. The names below are working proposals, to check (trademarks) before any release.

### Teams

Each team has a home country that justifies its name and character, and a technical concept that changes the driving. As the championship is fictional, its regulations allow solutions that disappeared or were never seen in real F1.

| Team | Country | Colors | Level | Technical concept | Effect on driving | Requirement (reputation) |
| --- | --- | --- | --- | --- | --- | --- |
| Orsini Corse | Italy | Dark red | Top | V12 engine | Superb power and sound, high consumption | 85 |
| Halvorsen Motorsport | Norway | Silver, blue | Top | Balanced, very reliable car | Easy to drive, few retirements | 80 |
| Eisenhardt Motorenbau | Germany | Black, yellow | Front runner | Heavy, powerful engine | Record top speed, long braking | 75 |
| Kestrel GP | United Kingdom | British racing green | Front runner | Wide spoon-shaped front wing | Very precise in slow corners, slow in a straight line | 70 |
| Tamura Engineering | Japan | White, red | Front runner | High-lag turbo | Brutal power on corner exit, wheelspin | 65 |
| Brightwater Racing | United States | Navy blue, white, red | Midfield | Six wheels (four small front wheels) | Huge front braking and grip, fast front tyre wear, heavier | 50 |
| Monteverde | Brazil | Green, yellow | Midfield | Soft suspension, fast pit stops | At ease on bumps and street circuits | 45 |
| Alpenblitz | Switzerland | Red, white | Midfield | Continuously variable transmission, no gears | Ideal acceleration, limited top speed | 45 |
| Calder Works | Scotland | Royal blue, white | Midfield | Ground effect with skirts | Huge downforce, sudden stall past the limit, sensitive to kerbs | 40 |
| Écurie Beauregard | France | Sky blue | Midfield | Very light, narrow chassis | Lively and twitchy, fragile in contact | 35 |
| Aurelia Sport | Spain | Red, gold | Backmarker | Young team, big development budget | Improves fast during the season | 25 |
| Southern Cross Racing | Australia | Green, gold | Backmarker | All-wheel drive | Record traction in the rain and out of slow corners, heavier, understeers | 20 |
| Nordlys Racing | Denmark | Turquoise | Backmarker | Gas turbine | Very smooth power but huge lag, high consumption, very reliable | 15 |
| Fénix Libre | Mexico | Orange, black | Backmarker | Last year's car | Player's starting point, no strength | 0 |

Concepts balance out across tracks: the six-wheeler shines at Port-Lumière, the V12 at Coral Sunset. A career event can get a concept banned by the regulations between two seasons, which reshuffles the cards (assumption).

### Drivers

27 AI drivers (plus the player), each with a nationality, a level (speed, consistency, defense, tyre management) and a personality. A few recurring rivals come back throughout the career: the arrogant reigning champion, the loyal veteran who becomes a mentor, the young prodigy signed at the same time as the player.

### Tracks

16 imaginary tracks, each in a country whose clichés it plays with humorously (scenery, crowd, soundscape), and each with its own driving challenge:

| Track (working name) | Country | Scenery clichés | Type | Challenge |
| --- | --- | --- | --- | --- |
| Port-Lumière | France (Riviera) | Yachts, casino, café terraces | Street, marina | Close walls, no room for error |
| Capital Boulevard | United Kingdom | Double-decker buses, red phone boxes, drizzle | Street, city center | Violent braking, greasy track |
| Vallée de Brenn | Austria | Chalets, alpine pastures, cows with bells | Mountain, elevation | Blind downhill corners |
| Colline del Vino | Italy | Vineyards, cypress trees, tifosi in red | Fast, hilly | Big flat-out curves |
| Schwarzwaldring | Germany | Dark forest, cuckoo clocks, beer steins | Very long lap | Weather changing from one sector to the next |
| Highland Loch | Scotland | Lochs, castle, bagpipes | Fast, bumpy | Mist, blind fast corners |
| Fjordring | Norway | Fjords, northern lights, twilight | Technical | Cold, tyres hard to warm up |
| Atlantic Bay | Portugal | Cliffs, lighthouses, azulejos | Coastal, windy | Gusts on the straights (assumption) |
| Coral Sunset Speedway | United States | Retrowave Miami mood, seafront with palm trees and a cloudy sunset, lit-up buildings in the distance. Pastel pink and turquoise Art Deco facades, purple and cyan neon signs, long straight along the waterfront, convertibles and skaters on the promenade, flamingos in the lagoon, lifeguards in their colorful towers. Late-afternoon race that ends at night, with synthwave on the engineer's radio during the formation lap | Fast, flat | Slipstream, low-downforce setups |
| Lakeside Park | Canada | Red maples, lake, moose | Park, trees | Frequent rain |
| Desierto Rojo | Mexico | Cacti, mariachis in the stands, starry night | Desert, night | Heat, tyre wear |
| Autódromo Rio Verde | Brazil | Samba in the stands, tropical vegetation | Counter-clockwise, bumpy | Sudden storms, humid heat |
| Kurokawa Ring | Japan | Cherry blossoms, Mount Fuji in the background, Ferris wheel, temples | Technical | Sequences of slow corners |
| Dragon Harbour | China (fictional port) | Skyscrapers, lanterns, neon, drone shows (dragon and other mythical figures) | Street, night | Tight chicanes, reflections on the track |
| Raja Grand Circuit | India | Palaces, parade elephants, bright colors | Mixed | Monsoon, torrential rain |
| Coral Coast | Australia | Beach, surfers, kangaroos | Seaside | Sand blown onto the track, variable grip |

The clichés stay kind and caricatural, never mocking the locals. Each track also exists as a reversed or short layout for time trial and multiplayer.

## Art direction, camera, sound, interface

The style is modern low-poly 3D: few polygons, bold flat colors, clean lighting, no photo textures. This choice serves three goals at once: readability, performance on Switch and browser, and a production cost compatible with a small team.

### Visuals

- Cars of 1,500 to 3,000 triangles (assumption), liveries in plain colors per team (1 or 2 colors, rarely 3), clearly readable numbers.
- Stylized scenery: geometric stands, trees and buildings, very visible braking distance boards.
- Restrained effects: sparks, tyre smoke, spray in the rain, light speed blur. Rubber marks build up from qualifying and stay from lap to lap: they draw the racing line and mark braking points, a discreet visual aid. The rubbered-in line also grips slightly more than the rest of the track in simulation (assumption): lap times drop over the weekend, leaving the line to overtake costs grip (marbles off line), and in the rain the marks stay visible but the rubbered line becomes slippery: you have to look for grip beside it.
- An optional "retro" filter (low resolution, limited colors) as a wink, without making it the default style.

### Camera

Four views, switchable at any time: cockpit (useful mirrors), bonnet, close chase, high chase. The field of view widens with speed to strengthen the sensation.

### Sound

- Synthesized engine according to rpm and load, different per engine maker (3 engine sounds).
- Short, useful engineer radio ("front tyres at 70%", "box this lap").
- Energetic original music in menus and replays, off by default during races (adjustable).

### In-race interface

Current gear, speed, position, gap to the car ahead and behind, lap. Simulation adds: wear and temperature of the 4 tyres, fuel remaining in laps, part condition. Track mini-map with positions. A "rival alert" shows where the weekend's rival is.

## Platforms and engine

Recommendation: **Godot 4 with GDScript**, with Unity as plan B if a console release is targeted before the end of 2027. Godot covers PC, Mac, Linux and browser today, for free, and its console porting tools become free for approved developers during 2027, which matches the realistic schedule of a game this size.

| Criterion | Godot 4 | Unity 6 | Unreal Engine 5 | Native web (Three.js or Babylon.js + Vue) |
| --- | --- | --- | --- | --- |
| PC Windows, Mac, Linux | Yes | Yes | Yes (heavier on Mac) | Via browser or an Electron-style wrapper |
| Browser | Yes (WebGL 2), but **not in C#**: GDScript only | Yes, WebGPU production-ready since Unity 6.6 (September 2026), WebGL 2 fallback | No, no official web export | Yes, it is its target |
| Switch, PS5, Xbox | Tools donated to the Godot foundation in December 2026, free for approved studios, rollout during 2027 (Switch in progress); otherwise a paid porting provider | Yes, official and mature support | Yes, but very heavy for the Switch | No |
| Cost | Free, MIT license, no royalties | Free under $200,000 in revenue or funding, then Pro at about $2,310 per year per seat | Free up to $1M in revenue, then 5% royalty | Free |
| Fit for light low-poly | Very good | Very good | Oversized | Good, but everything else must be built (physics, audio, tools) |
| Learning curve for a PHP/Vue developer | Gentle (GDScript close to Python) | Medium (C#) | Steep (C++ or Blueprints) | Gentle on the language side, but lots of engine to write |
| Multiplayer | Built-in network API, WebSocket and WebRTC for the browser, headless server possible | Netcode for GameObjects, many third-party services | Very complete, designed for dedicated servers | Do it yourself |

### Why Godot

- It covers PC, Mac and browser right now, and consoles arrive royalty-free when the game will need them.
- A low-poly style runs very well with the "Compatibility" renderer, the same on browser and Switch.
- GDScript is quick to learn, and it is the only option that keeps the browser export open (web C# is not supported yet).
- No risk of license change: the engine is open source.

### When to prefer Unity

If a publisher or a Switch port is planned before 2028, Unity is the safest choice: its Switch, PlayStation, Xbox and web (WebGPU) exports are mature today. The Pro subscription only becomes mandatory above $200,000 in revenue.

### Why not Vue and Three.js for the game

Vue alone doesn't do 3D: Three.js would make the game, with Vue for menus and interface (or through TresJS, which drives Three.js as Vue components). This pair would make a very good browser game, but the vehicle physics, engine audio and track tools would have to be written from scratch, and consoles would stay out of reach. Their place is elsewhere: the game's website, leaderboards, the online championship dashboard (next section).

### Console access

Whatever the engine, publishing on Switch, PlayStation or Xbox requires approval from each manufacturer (developer program, dev kits, certification). It is an administrative process to start early, often made easier by a publisher.

Sources (accessed December 13, 2026): [console tools donated to Godot](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games), [state of web C# in Godot](https://forum.godotengine.org/t/is-there-an-update-on-exporting-c-projects-to-web/128821), [Unity pricing](https://unity.com/runtime-fee), [Unity 6.6 and WebGPU](https://alternativeto.net/news/2026/9/unity-6-6-adds-webgpu-build-analysis-and-coreclr-prep/), [Unreal license](https://www.unrealengine.com/en-US/license). The lack of an official Unreal web export comes from prior knowledge, not verified here.

## Online services with Rust or Go, Vue, MySQL and DuckDB

The backend, in Rust or Go (to be decided), serves everything that isn't the real-time race: accounts, online championships, leaderboards, ghosts and the game's website. The race itself runs on a dedicated game server, which exchanges car positions several dozen times per second. This server can be a headless Godot, reusing the game's physics, or be written in Rust or Go as well.

> *"Online architecture" diagram (6 components): see the [online version](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).*

Clients send results to the API; so does the race server, which makes it possible to check the results reported by players.

| Component | Role | Tech |
| --- | --- | --- |
| Race server | Syncs cars during an online race, authoritative on collisions and classification | Headless Godot |
| API | Accounts, lobbies, championships with friends, time trial leaderboards, ghost storage, simple matchmaking | Rust or Go |
| Main database | Players, seasons, results, leaderboards | MySQL 8 |
| Analytics | Lap telemetry (sector times, tyre choices, retirements) to balance the AI, teams and tracks | DuckDB on exported Parquet files; ClickHouse if telemetry becomes massive and queried live |
| Website | Game presentation, public leaderboards, championship tracking, admin tools | Vue 3 |

### Points of attention

- **Consoles**: each manufacturer enforces its own services (accounts, friends, matchmaking) and cross-play rules; the API will have to plug into them.
- **Cheating**: time trial times must come with the ghost so they can be replayed and checked.
- **Hosting**: the race server needs machines close to players (latency); the API and website are fine with regular web hosting.

### Latency measurement

Player latency is measured continuously to place servers in the right locations and form playable matches.

- **Before the match**: the game pings each server region and joins the closest; the lobby shows each player's ping.
- **During the race**: the server records each player's ping, its variation (jitter) and lost packets, for example every second.
- **Afterwards**: these measurements join the telemetry (DuckDB, or ClickHouse if the volume grows) with region and platform.
- **Uses**: choose where to open new servers, match players by ping in ranked games, spot races where latency explains collisions before applying a penalty.

## First release scope and milestones

The first playable release aims for a complete loop on little content: 1 well-tuned car, 2 tracks, a 4-race mini-season with a possible team change, in arcade and simulation, on PC and browser.

1. **Driving prototype**: one car, one track, arcade then simulation physics, camera and engine sound. Exit criterion: driving is fun with a gamepad without any other content.
2. **Full race**: 21 AI opponents, start, flags, tyres, fuel, pit stops, damage.
3. **Career loop**: mini-season, rivals, reputation, contract offers, 4 teams.
4. **Multiplayer**: 2-player split screen, then online racing with a dedicated server and API.
5. **Content and polish**: 10 teams, 16 tracks, menus, accessibility, public browser version.
6. **Consoles**: manufacturer approval, porting, certification.

### Assumptions made in this document

- Solo developer (decided), hence low-poly, a free engine and a staged scope: PC and browser first, online and consoles later. The full content (14 teams, 16 tracks) represents several years of solo work; bought or outsourced 3D models, and an in-house track editor, will shorten that.
- 16-race season, 28 entered drivers and 22 cars on the grid, 12 human players maximum online.
- 4-player split screen possible on home consoles, to be confirmed on Switch.
- No official license: all content is invented.
- Business model (decided): paid game at €10, free updates, no microtransactions. Sales must come from word of mouth, driven by competition (leaderboards, time trial), multiplayer and replayability. On consoles, a paid game requires the manufacturer's online subscription to play online.

### Open questions

- Does the browser version serve as a free demo (one track, one team, open time trial leaderboard) to start the snowball effect?
- Championship-specific regulations (to be defined): not a copy of an era, but a coherent world mixing simulation and fun (refueling, exotic technical concepts, rule changes between seasons). Which rules first?
- The player remains a driver only to start with (decided). Will team management (budget, development) come later, in a free update?
- Online multiplayer (decided): it can arrive after the first release, but the code plans for it from the start. Concretely: fixed-step simulation; player inputs separated from race state; even in solo, the race runs on a local server, which split screen also uses; AI and human cars driven through the same interface; one state format shared by replays, ghosts and network. No date is set for the online update.
