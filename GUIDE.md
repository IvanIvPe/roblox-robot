# Snow digger: where everything is

A big mech made completely by code: no uploaded meshes, no Store models. Read this before searching the code.

| File | What |
|---|---|
| `src/shared/Mech/init.luau` | `Mech.build(ground)` makes the model (yields); `Mech.rig()` only the list of pieces |
| `src/shared/Mech/Shape.luau` | Geometry: `plate`, `loft`, `box`, `lathe`, `tube`, `shell`, `rings`, `both`, `mirrored`, `scale` |
| `src/shared/Mech/Meshes.luau` | A Shape into MeshParts: paint (vertex colours, three cartoon shades), glow (Neon), the dark line |
| `src/shared/Mech/Rig.luau` | Pieces and joints; `pair` draws the right one and mirrors it to the left |
| `src/shared/Mech/Palette.luau` | All colours |
| `src/shared/Mech/Pieces/` | `Torso`, `Head`, `Legs`, `Arms`, `Digger` (right forearm and the barrel), `Back` |
| `src/shared/Mech/Pilot.luau` | What it does: walks to a goal, seconds into the opening of the cannon. Same numbers on server and client |
| `src/shared/Mech/Motion.luau` | The pose: breathing, steps, the arm into the cannon. Pure numbers, no recorded animations |
| `src/shared/Mech/Shot.luau` | One shot in numbers: charge, cooldown, reach, flight path, who is hit. Same on server and client |
| `src/shared/Mech/Puppet.luau` | Client: runs Pilot and Motion for one model, sets the joints every frame, tells Effects what happens |
| `src/shared/Mech/Effects.luau` | Client: what one mech does around itself (light, ball, dust, steam), with sound and shaking |
| `src/shared/Mech/Burst.luau` | Client: flying snow from a fixed number of parts that are used again |
| `src/shared/Mech/Sounds.luau` | All sounds in one list: id, start, volume, speed |
| `src/shared/Mech/Shake.luau` | Client: camera shake; off when the player has reduced motion switched on |
| `src/shared/Mech/Templates.luau` | Small meshes made once on the server: snowball, chunk, mound, ring, snowman |
| `src/shared/Demo/` | `Commands` (the buttons), `Check` (measures the motion), `Preview` (frozen copies in a row, in Edit) |
| `src/server/Demo.server.luau` | Test place: builds one mech and seven snowmen, checks and carries out commands, decides hits |
| `src/client/` | `Mechs` (every model tagged `SnowDigger` gets a Puppet), `Buttons` (demo buttons, keys, gamepad, what the player points at), `Targets` (a snowman bursts) |

## How it works

- Axes: the robot looks along -Z, its right is +X. A plate faces -Z of its frame. Everything is in studs; it stands on y = 0
  and is about 39 studs tall with its blades.
- Every piece is up to three MeshParts: `<Name>` (armour, holds the `Joint` Motor6D), `<Name>_glow`, `<Name>_line`.
  Only `Hips` is anchored. Move a piece with `Joint.Transform`; it turns around its own joint.
- A plate gets its sharp fold from `ridge` (a crease); `peak` (one point) looks like a pebble on big plates.
- The dark line is the same solid, grown by `line` studs and turned inside out, in near black.
- The right forearm: `Plate1A`-`Plate4C` (four rows of three, hinged at the back edge), `Drill1`-`Drill4` (quarters of the
  drill), `Intake`, `Impeller`, and inside the tube `Barrel1`, `Barrel2`, `Muzzle`, `Flap1`-`Flap4`.

Measured on 2026-12-24 in Studio: 67 pieces, 184 MeshParts, 33,748 triangles, about 4 s to build.

## How it moves

- The server decides, clients draw. The model carries the attributes `Goal`, `Cannon`, `Root`, `Open`, `Target`; every client computes
  the pose itself, so nothing is sent for the joints. On the server the joints stay in the rest pose: for a hit or a shot use
  the numbers of Pilot, not the positions of parts there.
- Feet: a foot on the ground stays where it was put, the leg bends to reach it (`leg`). Steps are placed ahead of the body.
- The cannon is one time line of 3.2 s (`part(from, length, ease)` in Motion): wind up, arm up, plates lift, drill splits,
  barrel out, plates lock like petals, flaps open. Closing runs the same line back, 1.35 times faster. It stops before it
  opens and closes before it walks.
- `Motion.landed` is "R" or "L" in the frame a foot comes down; `Motion.locked` turns true when the cannon locks. Dust, sound
  and camera shake hang on them.
- One pose costs 0.025 ms (measured in Studio on this computer).

## How it shoots

- A client sends `Fire` with the point it means. The server takes only the direction and the distance from it (45 to 190 studs
  from the mech), finds the ground there, opens the cannon if needed, and Pilot turns the body until the barrel is in line.
- When it has pointed there for half a second, the server sends the RemoteEvent `Shot` (in the model) with the time of the shot,
  the target and the flight time, 1.4 s ahead. Every client charges, fires and hits by that clock (`GetServerTimeNow`); the
  server takes the hit snowmen away at the same moment. Next charge 1.2 s after a shot at the earliest.
- A command that comes while it charges waits until the shot is out.
- Nothing hurts players yet: `strike` in `Demo.server.luau` is the only place where a hit does something.
- `Motion:kick()` is the recoil; `charge` (0 to 1) makes it crouch and tremble and moves the light from the elbow to the mouth.
- Snow is solid parts that shrink, not transparent ones: transparent parts vanish behind the dark lines.

## Testing

1. `rojo serve default.project.json` (port 34873). In the plugin type **34873** and connect: it must say `roblox-robot`.
2. See it in Edit, from the command bar (the clone takes the newest code):
   `local m = require(game.ReplicatedStorage.Shared.Mech:Clone()).build(CFrame.new()).model m.Parent = workspace`
3. The meshes live in memory only: after Studio is closed, build it again.

4. Play: buttons on the right, or C (cannon), F (fire where the mouse points; on touch and gamepad the middle of the screen),
   V (come here), B (patrol, shoots a snowman at each corner).
5. After a change in Motion, Pilot or Shot, from the command bar in Edit; it must say PASS:
   `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())`

6. Sound: wire an `AudioAnalyzer` to the `AudioListener` on the camera and read `PeakLevel`. Steps are about 0.4, a shot just
   under 1. A playing `AudioPlayer` proves nothing: ours all played while nobody could hear them.

Tried: Edit; Play with one player (keys, mouse aim, patrol, wrong and spammed commands); the buttons on a small phone in the
Device Simulator. 60 frames per second in Studio on this computer, also during a shot.
Not tried: a published game (there the owner must switch on "Allow Mesh / Image APIs"), a real phone, a gamepad, several players.
