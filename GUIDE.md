# Snow digger: where everything is

A big mech made completely by code: no uploaded meshes, no Store models. Read this before searching the code.

| File | What |
|---|---|
| `src/shared/Mech/init.luau` | `Mech.build(ground)` makes the model (yields); `Mech.rig()` only the list of pieces |
| `src/shared/Mech/Shape.luau` | Geometry: `plate`, `loft`, `box`, `lathe`, `tube`, `shell`, `rings`, `both`, `mirrored`, `scale` |
| `src/shared/Mech/Meshes.luau` | A Shape into MeshParts: paint (vertex colours, three cartoon shades), glow (Neon), the dark line |
| `src/shared/Mech/Rig.luau` | Pieces and joints; `pair` draws the right one and mirrors it to the left |
| `src/shared/Mech/Palette.luau` | All colours |
| `src/shared/Mech/Pieces/` | `Torso`, `Head`, `Legs`, `Arms`, `Digger` (right forearm), `Back` |

## How it works

- Axes: the robot looks along -Z, its right is +X. A plate faces -Z of its frame. Everything is in studs; it stands on y = 0
  and is about 39 studs tall with its blades.
- Every piece is up to three MeshParts: `<Name>` (armour, holds the `Joint` Motor6D), `<Name>_glow`, `<Name>_line`.
  Only `Hips` is anchored. Move a piece with `Joint.Transform`; it turns around its own joint.
- A plate gets its sharp fold from `ridge` (a crease); `peak` (one point) looks like a pebble on big plates.
- The dark line is the same solid, grown by `line` studs and turned inside out, in near black.
- The right forearm is ready to open: `Plate1A`-`Plate4C` (four rows of three, hinged at the back edge), `Drill1`-`Drill4`
  (quarters of the drill), `Intake`, `Impeller`. The tube inside is hollow, for the barrel of phase 2.

Measured on 2026-12-24 in Studio: 60 pieces, 163 MeshParts, 32,120 triangles, 5.5 s to build.

## Testing

1. `rojo serve default.project.json` (port 34873). In the plugin type **34873** and connect: it must say `roblox-robot`.
2. See it in Edit, from the command bar (the clone takes the newest code):
   `local m = require(game.ReplicatedStorage.Shared.Mech:Clone()).build(CFrame.new()).model m.Parent = workspace`
3. The meshes live in memory only: after Studio is closed, build it again.

Tried: Edit; Play with one player (built on the server, all 163 parts arrive on the client, a joint moves the arm).
Not tried: a published game (there the owner must switch on "Allow Mesh / Image APIs"), a phone, several players.
