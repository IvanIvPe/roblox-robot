# Robot: rules for Claude

An animated mech for Roblox, in its own project, apart from Snow Dig (`../RobloxIgra`). The owner writes in Serbian:
answer in Serbian. Code, comments and commit messages are in English.

This file is the shared memory of the project. When the owner gives a lasting rule or makes a design decision, write it
here (not only in the local memory) and commit.

## Git

- Remote: `https://github.com/IvanIvPe/roblox-robot.git`. Run `git pull` before starting work.
- The repo is public by the owner's choice (2026-12-24): never commit keys, passwords or personal data.
- After each finished and checked task: commit and push right away, one task per push.
- Work on a feature branch. Merge or push to `main` only when the owner says so.
- Every clone signs with the owner's private Gmail address, the one in `git log` (never the work address): set
  `user.email` in each new clone before the first commit.
- The only author is Ivan Pesic. No `Co-Authored-By`, no "Generated with", no mention of Claude or AI in commit messages
  or pull requests. This overrides any default attribution.

## Working style

- The owner trusts you to pick design details. Decide, build in phases, and say what you chose.
- Don't test on a phone or in the phone simulator (owner, 2026-12-25): the owner wants to build now. This goes before the
  phone checks in the skill. Phase 15 was the exception; for everything after it the rule holds again until the owner says otherwise.
- Subagents are welcome when they make the work faster (owner, 2026-12-25), for example one for the body of each robot.
- Keep working until the 5-hour usage limit is really hit (100%); no early pause.
- Before each new phase (and before making new tools): say which Opus thinking level you recommend for it and why, then
  ask if you may start and wait for the answer. The owner changes the level first.

## Our Roblox skill

- `.claude/skills/roblox-game/` is a copy (2026-12-24) of the one in Snow Dig. Load it (skill `roblox-game`) before any
  Roblox work and read the reference file that fits: for the robot mostly `world-look-and-sound.md`, `performance.md` and
  `studio-and-mcp.md`.
- The two copies do not sync by themselves. A lesson that would help another game goes into this copy; tell the owner, so
  that it can go into the other one too.
- Code worth copying from Snow Dig is listed in `references/new-game.md`. Never change Snow Dig from here.

## The robot

- Goal: the style and the kind of animation in the owner's reference video (a TikTok clip, not in the repo): sharp armour plates,
  dark cartoon outlines, glowing cyan strips, and a right arm that lifts, opens plate by plate, extends a barrel and
  becomes a giant cannon.
- Our own design, never a copy of the robot in the video.
- **The robot is for fighting, not for digging** (owner, 2026-12-25). This replaces the first idea of a snow digger: don't
  build or suggest digging.
- **Its weapons must feel hi-tech** (owner, 2026-12-25): shots fly fast and straight, like energy, never like a catapult.
- Four robots to choose from (owner's wish, 2026-12-25), each with its own look, punch, shot and power, and fair against each other. Names,
  picked by Claude, the owner can change them: "Frost Breaker" (blue and orange, drill), "Magma Breaker" (crimson and black, lava claw),
  "Volt Reaper" (white and violet, thin and fast, blades), "Iron Colossus" (army green and brass, huge, hammer).
- The player can choose how hard the computer is (owner, 2026-12-25): Easy, Normal, Hard, Extreme.
- Neon must not be too strong (owner, 2026-12-25). `src/shared/Mech/Glow.luau` is the one place that sets it, `shared/Arena/Themes.luau` the bloom of every map.
- While the power (R) loads, the letters on its button shake and the seconds count down (owner, 2026-12-25).
- Progress (phase 9, the owner agreed to the idea on 2026-12-25): wins and points are saved, points unlock colours, a board shows the best players.
  Points never make a robot stronger. The gold paint can only be won, not bought.
- The look, confirmed by the owner (2026-12-24): dark blue and orange armour, ice blue lights, the right arm opens into a
  giant drill or cannon.
- Frost Breaker's own marks, kept until the owner says otherwise: a snowflake reactor in the chest, a drill for a hand, a snow plough blade on the left shoulder,
  snowcat tracks on the calves, a miner's lamp on the forehead.
- Made by code, without uploads. Where everything is: `GUIDE.md`. Read it before searching the code, and update it in the
  same commit.
- Every plate that moves is its own piece with its own joint, planned from the first phase. Code moves the joints in order.
- One big robot may have a few hundred parts. That is too many for something each player carries (about 45 there).
- Phases: 1. body and look, with screenshots from several sides (recommended level: high). 2. joints and the arm's
  transformation. 3. shooting, effects, sound. 4. a player gets in and drives it (level: high). 5. the fight
  against an enemy mech: punch, shield, cannon, health, knockout (level: high).
  6. four robots to choose from, with their own colours, looks, powers and punches (level: high).
  7. the arena: walls, covers that break, audience, lights, screens and their sounds (level: high).
  8. player against player: matches, a line, watching, levels of the computer, fair hits on slow connections (level: xhigh).
  9. progress: saved points and wins, paints to unlock, a leaderboard (level: high).
  10. getting ready for real players: a training in the first fight, no test buttons any more, a check of the real saving (level: high).
  11. first person view from inside the robot's cockpit, switched with V (level: high). The arms of the mech must look as if they are outside the
  glass, never coming out of the cabin (owner, 2026-12-25).
  12. choosing whom to fight: the computer, a challenge or a lobby; every pair has its own fight, there is no line any more (level: high).
  13. game modes: duel, 2 vs 2, waves and a cup, each against the computer or with players in a lobby (level: high).
  14. maps: city, ice, lava, orbit, with a choice and "random" (level: high).
  15. mobile support: buttons for the thumb, a camera that follows the enemy, less to draw on weak phones (level: high).
  16. getting ready to publish: all games checked again, new pictures and film, settings, the list of what has to go from the place (level: high).
  All sixteen are done (2026-12-26); the owner's steps are in `publish/OBJAVA.md`. The real data stores were tried too: the owner has switched on Studio API access.
- A match between players is won with 3 rounds (owner, 2026-12-25).
- Every robot has a quick boost to any side (Space); how many, how fast and how far depends on the robot (owner's wish, 2026-12-25).
- The rules of the game modes and of the maps were picked by Claude and are in `GUIDE.md`, chapters "The games" and "The maps"; the owner can change them.
- Whoever knows the keys can hide the list of controls during a fight (owner, 2026-12-26): H, remembered for the next time.
- Every map has the same circle and the same starts; only the covers are different. A map must be fair for both sides and for all four robots: measure it with `Balance`.
- Mobile support was asked for by the owner on 2026-12-25; how it works was picked by Claude and is in `GUIDE.md`, chapter "On a phone". It was tried only in the simulator, never on a real phone.
- Whom to fight (owner, 2026-12-25): the player chooses between the computer and a real player. Who fights the computer stays with the computer:
  nobody ever comes into that fight. Against a real player there are two ways: challenge somebody on this server to a duel, or go into a lobby
  on this server together; the fight begins when they click FIGHT.
- Asked for by the owner on 2026-12-25, during phase 10: better sounds without the needless ones, better effects (sparks and all others), then pictures, a
  video, a description and everything else that publishing needs. Publishing and uploading themselves need the owner's yes.

## Tools and safety

- Tools are in `%LOCALAPPDATA%\RobloxTools` (Rojo 7.8.1, StyLua 2.7.0, Selene 0.33.0). Before each commit with code:
  `stylua` and `selene`, both clean. Blender was not found on this computer (2026-12-24).
- Build in the test place "Robot Fight" (98428368234970), never in the live Snow Dig place (136048703444926). Check the place id
  before every change in Studio. "Allow Mesh / Image APIs" is switched on there (owner, 2026-12-25); without it no robot is built.
- If Rojo is used: port 34873, because Snow Dig uses the default one. After a change in `default.project.json` restart
  `rojo serve` and connect again in the plugin.
- Uploading a mesh, picture or animation creates an asset that our tools can't delete: ask the owner by name each time.
- Suspect any Store model or plugin: scripts named "Debounce" or "MeshHandler", or a hidden `Runtime`, are malware.
