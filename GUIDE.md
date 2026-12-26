# Fighting mechs: where everything is

Four big mechs made completely by code: no uploaded meshes, no Store models. A player chooses one and fights the computer, or another
player by a challenge or in a lobby, in a hi-tech arena with an audience and covers that break. There are four games (duel, two against two, waves and a cup) and four maps (city, ice, lava, orbit).
Every group has its own fight, nobody waits in a line, and every fight can be watched. Fights give points, points unlock paints for the robots, and a board on the wall shows the best players.
Read this before searching the code.

| Robot | Looks | Punch | Shot | Power | Boost (Space) |
|---|---|---|---|---|---|
| **Frost Breaker** | blue and orange, a drill for a hand | Drill Thrust | Ice Bolt, slows | Ice Nova: a ring of cold that stuns and slows | 2, each 22 studs in 0.34 s, a new one every 4 s |
| **Magma Breaker** | crimson and black, horns, a claw, a furnace in the chest | Lava Hook, burns | Fire Bolt, burns | Inferno: breathes fire from the chest | 2, 19 studs in 0.4 s, 5 s |
| **Volt Reaper** | white and violet, thin, two blades | Twin Cut, hits twice | Shock Bolt, drains the shield | Lightning Dash: shoots forward and cuts | 3, 24 studs in 0.28 s, 3 s |
| **Iron Colossus** | army green and brass, huge, a hammer and a tower shield | Quake Hammer, hits all around | Siege Blast, wide | Fortress: for 5 s hardly anything hurts it | 1, 20 studs in 0.5 s, 5 s |

| File | What |
|---|---|
| `src/shared/Mech/Robots.luau` | **The four robots in numbers**: name, colours, size, health, pace, boost, punch, shot, shield, power. Balance is changed here |
| `src/shared/Mech/init.luau` | `Mech.build(ground, id)` makes the model (yields); `Mech.rig(id)` only the list of pieces; `Mech.TAG`, `Mech.FOLDER` |
| `src/shared/Mech/Shape.luau` | Geometry: `plate`, `loft`, `box`, `lathe`, `tube`, `shell`, `rings`, `both`, `mirrored`, `scale` |
| `src/shared/Mech/Meshes.luau` | A Shape into MeshParts: paint (three cartoon shades, from a Sheet or as vertex colours), glow (Neon), the dark line |
| `src/shared/Mech/Sheet.luau` | The colours of a robot as a small picture that its meshes point into. Another picture is another paint |
| `src/shared/Mech/Paints.luau` | **The paints of every robot**: names, prices, colours |
| `src/shared/Mech/Points.luau` | **What a fight is worth** and what one gets for it: points, wins, buying, the next goal. Pure rules |
| `src/shared/Mech/Rig.luau` | Pieces and joints; `pair` draws the right one and mirrors it to the left |
| `src/shared/Mech/Palette.luau` | The colours the pieces are drawn in, one set for each robot |
| `src/shared/Mech/Bodies/<id>/` | The body of each robot, one file for each part of it. `Bodies/Cannon.luau` is the barrel they all have inside the right arm |
| `src/shared/Mech/Pilot.luau` | What it does: walks to a goal (`step`) or where the driver wants (`drive`), seconds into the opening of the cannon. Same numbers on server and client |
| `src/shared/Mech/Motion.luau` | The pose: breathing, steps, the arm into the cannon, four punches (`STYLES`), four powers (`POWERS`), shield, hits, knees, cheering. Pure numbers, no recorded animations |
| `src/shared/Mech/Pose.luau` | Puts a pose on a model of any size |
| `src/shared/Mech/Shot.luau` | One shot in numbers: charge, cooldown, reach, speed, what stops it. Same on server and client |
| `src/shared/Mech/Field.luau` | **Where a mech can be**: the edge, the covers, the way around them, what stands between two points |
| `src/shared/Mech/Fight.luau` | **The rules that are the same for all robots**: who is hit, shield and energy, stun, push, slow, fire |
| `src/shared/Mech/Helm.luau` | On the driver's client: what the driver wants now. `Drive` and `Puppet` write and read it |
| `src/shared/Mech/Puppet.luau` | Client: runs Pilot and Motion for one model, sets the joints every frame, tells Effects what happens |
| `src/shared/Mech/Effects.luau` | Client: what one mech does around itself (light, bolt, sparks, electricity, dust, smoke, blowing up), with sound and shaking |
| `src/shared/Mech/Detail.luau` | **What a weak device does not draw**: three levels for lines, lights, dust, weather and audience. `client/Frames` chooses the level |
| `src/shared/Mech/Glow.luau` | How strongly Neon glows, on the robots and in the arena: the one place to make it weaker or stronger |
| `src/shared/Mech/Burst.luau` | Client: dust, lumps, rings, sparks that bounce, arcs of electricity and burnt places, from a fixed number of parts that are used again |
| `src/shared/Mech/Sounds.luau` | All sounds in one list: id, start, volume, speed; the listener with the limiter |
| `src/shared/Mech/Shake.luau` | Client: camera shake; off when the player has reduced motion switched on |
| `src/shared/Mech/Templates.luau` | Small meshes made once on the server: core and bolt of the shot, lumps, ring |
| `src/shared/Arena/Maps.luau` | **The four maps in numbers**: name, where the covers stand, how much they take, when they come back. Rules, models, the choice screen and Balance all read it |
| `src/shared/Arena/Plan.luau` | What is the same on every map: size, starts, height of the covers |
| `src/shared/Arena/Themes.luau` | **How every map feels**: light, haze, bloom, colours of the steel, weather, which stands are missing. Only numbers and colours |
| `src/shared/Arena/Look/` | What the arena looks like. `init`: `Look.stadium` (the same on every map: gates, stands, screens, `Boards`) and `Look.map(id)`. A map is `City/`, `Ice`, `Lava` or `Orbit`; what they share is in `Kit`, `Slabs` (a floor of broken plates), `Rail`, `Sky`, `Cover`, `Pads`, `Signs` |
| `src/shared/Arena/Light.luau` | Client: the light of a map (from `Themes`), daylight in the hangar |
| `src/shared/Mech/Modes.luau` | **The four games**: id, name, how many seats a lobby has. More in the chapter "The games" |
| `src/shared/Mech/Lessons.luau` | **The training in words**: its steps, and which buttons are there at each |
| `src/shared/Demo/` | `Commands` (the buttons), `Check` (measures the motion), `Preview` (frozen copies in a row, in Edit) |
| `src/server/Demo.server.luau` | The start: builds the four robots, opens and closes the fights, checks everything the clients ask for, writes what every player does into their attributes |
| `src/server/Hall.luau` | **Who may fight whom**: challenges, lobbies, who is busy. Pure rules, no instances; the time is an argument |
| `src/server/Room.luau` | **One fight** of any game: countdown, rounds, waves, training, points, who leaves. As many at the same time as needed, all of them only numbers |
| `src/server/Match.luau` | The two sides of one fight, who stands on them, and which one has won how many rounds |
| `src/server/Waves.luau` | **What attacks in the waves**: how many, which level, how much health. Pure numbers |
| `src/server/Cup.luau` | The rules of the cup: who meets whom, who is out, who wins. Pure rules |
| `src/server/Cups.luau` | Runs the cups: opens their fights one stage after another, writes the board into `ReplicatedStorage.MechCups` |
| `src/server/HallCheck.luau` | Plays the rules of `Hall`, `Match`, `Cup` and `Waves` with names; also the maps: the same for both sides, free starts, room between covers. The last line must be `PASS: all 137` |
| `src/server/HitCheck.luau` | Whether punches and shots hit whom they should, for all pairs of robots, without models: `require(... .HitCheck)()`, the last line must be `PASS: 36 right, 0 wrong` |
| `src/server/Progress.luau` | **Loads, changes and saves what players have reached.** The only one that touches a save; `MechPaint` buys and wears |
| `src/shared/Mech/Cabins.luau` | The cabins for the view from inside the head: a window and colours for each robot, the desk, a stick, a crack. Made once on the server |
| `src/server/Save.luau` | The shape of a save, and its repair when it is loaded |
| `src/server/Ranking.luau` | The leaderboard: an ordered data store, the ten best in the attribute `MechTop` |
| `src/server/ProgressCheck.luau` | Plays the rules of `Points`, `Paints` and `Save`; the last line must be `PASS: all 84` |
| `src/server/Lesson.luau` | The training of one player: when a step is done, what the computer does meanwhile |
| `src/server/Funnel.luau` | How far new players get, for the charts of Roblox. Only in a published game |
| `src/server/StoreCheck.luau` | Writes a save into the real data store of the tests, reads it back, deletes it |
| `src/server/Packages/ProfileStore.luau` | A library, not ours (`licenses/`): one session for each player, autosave. Don't change it, StyLua and Selene leave it out |
| `src/server/Arena.luau` | Puts the arena into the place: invisible walls and a plain floor at once, the stadium and the city some seconds later, the other maps after the robots into `ReplicatedStorage.MechMaps` |
| `src/server/Ring.luau` | The covers in a fight: health, breaking, coming back. No instances, so Balance has them too |
| `src/server/Fighter.luau` | One mech on the server: weapons, power, shield, health, what hits left behind. Whoever commands it only writes wishes into it |
| `src/server/Brain.luau` | The computer in a mech. It uses the same wishes as a driver; how good it is comes from `Levels` |
| `src/shared/Mech/Levels.luau` | **How hard the computer is**: Easy, Normal, Hard, Extreme in numbers |
| `src/server/Balance.luau` | Lets the computer fight every pair hundreds of times without models and counts who wins |
| `src/server/Clock.luau` | The time the fight counts with; Balance runs it faster |
| `src/server/Ground.luau` | The height of the ground under a point |
| `src/server/Cockpit.luau` | Getting in and out, one for each player who fights: the driver, the hidden character |
| `src/client/Choose/` | The screen where the player chooses: `init` (keys, camera, asks the server), `Stage` (the hangar, 3000 studs up, only on this client), `Panel` (the words and buttons), `Rivals` (the list of players and the lobby), `Colors` (points and paints), `Draw` (what all are drawn with) |
| `src/client/Seen.client.luau` | **Shows the one fight this player sees**: makes the robots of it, copies its state for all other client scripts, hides players who are in other fights |
| `src/client/Buttons/` | `init` (the buttons, keys and gamepad of a fight), `Round` (one round button under the thumb), `Icons` (their signs, drawn with lines). See "On a phone" |
| `src/client/Frames.client.luau` | Counts frames in a fight and lowers the level of `Detail` on a device that is too slow |
| `src/client/Between.client.luau` | A mech that comes between the camera and the own one is see-through |
| `src/client/People.luau` | The other players as the server says it: what they do, what a press on them does; asks the server (`wish`) |
| `src/client/Invite.client.luau` | The plate "X CHALLENGES YOU" with yes and no |
| `src/client/Cup.client.luau` | The board of the cup, for its players who don't drive right now: big between the fights, small in the corner while they see another fight of it |
| `src/client/Tags.client.luau` | The signs over the heads when more than two mechs fight: green for friends, red for enemies |
| `src/client/Models.luau` | The four robots of the server, once they have arrived completely |
| `src/client/Mine.luau` | The own save as the server said it last, for everything on the screen that needs it |
| `src/client/` | `Mechs` (every model tagged `Mech` gets a Puppet), `Hud` (health, energy, wins, the words of a round), `Keys` (what the keys are called), `Lesson` (the training on the screen, and the way to the first paint), `Drive` (camera, crosshair and the wishes of the driver), `Watch` (the camera of a player who watches), `Letters` (text whose letters shake), `Cabin` (the view from inside: puts the cabin in front of the camera; `Displays` the three screens, `Clear` hides own pieces in front of the crosshair) |
| `src/client/Arena/` | The arena comes alive: `Map` (puts the map of the fight one sees into the world), `Weather` (snow, embers), `Story` (tells the others what happens in the fight), `Covers` (makes the covers of the map; plates fly off), `Crowd` (audience and lights), `Screens`, `Board` (what the leaderboards show), `Noise` (the audience and the horn), `View` (the camera of a player on foot stays inside) |
| `publish/` | For the page of the game: icon, thumbnails, and `OBJAVA.md` with name, description, the owner's steps. The film is `captures/promo-video.mp4`, its raw takes and scripts are in `captures/film/` (both not in git) |

## How it works

- Axes: the robot looks along -Z, its right is +X. A plate faces -Z of its frame. Everything is in studs; it stands on y = 0
  and is about 39 studs tall with its blades.
- Every piece is up to three MeshParts: `<Name>` (armour, holds the `Joint` Motor6D), `<Name>_glow`, `<Name>_line`.
  Only `Hips` is anchored. Move a piece with `Joint.Transform`; it turns around its own joint.
- A plate gets its sharp fold from `ridge` (a crease); `peak` (one point) looks like a pebble on big plates.
- The dark line is the same solid, grown by `line` studs and turned inside out, in near black.
- The right forearm: `Plate1A`-`Plate4C` (four rows of three, hinged at the back edge), `Drill1`-`Drill4` (quarters of the
  weapon: drill, claw, sword or hammer), `Intake`, `Impeller`, and inside the tube `Barrel1`, `Barrel2`, `Muzzle`, `Flap1`-`Flap4`.
- All bodies have the same names of pieces, or Motion can't move them. `Skirt` and `HipGuard` may be missing.
- Pieces are drawn in one size and the model is that times `robot.scale`. Motion counts in the drawn size; Pilot, Fight and Shot in the
  world. `Pose.scaled` goes from one to the other.

| Measured in Studio | MeshParts | Triangles |
|---|---|---|
| Frost | 184 | 33,748 |
| Magma | 172 | 35,144 |
| Volt | 180 | 21,782 |
| Colossus | 155 | 34,614 |

All four are built one after another at the start, 11 to 14 s together, and wait in `ReplicatedStorage.MechRobots`. The arena and the
hangar use clones, so choosing a robot takes no time.

## A new robot

1. Colours in `Palette`, a body in `Bodies/<id>/` with the same pieces, numbers in `Robots`, and its id in `Robots.list`.
2. Measure `muzzle` (cannon out, from the ground under it), `reactor` and `shield.middle` from the body.
3. `Demo.Check` must say PASS, then look at it with `Demo.Preview`, then run `Balance`.

## How it moves

- The server decides, clients draw. The model carries the attributes `Goal`, `Cannon`, `Root`, `Open`, `Target`; every client computes
  the pose itself, so nothing is sent for the joints. On the server the joints stay in the rest pose: for a hit or a shot use
  the numbers of Pilot, not the positions of parts there.
- Feet: a foot on the ground stays where it was put, the leg bends to reach it (`leg`). Steps are placed ahead of the body.
- The cannon is one time line of 3.2 s (`part(from, length, ease)` in Motion): wind up, arm up, plates lift, drill splits,
  barrel out, plates lock like petals, flaps open. Closing runs the same line back, 1.35 times faster. It stops before it
  opens and closes before it walks.
- Knees and ankles turn around one fixed axis (`hinged`). When the bend was taken from the direction to the foot, the shin turned over
  as soon as the mech knelt.
- Arms turn the shortest way (`turnTo`) and never faster than `ARM_FASTEST`: a folded arm has two ways to open again and changed over in one
  frame before that.
- A hit changes the speed at once; the feet follow a smoothed one (`expected`), or the foot in the air jumps.
- `Motion.landed` is "R" or "L" in the frame a foot comes down; `Motion.locked` turns true when the cannon locks. Dust, sound
  and camera shake hang on them.
- One pose costs 0.025 ms (measured in Studio on this computer).

## How it fights

- Who fights is in the next chapter. On a client `ReplicatedStorage` has the attribute `MechFight` of the fight it shows: `ready` (the countdown, nobody moves), `lesson` (a training), `on`, `break` (between two waves) or `over`.
- Punch: `Act` tells every client `Punch` and the time. It lands at the moments in `punch.hits`, if the enemy is within its reach and arc then. The last
  0.12 s nothing stops it, so two punches at the same moment both hit; before that rule the mech that is updated first won nearly always.
- **Whom a punch goes for** (`Fight.notices`, since 2026-12-26): the enemy nearest to the crosshair, up to 60 degrees beside it and 8 studs farther than it reaches,
  and then always the same one. The body turns to it in time from any side and the mech lunges until it reaches it (`Fight.lunges`, at most 30 studs a
  second). Before that the picture showed the arm at the enemy while the server hit nothing: the body still looked where it had walked, or the last hit had
  thrown the enemy a step too far. A boost, a stun or enough distance still saves the enemy. Server (`Fighter`) and clients (`Puppet`) choose alike.
- Power (R): `Act` tells `Power` and the time, it acts from `release` to `till`. At the start of a round it is ready after 45% of its cooldown. A
  stun before `release` stops it, and then it is back after 35%.
- What hits leave behind: `ChillUntil` (55% of the speed), `Burning` (2.4 damage a second until the fire is used up), shock (takes
  shield energy). `FortressUntil`: less damage, no stun, nothing stays behind.
- Boost (owner's wish, 2026-12-25): a short jump to any side on jets, for the driver and the computer. How many, how far and how fast is `boost` in `Robots`; `BoostFull` is
  the time when all are loaded again, and from it everybody counts how many there are (`Fight.boosts`). It never hurts anybody. Not while stunned, frozen ones go half as far, not in a punch,
  a power or a charging shot; a punch pressed in it comes right after it. No shield during it, and a stun ends it at once. The name is Boost because Volt's power is already a dash.
  The driver's client starts it without waiting for the server, 35 ms after the key.
- Shield: held, stops 80 to 92% of what comes from the front, costs energy. Without energy it breaks and the mech is stunned for longer.
- `Fighter:hurt` is the only place that takes health. It throws the mech back, stuns it, and tells the clients `Hurt` (push, stun, damage,
  blocked). After a stun it is steady for 1.7 s, or the first hit would win the round.
- Attributes for the look: `Health`, `Energy`, `Wins`, `Guard`, `Down`, `Cheer`, `Robot`, `PowerAt`, `Side` (-1 or 1; more than one mech can have the same, they never hurt each other), `Who` (the name of the player in it),
  `Full` (its whole health, when that is not the usual one of the robot; `Robots.left(model)` is the share it has left), `Arrives` (it came in the middle of the fight, for the effect).
- While the power loads, the letters on its button shake one by one and the seconds count down (owner's wish, 2026-12-25): `Letters`, with a kick
  whenever the number changes. How strong it is, is at the top of `Buttons` and `Letters`; with reduced motion it hardly shakes.
- Thrown against the wall or a cover faster than `SLAM`, a mech loses a little health and is pushed back.
- Below 35% health it smokes. Knocked out: on its knees, all lights off, the winner lifts its drill.
- The brain plans `shoot`, `rush`, `back` or `hide`: after a shot, when it is hurt or out of shield energy it goes behind a cover near it, about once a round. When its enemy
  hides, it goes around, or shoots the cover to pieces. It chooses its aiming mistake once for each shot. When that changed with every thought, the barrel
  never settled and it hardly ever fired.
- Duels last 35 to 65 s a round, and every round is another pair.
- Balance (2026-12-25, with the boost, 800 fights a pair): Frost wins 48%, Magma 51%, Volt 50%, Colossus 51%; no pair is worse than 41 to 59. Each robot boosts about 3 times a
  fight. The boost helped Volt most and Colossus least, so Volt got less health and a weaker power, Colossus more health. Goal after a
  change: every robot 45 to 55%, every pair 35 to 65. With 300 fights a result can be 6% off (Volt against Colossus gave 57 and 71), so decide with 700
  or more. It measures the computer, not players.

## Who fights whom

- The rules of the owner (2026-12-25): the player chooses between the computer and a real player. **Who fights the computer stays with it: nobody
  comes into that fight, and no challenge arrives there.** Against a player: challenge somebody of this server, or sit together in a lobby.
- What a player does is the attribute `MechDoing`: `new` (not trained yet), `free`, `lobby`, `computer` or `duel` (any game with players). Only who is free can be challenged. `MechCup` is the id of the cup one is in.
- A challenge lasts 15 s (`ASK_LASTS`). After a no the same player can be asked again after 20 s (`ASK_AGAIN`). When both ask each other, it counts as a yes.
- A lobby has 2 to 8 seats, by its game. When all who sit in it, at least two, have pressed FIGHT, it begins; whoever takes another robot has to press FIGHT again. A challenge that was accepted makes
  a lobby too, so after every match both sit in one, with the matches they won against each other, and a rematch is FIGHT again.
- Whoever leaves, dies, disconnects or presses nothing for 40 s (`AWAY`) in the middle of a match has lost it and is out of the lobby; the other one goes back to it.
- Between players the first with 3 won rounds wins the match (`WINS` in `Match`, owner, 2026-12-25). Against the computer the rounds go on until the player leaves; in a cup the first with 2.
- A new player can't be challenged and sees only the computer until the training is over.
- **There is one circle for all fights**, each on its own map. On the server a fight is a folder in `ReplicatedStorage.MechRooms`: attributes `MechGame` (the id of the game, `show` for the two computers), `MechMap`, `MechPlace` (`alone` or `inside`, with others),
  `MechFight`, `MechTitle`, `MechStart`, `MechLevel`, `MechWave`, a child `Mech` with the attributes of a mech for everyone who fights, and `Covers`. No model of a robot is in the world on the server.
  The attribute `MechRoom` of a player says which one their client shows. `Seen` copies it to the places where the other client scripts look:
  local models with the tag `Mech`, the attributes of `ReplicatedStorage`, the covers. So those scripts know nothing about rooms.
- Shots and blows come over one RemoteEvent, `MechTell`, only to who sees that room; `Seen` fires them into the BindableEvents `Shot` and `Act` of the local model.
- The room `show` is two computers. Everybody on foot or in the hangar who watches nobody sees it; without anybody it stands still.
- `MechHall(wish, robot, about)` is the RemoteFunction for everything about players: `challenge`, `accept`, `decline`, `cancel`, `open` (with `{game, level, map}`), `game` (the same three again,
  for the host), `enter`, `quit` (also out of a cup between two fights), `ready`, `robot`, `watch`.
  The answer is `true`, or `false` and why. `MechNote` writes a line on the screen of one player.
- Measured (2026-12-25): a fight costs each client about 5 KB/s, also the fights it doesn't show, because `MechRooms` goes to everybody. Four fights: 12 KB/s, 1.2 ms a frame on
  the server. With 8 players that is fine. Before a server gets more than about 16, send a room only to who sees it.
- Every round starts in the corners with a countdown of 3 s. `MechStart` is the time of the start by the clock of the server, so everybody sees the same.
- G inside a mech gets out and opens the choice, only against the computer: against a player it would give up the match.
- Which button is there when: `places` in `Commands`. The own mech is always on the left of the bars.
- `Watch` starts with T for everybody on foot, or from the list of players for the fight of one of them. When that fight is over, the list opens again.
- Levels, share of won fights against Normal (all 16 pairs): Easy 5%, Normal 50%, Hard 72%, Extreme 87%. Same robots, same rules, only smarter: it reacts
  faster, blocks more, aims better and rests less.
- **A blow is judged as the one who is hit saw it** (`Fighter.meet`): it waits as long as the news of that driver need to the server, at most
  0.2 s. Without it a player with a slow connection could block nothing. Against the computer nothing waits.
- With the same time for both, the order in which the two mechs are updated is drawn by lot every frame.

## The games

The owner asked for them on 2026-12-25; the rules were picked by Claude and can be changed. Each can be played alone with the computer or in a lobby with players.
The host of a lobby, its first seat, chooses the game, the level and the map; that takes everybody's FIGHT back. A challenge is always a duel. New players get only the duel.

| Game | Alone | In a lobby |
|---|---|---|
| **Duel** | rounds until the player leaves | 2 players, first with 3 |
| **2 vs 2** (`teams`) | a computer is the friend, two are the enemies; rounds until the player leaves | 2 to 4 players: seats 1 and 2 against 3 and 4, the computer takes what is empty. Two friends stand together. First with 3 |
| **Waves** (`waves`) | as many waves as one can | 2 players together, more enemies |
| **Cup** (`cup`) | the player and seven computers | 2 to 8 players, computers on the other places |

- **2 vs 2**: a round ends when a whole side is down. Whoever leaves is replaced by a computer. Points are 1.25 times those of a duel.
- **Waves**: laps of five: one enemy, two, a strong one, three weak ones, a golden boss. Every lap is one level smarter and takes 18% more. Between two waves 4 s and 60% of
  the health back; a friend who is down gets up again with 60%. It is over when all players are down. Measured with a computer in place of the player, in the middle of 100
  runs: Easy 3 waves, Normal 5, Hard and Extreme 9; two on Normal 9, two on Hard 12. A wave takes 32 to 46 s. A wave gives 4 points and 3 more for each one before it, up to 40, a boss
  twice that. The best run is saved (`Waves`).
- **Cup**: quarter-finals, semi-finals, final; who loses is out. Two players in a fight need 3 won rounds, against a computer 2. Players have places far from each other. The fights
  between computers are drawn by lot, and never known before the players have finished that stage. Who waits sees another fight of the same cup and the board; X pressed twice leaves it. When no player is
  left in it, it is decided at once. The winner gets 40, 80, 140 or 220 points by the level, who loses the final 35% of that. The cups won are saved (`Cups`).
- In the waves and in a cup G does nothing, or it would be too easy to throw a run away: only E gets out.
- After the waves and a cup the choice screen opens by itself (`MechBack`), with the same game chosen (`Mode` in the save).
- All games but the duel need all four robots, about 15 s after the server started. Until then the button says BUILDING.
- The `Board` of a cup is JSON: a list of stages, each a list of fights `{a, b, w, l}`; `a` and `b` are `{n = name, u = user id, r = robot, p = paint}`, `w` the side that won, `l` that it runs now.
- A BillboardGui is never drawn in this place, not even a plain one on a plain part (2026-12-25, we don't know why): signs in the world are drawn flat with `WorldToViewportPoint`.

## The first minutes of a new player

- New is who has a save without `Taught`. The choice screen shows only the robots and the big button; the enemy is random and Easy.
- Then the training (`MechLesson` on the player is the step): open the cannon, shoot, close it, boost, walk, punch, shield, power. One key and a few words
  at a time, and only the buttons that were learned already. The computer stands still, comes closer only when needed, and punches only for the shield.
  Nobody falls below 50% (player) and 40% (enemy).
- After the last step the player is whole again and the enemy keeps its damage: a countdown "Now for real!", and a short first fight on Easy. A script that
  did what it read had its first win 39 s after pressing FIGHT. That win gives 60 points, the price of the first paint, and the plate says which
  key leads to it (`Mine.canUnlock`).
- A step ends by itself after 25 s; X skips everything. Without a loaded save there is no training. It is always against the computer.
- `Funnel` logs `Joined`, `First fight`, every learned step, `Training done`, `First win`, `First color`. Never change their order in a published game.

## Points, paints and saving

- Against the computer a won round gives 10 (Easy), 20, 35 or 55 (Extreme), a lost one up to 40% of that, by how far the enemy was hurt. Against a player:
  25 a round, up to 10 for a lost one, 50 more for the match. The first win of a day (UTC) gives 50.
- Two players who have met 8 times within an hour (`OFTEN`) get a quarter, or friends could lose to each other on purpose. Who leaves a match after a
  round, or after 15 s (`GIVES_UP`), gives it to the other one.
- Points only buy paints, nobody gets stronger. Each robot has six: the first is free, four cost 60, 250, 700 and 1500, **Gold can't be bought**: 25 hard
  wins (Hard, Extreme or against players) with that robot. On Normal a player has the first after about 5 minutes and all of one robot after
  about 3.5 hours (`Points.table()`).
- `Points` is what can be spent, `Earned` never goes down and is the score of the leaderboard.
- `Mech.paint(model, id)` puts another picture on the same meshes. The pictures wait in the folder `Paints` of every robot. The model says its paint in
  the attribute `Paint`, and `Robots.of(model)` gives the robot with the lights of that paint, so shots, bars, audience and screens follow by themselves.
- The computer wears any paint that can be bought, Gold on Extreme, and never the same as an equal robot of the player.
- **Without a loaded save nothing is counted and nothing is written**; the player may fight and reads why. The stores are `MechSave` and
  `MechScore`; in Studio both end in `_StudioTest`.
- Never change the `id` of a paint or a robot: they are saved. Unknown ones stay in the save.
- `MechProgress` (server to one client) sends the save and the gain of a fight. `MechPaint(robot, paint, buy)` is a wish, the server checks everything.
- On the choice screen everybody may try every paint on: F next paint, R unlocks. The own ones are worn at once.
- "Studio Access to API Services" is on in "Robot Fight" since 2026-12-25, so tests keep their points in stores of their own (`_StudioTest`). `StoreCheck`
  tries the store in a running test. An ordered data store refuses `SetAsync` with a list of user ids: the leaderboard was never written until that was found. When the owner registers `MechScore` in Creator Hub (Leaderboard), Roblox shows it in its own player list too.

## The maps

The owner asked for new maps with a choice and "random" (2026-12-25); the four and their rules were picked by Claude and can be changed.

| Map | Looks | Covers |
|---|---|---|
| **City** | the first arena, a city at night | 6, break after 36 damage, back after 18 s |
| **Ice** | a frozen lake, mountains, northern lights, snow | 5, one of them in the middle; 24 damage, back after 11 s |
| **Lava** | dark rock with glowing cracks, a volcano, embers | 6 thick ones; 60 damage, back after 25 s |
| **Orbit** | a station in space over a planet, fewer stands | only 4; 36 damage, 18 s |

- **All of them lie in the same circle with the same walls and starts.** Only what stands in the ring is different. Every map is the same after half a turn
  around its middle, so both sides get the same; `HallCheck` and `Demo.Check` say so.
- **Random** is what a player has who has chosen nothing: another map every time, never the same two times in a row. The choice is saved (`Map`). The training is always in the city.
- One match, or one run of the waves, stays on its map. In a cup every fight asks again. The fight that is shown when nobody plays is on random maps.
- On the choice screen the map is the third row, key B. In a lobby only its host can change it; everybody sees it.
- The server builds the other three after the robots, about 1 s each; until then a chosen one is dark on the screen and random takes what is ready.
- A client keeps all four in memory and only one in the world: `Map` hears `MechMap` and swaps them, together with the light, the weather, the tint of the steel and the covers.
  The hangar loads a small copy of every mesh of the maps (`Stage.store`, from `Models.arena`). A change then costs 1 or 2 long frames, 72 ms at most; without it there were
  about 20 of 195 to 295 ms. Who fights in the first seconds after joining, before that is done, still sees some of those.
- Fair in numbers (`Balance`, 250 to 1200 fights for each map, 2026-12-25): every robot wins 46 to 55% on every map, every pair 42 to 61%. Ice is the best one for Volt against Colossus (61%).
- Cost, map alone: City 151 parts and 25,400 triangles, Ice 105 and 29,400, Lava 143 and 25,000, Orbit 143 and 21,300. The stadium has 212 and 72,700.
- **A new map**: an entry in `Maps`, one in `Themes`, a file in `Look` (take `Ice` as the example) that is named in `Look/init`. Then `HallCheck`, `Demo.Check`, `Balance(400, nil, nil, "Id")`, and a look at it from the cockpit.
- Colours of the sky: it is Neon, which makes every colour much stronger. Use greyer ones than you want to see. `Atmosphere` mixes in the blue of the sky of Roblox, also with a hard edge:
  a map that must not be blue has density 0, and its haze is painted into the mountains.

## The arena

- Its frame lies in the middle, on top of the floor (0.5 over the ground of the place): the first mech starts on -X. Everything is the same on both
  sides, or the fight would not be fair.
- The middle of a mech stays within `Plan.RADIUS` (120); the wall stands at 134. A shot does about 12 damage to a cover. It loses its six plates one
  after another, breaks, and comes up again after some seconds when nobody stands there. How much and how long is in `Maps`. A new round brings all of them back.
- A shot is checked once, when it leaves the barrel: server and clients work out the same with `Shot.stopped`. A dash breaks a cover on its way,
  the inferno doesn't go through one, and punches hit it too.
- Walking goes around covers (`Field.way`); a body that is pushed into one is put beside it (`contain` in Pilot).
- The invisible walls have `CanQuery` off: the camera of a driver can be outside of the ring, and the crosshair must not stop there.
- A cover is a model with the tag `MechCover` and the attributes `Radius`, `Health` (0 to 1), `Standing` and `From` (where the last hit came from: that
  side loses its plate). They are made on the client only (`Covers.map`), because each map has its own. On the server a cover is just numbers (`Ring`).
- Once (2026-12-25) the mesh of the floor plates never arrived at one of two clients: the parts were there, nothing was drawn. It did not happen again
  with the same steps, and we don't know why. Since then the plain disc `Plain` lies under the plates, so a dark floor is there in any case.
- The clients wait until as many parts have arrived as the attribute `Parts` of a `Look` says (`whole`).
- Parts with the attribute `Team` (-1 or 1) take the colour of the robot on their half; with `Fans` they are audience and jump. All of it is
  moved and coloured on the client only.
- `Light` changes `Lighting` on each client, not in the saved place and never on the server: its values would overwrite the hangar's.
- Behind the wall nothing solid stands above `Plan.free`: the camera of a driver hangs there. On foot `View` stops the camera in front of
  the wall and the covers; Roblox's own check lets it through, because their looks don't collide and their colliders are invisible.
- The stadium and the city arrive on the client about 7 s after the start.

## How a robot is chosen

- The screen opens by itself once, when the player is really there (`Presence`), and with G on foot. A and D robot, W and S enemy, Q and E level,
  M the game, B the map, Enter fights, X closes, dragging turns the robot. C changes between VS COMPUTER and WITH PLAYERS. There W and S go through the list of players, E presses the button of
  the chosen one (CHALLENGE, JOIN, WATCH, CANCEL), Enter opens a lobby; in a lobby Enter is FIGHT, E leaves, and for its host Q is the level, M the game and B the map. X closes the screen, the seat in the lobby stays.
- After a match against a player the screen opens by itself, in the lobby.
- The client asks with the RemoteFunction `MechChoose(mine, enemy or nil, level, game, map)`; the server checks all five and waits 2 s between choices. The answer
  is `true`, or `false` and why. It is only for fights against the computer.
- The hangar has the daylight of the saved place, and its own lamps are weak: with more the armour lost its own colours. Lamps alone are not
  enough: in low quality, also in the first seconds of a Play, Roblox does not draw them, and the robot was nearly black in the evening light.
- `Stage.warm` keeps one hidden copy of every robot behind the back wall. A client loads our meshes only when it draws them, and without
  the copies the table was empty for 1 to 3 s at the first look at a robot. In the first seconds after joining it can still happen.
  The pictures of the paints need the same: one small piece for each paint wears it back there, or a new paint is pale for more than a second.

## How it shoots

- It is a bolt of energy: 420 studs a second, straight, no arc. The owner wants hi-tech, never a catapult.

- The driver sends `Attack` with the point under the crosshair. The server takes only the direction and the distance from it (45 to 190 studs
  from the mech), finds the ground there, opens the cannon if needed, and Pilot turns the body until the barrel is in line.
- When it has pointed there for half a second, the server sends the RemoteEvent `Shot` (in the model) with the time of the shot,
  the target and the flight time, 1.4 s ahead. Every client charges, fires and hits by that clock (`GetServerTimeNow`). Next charge 1.2 s after a shot at the earliest.
- A command that comes while it charges waits until the shot is out.
- **The bolt stops at the first enemy in its way** (`Fight.inWay`, since 2026-12-26). Before, a shot at an enemy nearer than 45 studs landed behind it, and one that
  came nearer while it charged was flown through. Stepping out of the way still helps.
- Damage is `shot.damage` in the middle and `shot.edge` at the edge (`Fight.shotDamage`). Nothing hurts the characters of players.
- The barrel is aimed from the elbow, where it turns; from the shoulder it pointed 4 to 7° beside the target.
- `Motion:kick()` is the recoil; `charge` (0 to 1) makes it crouch and tremble and moves the light from the elbow to the mouth.
- Dust and lumps are solid parts that shrink, not transparent ones: transparent parts vanish behind the dark lines.

## How it is driven

- FIGHT on the choice screen gets in, E gets out. Inside: WASD walks, Space boosts where one walks (without a direction: back), the mouse looks and aims, click or F punches, or fires when the cannon is
  out, right mouse button or Q holds the shield, R uses the power, C opens the cannon. With the cannon or the shield the body follows the aim. The crosshair
  turns red on the enemy and shows an orange ring when it can fire. The dots under it are the boosts that are loaded.
- The aim is looked for from the mech, not from the camera. With the back at the wall the camera is behind that wall, and until 2026-12-25 the mech then aimed at
  the wall and turned around.
- V changes between the camera behind the mech and the one inside its head (`Helm.cockpit`). The view is saved (`Cockpit` in the save, sent over
  `MechView`). `Drive` puts the camera at the neck, takes over only a third of the nodding, goes only down in a knockout and keeps 14 studs
  from the middle of the enemy, or it would end up inside it. Aiming is the same in both.
- H hides the list of controls on the right and brings it back (owner's wish, 2026-12-26); all keys go on working. It is saved (`Bare`, also sent
  over `MechView`). For 5 seconds after hiding, and whenever the player gets into a mech, one line tells how it comes back. The training always
  shows its buttons, and on a phone nothing can be hidden, because there the buttons are the only way to play. It is all in `Buttons`.
- The cabin is drawn for a field of view of 78 and 16:9 and made wider or narrower for other screens. On the client it is five times smaller and
  closer (`SMALL`), so that the arms of the mech are always behind the glass. It has no shake of its own; it lags behind a turning camera by 2 degrees at most.
  Lights turn red at a hit and below 35% health, cracks come at 70, 45 and 22%, everything goes dark in a knockout.
- The numbers are at the top of `Pilot.luau` (speeds, turning) and `Drive.client.luau` (camera height, distance, side, and how low it may come: `LOWEST`).
- The driver sends only wishes, 20 times a second, over the `MechHelm` UnreliableRemoteEvent: their time, a flat direction up to
  1 long, the point under the crosshair, whether the shield is held. The server moves the mech, so more messages never make it faster. Nothing heard for 1 s: it stops.
- The driver's client runs `Pilot:drive` ahead of the server, or walking would lag by the ping. The server answers 10 times a second with
  `Root` and `Stamp`, the time those wishes were sent; the client compares with where it was itself at `Stamp` (`remember`, `reconcile`)
  and moves only by the difference.
- More attributes: `Driver` (UserId, or nil), `Move`, `Stamp`, `FieldCenter`, `FieldRadius` and `FieldWall` (the circle for the mech, and the wall that stops shots).
- Shield, punch, stun and knees are guessed on the driver's client too (`Puppet`), health is not.
- The character is anchored, invisible, 44 studs above the mech; `ReplicationFocus` is the invisible part `Seat`. Death, a reset
  and leaving the game get the driver out. Getting out while it runs: `Pilot:rest` says where it will stop, and the player is put
  15 studs in front of that.
- Not used: Roblox's Server Authority mode. It changes the settings of the whole game, and the mech has to fit into Snow Dig.

## On a phone

Built on 2026-12-26 (phase 15); the details were picked by Claude and can be changed. Everything asks `PreferredInput`, so a tablet gets it too, and it changes at once when somebody plugs in a mouse.

- **Right thumb**: round buttons, the big one is punch or shot. Their places are `ROUNDS` in `Buttons`, measured for 667 x 375; on a bigger screen they grow, but more slowly than it.
  A command needs `short` in `Commands` for the word and a sign in `Icons`. What is not for fighting is small at the top left. "Get out" has to be pressed twice there ("Sure?").
- Holding punch or shot goes on with it, 4 commands a second, on all devices. The server has a rate of its own for `Attack` and ignores one that comes while the cannon charges and another one waits.
- **The camera follows the enemy** (`chase` in `Drive`), so one thumb walks and the other one fights. It takes only an enemy within 60 degrees, or anywhere while punch is held. A finger
  on the free screen or moving on any round button turns it (`Helm.drag`); 0.35 s later it follows again. The angles count from the point the camera turns around: from the camera itself it was
  content with an enemy between itself and the own mech.
- **Walking nearly at a close enemy is walking straight at it** (`straight` in `Drive`, only with touch). The camera looks past the shoulder; before that rule the mech slipped past the enemy within
  3 s and lost it. After it: 560 frames beside an enemy with the thumb up, never more than 30 degrees off.
- The bars are in the bar of Roblox, beside its buttons (`fit` in `Hud`, `GuiService.TopbarInset`), the tabs of the choice screen too when they fit there. Game and map are one button each there, a press takes the next one.
- An open chat lies over the small buttons at the top left, never over those for fighting.
- **What is drawn** (`Detail`): nearly all draw calls are the mechs, 165 for one, 60 of them its dark lines; the whole arena has 35. A phone starts with level 1 (no lines on small pieces: in the same picture of a duel 394 draw calls became 314).
  Fewer than 40 frames a second over 5 s of a fight: level 2 (no lines, no small lights, no weather, less dust). It never goes back up. Lights are hidden, not destroyed: `Effects` waits for some of
  them, and a mech without them stood still for ever.
- Facts about Roblox (2026-12): a script in a game may not write `Path2D.Transparency`, only its colour; `Player.DevTouchCameraMode` can be written only by the server (`join` in `Demo.server`), and the usual one, "Follow",
  turns the camera with every step to the side.

## Testing

1. `rojo serve default.project.json` (port 34873). In the plugin type **34873** and connect: it must say `roblox-robot`.
2. See it in Edit, from the command bar (the clone takes the newest code):
   `local m = require(game.ReplicatedStorage.Shared.Mech:Clone()).build(CFrame.new(), "Volt").model m.Parent = workspace`
3. The meshes live in memory only: after Studio is closed, build it again.

4. Play: the choice screen opens by itself. On foot there are only G (choose a robot) and T (watch).
   The buttons of the first tests (come here, robot duel, cannon and fire on foot) are gone since phase 10.
5. After a change in Motion, Pilot, Shot or Fight, from the command bar in Edit; it must say PASS:
   `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())` (all robots; with an id only that one). The line `ring` throws and drives each robot around between the covers.
   After a change in Robots, Fight, Fighter or Brain also `print(require(game.ServerScriptService.MechServer:Clone().Balance)(300))`, 9 s; with a level
   as the second argument, `(30, "Hard")`, it measures that level against Normal, and with the number of players as the third, `(100, "Normal", 1)`, how many waves they survive. The fourth argument is the map. After a change in Hall, Match, Cup or Waves: `require(... .HallCheck)()`, after one in Fight, Pilot, Fighter or a punch or shot in Robots `require(... .HitCheck)()`, after one in Points, Paints or Save `require(... .ProgressCheck)()`.

   `Sounds`: every robot has its own shot (`Fire<id>`). Taken out on 2026-12-25 as needless, don't bring them back: steam after a shot, snow and avalanche, a
   second bang in every shot, crackling ice, the groan of the audience, single plates, covers that come up, ticking points. Steps and audience are quieter.
6. Sound: wire an `AudioAnalyzer` to `MechListener` on the camera, one to its limiter, and read `PeakLevel`. In a fight the listener reaches 2
   to 3.5 and the limiter gives 0.89. How long the silence at the start of a sound is, and how loud it gets, `AudioPlayer:GetWaveformAsync` says, also in
   Edit. A playing `AudioPlayer` proves nothing: ours all played while nobody could hear them.

7. Several players, from Edit: `game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "x")` opens a server and two clients, each about 2 GB
   of memory. Each of them becomes a phone with `StudioDeviceSimulatorService:SetDeviceAsync("iphone_7")` in its own window (Client); set in Edit it does not reach them. For a slow connection set `settings().Network` in the window of that client only, and put it back afterwards.

Tried in Studio with one player, keyboard: duels, a driven fight with all weapons, knocked out while driving, getting out and dying in the
middle of a fight, taking over during a duel, 400 nonsense messages, a punch command every frame (4 punches in 6 s). 60 frames per second
with both mechs, no frame over 25 ms in 75 s of fighting. With 220 ms of simulated ping, jitter and 1% loss the fight stays smooth.
Turning the view was tried through the input action of the camera, not with a real mouse on purpose.
With the four robots (2026-12-25): every punch, shot and power seen in Play, the choice screen by keys, dragging and X, dying while it is
open, nonsense sent to `MechChoose`, a new pair after each knockout; no frame over 25 ms in 30 s of a duel. The slow connection was not tried again.
In the arena (2026-12-25): a driven fight with the back to the wall, a dash into a cover, a cover losing plates, breaking and coming back, a knockout,
getting out at the wall, nonsense commands, the choice screen in low quality. A mech thrown against the wall by
the hammer lost 3 more health; in duels one waited 6.7 s behind a cover. 60 frames per second in 140 s of duels, 0.8% of the frames over
22 ms, not together with hits or breaking covers. The listener reached 2, the limiter gave 0.89.
With three real clients (2026-12-25), played by scripts through real keys and the mouse: a challenge in the middle of a solo fight, a match to 2, the winner
stays and the loser waits and watches, leaving in the fight and in the countdown, 40 s without a key, a lost connection, nonsense sent to `MechChoose`.
One client with 200 ms of ping: a shield raised 0.06 to 0.12 s before the punch stopped it 5 of 5 times, one raised 0.09 s after it 0 of 3 times. With jitter and
0.5% loss on top, two small jerks back in 871 frames, none on the screen of the other player.
Progress (2026-12-25), two real clients: points for a won and a lost round, a match, the first win of the day, an enemy who does nothing and one who leaves in the
middle; a paint tried on, bought with three quick presses (paid once), worn in the fight; nonsense sent to `MechPaint`; a fight before the save is loaded;
leaving and coming back on the same server. All of it with the save in memory only: the real data stores were not tried then.
New players (2026-12-25), one and two real clients: the whole training by what the screen says, the first win, the first paint with G and R, skipping, doing
nothing in it, a second new player who waits, comes in after 75 s and after the first knockout, leaving in the middle. Without models all 16 pairs of robots.
The cockpit (2026-12-25), one and two real clients: all four robots inside with punch, cannon and power, Frost and Volt knocked out, a match that begins while
one is inside, V back and forth, getting out, the choice screen opened from inside, the view remembered in the next test; 60 frames per second, no frame over 27 ms.
The real stores: `StoreCheck` passes, a score arrives in the ordered store.
A match to 3 won rounds with two real clients (3:0, then the rematch), the winner in the cockpit all the time.
Not tried: a match that goes to the fifth round, a gamepad in a fight and on the choice screen, more than three players, two people who really play against
each other, a published game. "Allow Mesh / Image APIs"
is on in "Robot Fight"; a place where it is off builds no robot.
Computer or player (2026-12-25), three and four real clients, by keys: a challenge accepted, refused, not answered, asked again too early, and both asking each other; a lobby
opened, joined, another robot chosen in it, a match to 3, both back in the lobby, a rematch; watching from the list and back to it; three fights at the same time where
nobody saw robots, names or broken covers of another one; a challenge to somebody who fights the computer (refused) and to a new player (refused); a lost connection, a
death and 40 s without a key in the middle of a match; 17 nonsense wishes; the whole training. Not tried: a full server, a slow connection since the fights are in rooms, a gamepad.
Boost (2026-12-25), one real client by keys: every direction, none, at the wall, with the cannon out, in a punch, in the cockpit, 9 nonsense directions sent to `MechCommand`, the
command 100 times in 3 s (2 boosts), the computer on Extreme. The rules of it on a real Fighter, 34 of them. Not tried, because Studio was signed out: its sound, how another player sees it, its step in the training.
The games (2026-12-25), one real client, partly by keys, partly by a script that fights: all four chosen by keys, a lobby for 2, 4 and 8, changing its game and level as the host, leaving it; 2 vs 2 won and lost,
also in the cockpit; waves 1 to 4 and GAME OVER; a cup won, one lost in the first fight, one left by X; a duel afterwards as before. 60 frames per second with four mechs, no frame over 20 ms. Not tried, because Studio
was signed out: more than one player in any of the new games, the small board of a cup, the saved `Waves`, `Cups` and `Mode`. A boss was seen only by `Balance`, not by eye.
The maps (2026-12-25), one real client, partly by keys, partly by a script that fights: a duel on each of the four, 2 vs 2 on lava, two waves on ice, a cup whose second fight was on another map, six random ones in
a row, watching the fight of the computers through a change of map, covers that break and come back, the cockpit with its radar, a lobby with the map changed by its host, 13 nonsense maps. 60 frames per second on every map, in a fight nearly always under 25 ms.
On 2026-12-26 in a local place: the change into each of the four maps, measured; the camera looking steeply up, on Orbit; and two real clients in a lobby (the guest sees the map, only the host changes it, both fight on it).
Phones (2026-12-26), only the simulator of Studio, with real touch input: on iphone_7 the training, the choice screen, a duel, 2 vs 2, the first fight of a cup with its big board, the cockpit, on foot and watching; the fight
and the choice screen on iphone_16_pro, ipad_10th_generation and samsung_galaxy_a06, only a fight on ipad_pro_M5_13in and samsung_galaxy_a16; a computer afterwards as before. Two phones at once: a challenge, YES with a finger, a
duel, 40 s without a touch. Level 2 with all four robots, also in a new fight. **Not tried: a real phone**, so nobody knows its speed, its memory or how it feels in the hands; the small board of a cup.
Not tried: that the chosen `Map` comes back after joining again. Studio got HTTP 401 from the data stores, so nothing was loaded or saved at all.
The place "Robot Fight" showed no 3D at all in Studio since the evening of 2026-12-25, only the UI; the reason is not known. The same code in a local place draws everything:
`rojo build default.project.json -o <file>.rbxl`, open that file. There is no saving there, but robots, maps and several players work.
When the computer is locked, Studio draws nothing: no `PreRender`, a view of 1x1, keys don't arrive. The server side and `Heartbeat` run.
Play that was asked for while the last test still closes hangs in the MCP tool (`Start play hasn't finished yet`); `StudioTestService:ExecutePlayModeAsync("x")` from Edit starts it anyway.
If test windows stay at "Loading" and the log says 401, Studio has lost its login: the owner has to sign in again. Playing alone in the open window still works then, without saves and sounds.
Getting ready to publish (2026-12-26), a local place: two real clients, all punches in range landed, with 200 ms on one of them 14 of 14; one new player through the training (35 s), the first win and the
first paint; a duel on the city, 2 vs 2 on ice, waves on lava, a cup on orbit: 60 frames per second, worst frame 81 ms, nothing in the console. The players were scripts.

Pictures and film for the page: a LocalScript in Play that fights by itself (`Helm.move`, the events in `MechDemo`) and lays its own camera over the game's one in a render step after `Last`; the game's camera
must be put back before each frame, or the mech turns to the film camera. Screens can't be hidden with `Enabled`, the game switches them on again: take the ScreenGuis out of PlayerGui. Usual paint for everybody:
set `Paint` on the folders in `MechRooms` on the server. Write another name over the player's name on the big screens. Start filming when the mechs are less than 40 studs apart, or a cover stands in the picture. Then `video_capture`,
ffmpeg for single frames (thumbnails) and cuts. A cannon never points straight at the viewer in an icon or thumbnail: Roblox forbids it for firearms.
The film of 2026-12-26 is staged, not played: in the local test place the brains of the two mechs were switched off and a list of orders with times (`captures/film/stage.luau`) moved them, so that every hit falls on
the beat of the music (80 beats a minute, a hit each 1.5 s) and every cut on a beat. `captures/film/build.py` puts it together: one piece of music over all cuts, the effects of each take under it with tails that ring
over the cut. The first film had a separate sound for each clip, faded to silence, and cuts in the middle of punches: the owner heard and saw that at once. Lessons: place the mechs 3 s before a take (they crouch
after a teleport); look up the covers of the map before choosing the camera; `execute_luau` puts the camera type back, so change it with `task.delay`; after a change of the sound measure with `sync.py`
that the music is still where the picture needs it (ffmpeg lost `adelay` after `acrossfade` inside a big graph, and nothing complained). Keep the film under 30 s: Roblox's page names no limit, other sources do.
