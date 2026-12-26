# Performance

**Measure, then change one thing, then measure again the same way.** Load Roblox's `rbx-perf-profiling` or `rbx-scene-analysis`
skill for the tools. Without a number before and after, it is not an optimisation.

## What a Studio number is worth

- Play in Studio runs the server and the client in one process on a strong computer. Good for comparing before and after, not as proof
  for a phone.
- A window without focus, minimised or covered runs slowly or draws nothing. First check that an idle frame takes about 16.7 ms.
- The device simulator shows the layout, not the speed or memory of that phone. Only a real cheap phone does.
- Network: Play alone uses none. Start a test with 2 clients and read the received kB/s there.

## What our published game measures (5 zones, everything built by code, December 2026)

| Thing | Measured in Studio on a laptop |
|---|---|
| Parts in the map | 7,844 (own limit 8,000) |
| Lights | 12 (own limit 16) |
| Triangles in view, simulated weak phone | at most 321k |
| Draw calls, simulated weak phone | at most 226 |
| Server scripts per frame, 20 simulated players | 0.29 ms |
| Received per player, the same test | 52 kB/s on average, 62 at most |

A point of comparison for a new game, not a law, and not yet proven on a real phone. Count with a DEV command, so that the
number is one click away.

## Usual causes, most common first

| You see | Cause and fix |
|---|---|
| Freeze a few seconds after joining | All modules, pictures and the map start in one frame. Show the first screen, then start the rest over several frames |
| Stutter while the game runs | One loop does all its work at once. Make a queue with a limit per frame (Snow Dig redraws at most 250 snow cells a frame), better by time (stop after 3 ms) |
| Slower after an hour | Something is never removed: connections, tweens, sounds, instances without a parent. Count instances and memory before and after 10 rounds of the same action |
| Heavy when many players are together | The server animates or sends whole states. Send the event ("pet dug here"); each client draws it, and only when near |
| Many draw calls | Many **different** meshes and materials. The same mesh many times is cheap. Reuse, resize, turn. Hide one group after another and read `Stats.SceneDrawcallCount`: in the robot game a third of each figure was its dark outlines |
| Building a map takes seconds | Parts are put into the world one by one. Build it in a detached folder, set the parent once; for a big one, in slices |
| Low frame rate looking at glass, smoke, light beams | Half-transparent layers over each other. Fewer and smaller |

- Decorations: `Anchored`, `CanCollide`, `CanTouch` and `CanQuery` off, `CastShadow` off on small ones.
- Animate on the client. The server keeps the start time and the result.
- Tweens and particles: reuse a few, don't create and destroy one for every hit.
- Search once and keep the result. `GetDescendants` or a recursive `Find...` in a loop on a big map costs milliseconds.
- Autosaves of all players start at different moments.
- Low quality still draws at least 500 studs, so distance alone does not hide a heavy map.

## Streaming

Leave `StreamingEnabled` on. In return:

- A client may not have a far object yet, or may lose it again. `WaitForChild` **with a time limit**, or a tag with
  `CollectionService:GetInstanceAddedSignal`, never a direct path into the far map.
- Before moving a player far away: `player:RequestStreamAroundAsync(position)` on the server, then move them.
- A model that makes sense only as a whole gets `ModelStreamingMode = Atomic`.
- Things every script needs at once (spawn, shop) can be `Persistent`. Keep that list short.
- Test with a small target radius, so mistakes show up at home.
