# World, look and sound

## Map

- Decide first what the player does every minute, then leave that ground empty: decorations never stand on the field, the road, pads,
  eggs or in front of a sign. Give the generator a function `isBlocked(x, z)`.
- From the spawn the player sees the first thing to do and, behind it, the next bigger wish (the locked gate, the statue of the best
  tool).
- One landmark for each area, one colour for each area, and the same picture on its sign.
- A map from code with a **fixed seed** is the same every time, can be tested and lives in git. Hand-made pieces live in the place; write down
  where each came from.
- Text and arrows on signs: check them from where the player walks. We had them pointing the wrong way once.
- Floating signs disappear at a distance and in locked zones.

## Flickering surfaces (z-fighting)

Two faces in the same plane fight for the pixel. Sink or raise one by 0.01-0.05 studs; more for things seen from far away. Typical places:
trim on walls, snow on roofs, labels on boards, a path on the ground, straps on a backpack. `shared/Seams.luau` in Snow Dig finds and repairs them
in models built by code. Run it in the builder, not by hand.

## Models from the Store or from other AI tools

1. Insert into a separate place or folder, never straight into the live map.
2. List every descendant that is a script, remote, GUI, `require` of a number, or has a strange name. "No scripts" in the description means nothing: four
   of the packs we checked had a hidden `Runtime` script. Names like "Debounce" and "MeshHandler" are known malware.
3. Copy only the `MeshPart`s with their textures into a new, empty model. Throw the rest away.
4. Anchor, switch off collision and queries, set the size, put the pivot at the bottom centre.
5. Write the source, id, author and changes in a sources file.

A model described by a text prompt to another AI needs the target size, the part budget, the style and "parts only, no scripts". Compare all
candidates side by side, **labelled**, in the light of the game.

## Style

- One style. Realistic textures beside smooth plastic look like a mistake. Smooth plastic with good colours beats average textures.
- A shape must be recognised from 30 studs at phone size: one big silhouette, one accent colour, big eyes.
- Each step up (tool, pet) must be **visible** from afar: bigger, new colour, a moving part, a light. Not only a number.
- Models built from parts in code: at most ~45 parts for one that many players carry.
- A model built in code and moved before it is in the world: only the root moves and the rest stays at the origin, because a
  `WeldConstraint` works only inside the world. Join the parts with `Weld` and a `C0`: they jump to their places when it is parented.
- An area marker on uneven ground (dig, build, attack range) is a ring of short thin parts, each laid on the ground by its own ray, not
  a flat see-through disc: a disc sinks into hills, cuts through houses and, once upgrades make it wide, whitens half the screen.
  Show it only where the action works, and try it with the strongest tool too.
- A big glass ball of SmoothPlastic can hardly be seen; `Material.Glass` at transparency 0.35 looks like glass. But whatever is see-through
  (particles, a part with any transparency) disappears behind it: use solid parts inside and let them grow and shrink instead of fading. A
  `ViewportFrame` draws it plain, so give the picture SmoothPlastic at 0.7.
- Neon glows in the colour it has; use a darker one than you think. Lights cost more than glowing parts.
- White things without shadows, everything pale in one place → `PointLight`s near each other **add up**, and pets carry theirs along. In daylight
  keep each at 0.1-0.3 and let Neon do the glowing. To be sure of the cause: switch all lights off in Play and compare two screenshots.
- A room lit by `SpotLight`s is dark at the start of Play and on weak devices → in low graphics quality Roblox does not draw local lights. Let
  `Lighting` (sun, `Ambient`) carry the scene and lamps only add. A place with another light than the world: change `Lighting` on the client,
  and never on the server too, whose values overwrite it.
- The camera goes into a wall and shows black → the standard camera stops only at parts that collide **and** can be seen. Invisible colliders with a
  look that doesn't collide stop nothing: pull the camera in yourself, one render step after `RenderPriority.Camera`.
- Mornings and warm light sell a world. Dark is for a moment, not for the whole game.

## Own meshes from code, without uploading (December 2026)

- `AssetService:CreateEditableMesh()` takes corners, triangles, normals and colours per face. Then `CreateDataModelContentAsync` makes it
  fixed content that is light on memory, and `CreateMeshPartAsync` a MeshPart. Built on the server it arrives on the client. It is not saved with the
  place: build it again at each start. Edit works without a setting, but Play in a place saved to Roblox says "EditableMesh is not accessible"
  until the owner switches on "Allow Mesh / Image APIs" (Experience Settings, Security). Switched on, it works in Play (2026-12-25);
  a published game was not tried by us yet.
- Such a model is empty or half there for 1-3 s when it is first shown → a client loads these meshes only when it has to draw them, and
  `ContentProvider:PreloadAsync` does nothing for them. Put a copy inside the camera's view but behind a wall, about 3 s earlier.
- The same model in other colours, without making its meshes again: give each face a UV into a small picture with one square for each colour and shade
  (`CreateEditableImage`, `WritePixelsBuffer`, `CreateDataModelContentAsync`), and change only `MeshPart.TextureContent`. The pictures arrive on clients like
  the meshes; keep the ones that are not worn in the `TextureContent` of a `Decal`. They also load only when they are drawn, and until then the model is
  pale: let a small hidden piece wear each picture early. Four robots with six paints each work this way in our mech game.
- Hard-edged look: one normal for all three corners of a triangle, colours painted per face in three steps (top, side, underside).
- Cartoon outline: the same solid grown by 0.1 studs along its corner normals, triangles reversed, near black, no shadow. Works on every
  piece by itself, unlike `Highlight`, which has a limit and draws one line around the whole model.
- Big plates raised to one point look like pebbles. Raise them to a crease (two points) and they look like armour.
- Check by code that every solid is closed (each edge used once in each direction) and has a positive volume; a wrong one shows holes.

## Effects and animation

### A big creature or machine moved by code (December 2026)

- One Motor6D per moving plate, `Transform` set in `RunService.PreSimulation` on each client; the server sends only the goal and
  the state in attributes. 67 joints cost 0.025 ms per frame in Studio.
- Weight comes from the feet: a standing foot never moves, the leg is solved to reach it, the hips drop a little at each landing.
- One time line in seconds for a transformation, each part with its own start, length and an ease that overshoots a bit. Run it
  backwards to close. Start the next part before the last one ends.
- You see: a knee or elbow turns over in a deep bend → the bend was taken from the direction to the foot → turn the joint around one fixed
  axis of the body, as a hinge.
- You see: a foot in the air jumps when something hits the machine → the step follows the speed, and that changed at once → give the feet a
  smoothed speed.
- You see: a gun points a few degrees beside a near target → it is aimed from the shoulder, but turns in the elbow → aim from the joint that turns.
- A shot that feels weak or old: look at the path and the speed first. Straight, over 400 studs a second, with a light trail and sparks at the
  hit, reads as energy; an arc with lumps reads as a catapult.
- Look at it as a row of frozen copies in Edit, one for each moment, then measure: slide of standing feet, reach, fastest joint.

- A satisfying action has three parts: a short wind-up, the hit (sound, particles, a small shake, a number), the recovery. A digging or hitting
  loop without them feels dead even with good numbers.
- Rare things get their own moment: more time, more light, seen by everybody near. Ordinary ones stay short, or they get in the way.
- Repeated 1,000 times, an effect of half a second is too long. Let the player skip it.
- The client plays all of it. The server says what happened and when.
- A tool in the hand: check the grip from the front, the back and on a small character. Some of ours were upside down, and only the owner noticed.
- **Joints change on February 18, 2027:** R15 characters get `AnimationConstraint` joints instead of `Motor6D`, and writing `C0`/`C1` fails. Move joints through
  `joint.Transform` in `RunService.PreSimulation`, or use `IKControl`.
- `Animator` is created on the server under the `Humanoid`. Animations must belong to the owner of the game.

## Sound

- New sound on the Audio API (`AudioPlayer`, `AudioEmitter`, `Wire`), names and volumes in one list. `Sound` still works; don't rewrite what runs.
- Use Roblox's own sounds or its licensed libraries. That licence is for Roblox: another song for a video on YouTube.
- A sound that repeats gets a random pitch of ±5-10%, or it becomes unbearable.
- Sounds of other players are quieter and only near. Music lower than the actions.
- Music and effects each have their own switch, saved.
- You can't judge a sound by its title. The owner listens before it stays. What can be measured, also in Edit: play it into an `AudioAnalyzer` and read
  the peak, when it comes, the length, and from `GetSpectrum` how much is deep (< 250 Hz) and how much is high.
- Everything plays, nobody hears it, no error: the `AudioEmitter` was not directly under a part or attachment (ours was under the
  `AudioPlayer`), so it had no place in the world. Measure what arrives: `AudioListener` → `Wire` → `AudioAnalyzer.PeakLevel`. Above
  1 it crackles, and sounds that overlap add up.
- A fight adds up to 2-3.5 whatever the single volumes are. Fix: an own `AudioListener` on the camera, the same `AudioInteractionGroup` on it and
  on the emitters, then `Wire` → `AudioLimiter` (`MaxLevel` -1) → `Wire` → `AudioDeviceOutput`. Measured: never over 0.89.
- `SoundService.DefaultListenerLocation` can't be read or set by a game script (December 2026), only in Studio. Look for an
  `AudioListener` under the camera and the character, and make one if there is none.
- Good free sounds: `AssetService:SearchAudio` with `Artist = "Pro Sound Effects"` **and `AudioSubType = SoundEffect`**: the default is `Music`, which hides all
  short clips. `search_asset` of the Studio MCP lists mostly sounds that players took from other games: don't use those. Many files start with 0.1-0.2 s of silence: read
  `AudioPlayer:GetWaveformAsync` and start at the hit with `TimePosition`.
