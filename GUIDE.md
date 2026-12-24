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
| `src/shared/Mech/Puppet.luau` | Client: runs Pilot and Motion for one model and sets the joints every frame |
| `src/shared/Demo/` | `Commands` (the buttons), `Check` (measures the motion), `Preview` (frozen copies in a row, in Edit) |
| `src/server/Demo.server.luau` | Test place: builds one mech in front of the spawn, checks and carries out commands |
| `src/client/` | `Mechs` (every model tagged `SnowDigger` gets a Puppet), `Buttons` (demo buttons, keys, gamepad) |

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

- The server decides, clients draw. The model carries the attributes `Goal`, `Cannon`, `Root`, `Open`; every client computes
  the pose itself, so nothing is sent for the joints. On the server the joints stay in the rest pose: for a hit or a shot use
  the numbers of Pilot, not the positions of parts there.
- Feet: a foot on the ground stays where it was put, the leg bends to reach it (`leg`). Steps are placed ahead of the body.
- The cannon is one time line of 3.2 s (`part(from, length, ease)` in Motion): wind up, arm up, plates lift, drill splits,
  barrel out, plates lock like petals, flaps open. Closing runs the same line back, 1.35 times faster. It stops before it
  opens and closes before it walks.
- `Motion.landed` is "R" or "L" in the frame a foot comes down; `Motion.locked` turns true when the cannon locks. Phase 3 can
  hang dust, sound and camera shake on them.
- One pose costs 0.025 ms (measured in Studio on this computer).

## Testing

1. `rojo serve default.project.json` (port 34873). In the plugin type **34873** and connect: it must say `roblox-robot`.
2. See it in Edit, from the command bar (the clone takes the newest code):
   `local m = require(game.ReplicatedStorage.Shared.Mech:Clone()).build(CFrame.new()).model m.Parent = workspace`
3. The meshes live in memory only: after Studio is closed, build it again.

4. Play: buttons on the right, or C (cannon), V (come here), B (patrol with the cannon at each corner).
5. After a change in Motion or Pilot, from the command bar in Edit; it must say PASS:
   `print(require(game.ReplicatedStorage.Shared:Clone().Demo.Check)())`

Tried: Edit; Play with one player (keys, patrol, wrong and spammed commands). 60 frames per second in Studio on this computer.
Not tried: a published game (there the owner must switch on "Allow Mesh / Image APIs"), a phone, a gamepad, several players.
