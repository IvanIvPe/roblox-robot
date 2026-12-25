# Fighting mechs: where everything is

Two big mechs made completely by code: no uploaded meshes, no Store models. The hero is **Frost Breaker** (blue and orange), the
enemy **Magma Breaker** (crimson and black). Read this before searching the code.

| File | What |
|---|---|
| `src/shared/Mech/init.luau` | `Mech.build(ground, theme?)` makes the model (yields); `Mech.rig()` only the list of pieces; `Mech.TAG` |
| `src/shared/Mech/Shape.luau` | Geometry: `plate`, `loft`, `box`, `lathe`, `tube`, `shell`, `rings`, `both`, `mirrored`, `scale` |
| `src/shared/Mech/Meshes.luau` | A Shape into MeshParts: paint (vertex colours, three cartoon shades), glow (Neon), the dark line |
| `src/shared/Mech/Rig.luau` | Pieces and joints; `pair` draws the right one and mirrors it to the left |
| `src/shared/Mech/Palette.luau` | The colours the pieces are drawn in |
| `src/shared/Mech/Themes.luau` | Each mech's name, repainting, light, colour of its shots and of its health bar |
| `src/shared/Mech/Pieces/` | `Torso`, `Head`, `Legs`, `Arms`, `DrillArm` (right forearm and the barrel), `Back` |
| `src/shared/Mech/Pilot.luau` | What it does: walks to a goal (`step`) or where the driver wants (`drive`), seconds into the opening of the cannon. Same numbers on server and client |
| `src/shared/Mech/Motion.luau` | The pose: breathing, steps, the arm into the cannon, punch, shield, hits, knees, cheering. Pure numbers, no recorded animations |
| `src/shared/Mech/Shot.luau` | One shot in numbers: charge, cooldown, reach, speed, who is hit. Same on server and client |
| `src/shared/Mech/Fight.luau` | **The rules of the fight in numbers**: health, damage, reach, shield and energy, stun, push |
| `src/shared/Mech/Helm.luau` | On the driver's client: what the driver wants now. `Drive` and `Puppet` write and read it |
| `src/shared/Mech/Puppet.luau` | Client: runs Pilot and Motion for one model, sets the joints every frame, tells Effects what happens |
| `src/shared/Mech/Effects.luau` | Client: what one mech does around itself (light, bolt, sparks, dust, smoke), with sound and shaking |
| `src/shared/Mech/Burst.luau` | Client: flying lumps and rings from a fixed number of parts that are used again |
| `src/shared/Mech/Sounds.luau` | All sounds in one list: id, start, volume, speed; the listener with the limiter |
| `src/shared/Mech/Shake.luau` | Client: camera shake; off when the player has reduced motion switched on |
| `src/shared/Mech/Templates.luau` | Small meshes made once on the server: core and bolt of the shot, lumps, ring, snowman |
| `src/shared/Demo/` | `Commands` (the buttons), `Check` (measures the motion), `Preview` (frozen copies in a row, in Edit) |
| `src/server/Demo.server.luau` | The arena of the test place: two mechs and seven snowmen, rounds, checks commands and the wishes of the driver, says who is hit |
| `src/server/Fighter.luau` | One mech on the server: weapons, shield, health. Whoever commands it only writes wishes into it |
| `src/server/Brain.luau` | The computer in a mech. It uses the same wishes as a driver; how good it is, is written at the top |
| `src/server/Ground.luau` | The height of the ground under a point |
| `src/server/Cockpit.luau` | Getting in and out: the prompt, one driver at a time, the hidden character |
| `src/client/` | `Mechs` (every model tagged `Mech` gets a Puppet), `Hud` (health, energy, wins, the words of a round), `Buttons` (demo buttons, keys, gamepad, what the player points at), `Targets` (a snowman bursts), `Drive` (camera, crosshair and the wishes of the driver) |

## How it works

- Axes: the robot looks along -Z, its right is +X. A plate faces -Z of its frame. Everything is in studs; it stands on y = 0
  and is about 39 studs tall with its blades.
- Every piece is up to three MeshParts: `<Name>` (armour, holds the `Joint` Motor6D), `<Name>_glow`, `<Name>_line`.
  Only `Hips` is anchored. Move a piece with `Joint.Transform`; it turns around its own joint.
- A plate gets its sharp fold from `ridge` (a crease); `peak` (one point) looks like a pebble on big plates.
- The dark line is the same solid, grown by `line` studs and turned inside out, in near black.
- The right forearm: `Plate1A`-`Plate4C` (four rows of three, hinged at the back edge), `Drill1`-`Drill4` (quarters of the
  drill), `Intake`, `Impeller`, and inside the tube `Barrel1`, `Barrel2`, `Muzzle`, `Flap1`-`Flap4`.

Measured in Studio: 67 pieces, 184 MeshParts, 33,748 triangles for each mech, about 4 s to build. The second one takes 1.2 s: it uses the
glow and line meshes of the first (`twin` in Meshes), only the painted ones are new, because the colour is in the mesh.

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
- A hit changes the speed at once; the feet follow a smoothed one (`expected`), or the foot in the air jumps.
- `Motion.landed` is "R" or "L" in the frame a foot comes down; `Motion.locked` turns true when the cannon locks. Dust, sound
  and camera shake hang on them.
- One pose costs 0.025 ms (measured in Studio on this computer).

## How it fights

- The fight runs while a player drives Frost, or in a duel, when the computer has both. `ReplicatedStorage` has the attribute `MechFight`:
  `off`, `on` or `over`. Six seconds after a knockout both start again where they are.
- Punch: `Act` tells every client `Punch` and the time. It lands 0.46 s later, if the enemy is within 30 studs and 42° then. The last
  0.12 s nothing stops it, so two punches at the same moment both hit; before that rule the mech that is updated first won nearly always.
- Shield: held, stops 85% of what comes from the front, costs energy. Without energy it breaks and the mech is stunned for longer.
- `Fighter:hurt` is the only place that takes health. It throws the mech back, stuns it, and tells the clients `Hurt` (push, stun, damage,
  blocked). After a stun it is steady for 1.7 s, or the first hit would win the round.
- Attributes for the look: `Health`, `Energy`, `Wins`, `Guard`, `Down`, `Cheer`, `Theme`, `Duel`; `Drivable` marks the one that has the prompt.
- Below 35% health it smokes. Knocked out: on its knees, all lights off, the winner lifts its drill.
- The brain plans `shoot`, `rush` or `back`. It chooses its aiming mistake once for each shot. When that changed with every thought, the barrel
  never settled and it hardly ever fired.
- Duels last 22 to 40 s a round and go both ways (3:2 in the last count).

## How it shoots

- It is a bolt of energy: 420 studs a second, straight, no arc. The owner wants hi-tech, never a catapult.

- A client sends `Fire` with the point it means. The server takes only the direction and the distance from it (45 to 190 studs
  from the mech), finds the ground there, opens the cannon if needed, and Pilot turns the body until the barrel is in line.
- When it has pointed there for half a second, the server sends the RemoteEvent `Shot` (in the model) with the time of the shot,
  the target and the flight time, 1.4 s ahead. Every client charges, fires and hits by that clock (`GetServerTimeNow`); the
  server takes the hit snowmen away at the same moment. Next charge 1.2 s after a shot at the earliest.
- A command that comes while it charges waits until the shot is out.
- Damage is 16 in the middle and 6 at the edge (`Fight.shotDamage`). Nothing hurts the characters of players.
- The barrel is aimed from the elbow, where it turns; from the shoulder it pointed 4 to 7° beside the target.
- `Motion:kick()` is the recoil; `charge` (0 to 1) makes it crouch and tremble and moves the light from the elbow to the mouth.
- Dust and lumps are solid parts that shrink, not transparent ones: transparent parts vanish behind the dark lines.

## How it is driven

- E at the feet gets in, E gets out. Inside: WASD walks, the mouse looks and aims, click or F punches, or fires when the cannon is
  out, right mouse button or Q holds the shield, C opens the cannon. With the cannon or the shield the body follows the aim. The crosshair
  turns red on the enemy and shows an orange ring when it can fire.
- The numbers are at the top of `Pilot.luau` (speeds, turning) and `Drive.client.luau` (camera height, distance, side).
- The driver sends only wishes, 20 times a second, over the `MechHelm` UnreliableRemoteEvent: their time, a flat direction up to
  1 long, the point under the crosshair, whether the shield is held. The server moves the mech, so more messages never make it faster. Nothing heard for 1 s: it stops.
- The driver's client runs `Pilot:drive` ahead of the server, or walking would lag by the ping. The server answers 10 times a second with
  `Root` and `Stamp`, the time those wishes were sent; the client compares with where it was itself at `Stamp` (`remember`, `reconcile`)
  and moves only by the difference.
- More attributes: `Driver` (UserId, or nil), `Move`, `Stamp`, `FieldCenter` and `FieldRadius` (the driver can't leave that circle, 200).
- Shield, punch, stun and knees are guessed on the driver's client too (`Puppet`), health is not.
- The character is anchored, invisible, 44 studs above the mech; `ReplicationFocus` is the invisible part `Seat`. Death, a reset
  and leaving the game get the driver out. Getting out while it runs: `Pilot:rest` says where it will stop, and the player is put
  15 studs in front of that.
- Not used: Roblox's Server Authority mode. It changes the settings of the whole game, and the mech has to fit into Snow Dig.

## Testing

1. `rojo serve default.project.json` (port 34873). In the plugin type **34873** and connect: it must say `roblox-robot`.
2. See it in Edit, from the command bar (the clone takes the newest code):
   `local m = require(game.ReplicatedStorage.Shared.Mech:Clone()).build(CFrame.new()).model m.Parent = workspace`
3. The meshes live in memory only: after Studio is closed, build it again.

4. Play: E at the feet of the mech drives it. On foot, buttons on the right, or C (cannon), F (fire where the mouse points; on touch and gamepad the middle of the screen),
   V (come here), B (both mechs fight by themselves).
5. After a change in Motion, Pilot, Shot or Fight, from the command bar in Edit; it must say PASS:
   `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())`

6. Sound: wire an `AudioAnalyzer` to `MechListener` on the camera, one to its limiter, and read `PeakLevel`. In a fight the listener reaches 2
   to 3.5 and the limiter gives 0.89. A playing `AudioPlayer` proves nothing: ours all played while nobody could hear them.

Tried in Studio with one player, keyboard: duels, a driven fight with all weapons, knocked out while driving, getting out and dying in the
middle of a fight, taking over during a duel, 400 nonsense messages, a punch command every frame (4 punches in 6 s). 60 frames per second
with both mechs, no frame over 25 ms in 75 s of fighting. With 220 ms of simulated ping, jitter and 1% loss the fight stays smooth.
Turning the view was tried through the input action of the camera, not with a real mouse on purpose.
Not tried: touch and gamepad in a fight (no phone tests, the owner's wish), several players, a published game (there the owner must switch
on "Allow Mesh / Image APIs").
