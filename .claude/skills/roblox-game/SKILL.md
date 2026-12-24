---
name: roblox-game
description: Roblox game development in this repo, for the current game and for new ones. Use for any work on Luau code, Roblox Studio or its MCP tools, Rojo, maps, models, UI, sounds, saving, Robux items, game design, balance, testing, publishing or live updates. Also use when something in a game is wrong - progress not saving, lag or freezes after joining, UI covering the chat or cut off on a phone, a prompt or button that does nothing, flickering surfaces, a black screenshot, Rojo not syncing, a purchase not given, works in Studio but not live, players leaving early - and when starting a new game or choosing what to build next.
---

# Roblox game

Lessons from our own published game, checked against Roblox's documentation in December 2026, plus the
best of six public skills. It holds only what is easy to get wrong. General Luau and design knowledge is
assumed.

**When sources disagree:** the owner's words, then the project's `CLAUDE.md` and `GUIDE.md`, then Roblox's
live docs, then this skill, then your memory. Roblox changes every week, so memory comes last.

**`[C]`** marks a claim that community authors measured and no official page confirms. Check it before
building on it.

## Start of every task

1. Read the project's guide (`../RobloxIgra/dig-prototype/GUIDE.md` for Snow Dig) and open only the files it names.
2. Read the reference file that fits the task (table below). Facts in an unread file help nobody, so read it
   **before** planning, not when stuck.
3. Touching an engine API? Call `list_roblox_skills` and `get_best_practices` in the Studio MCP, load every
   Roblox skill that fits, and follow it over older habits.
4. Touching Studio? `list_roblox_studios`, then confirm by place id that the `studio_id` is the place you mean.
   Several places can be open.
5. Unsure whether an API exists or still works? Look it up: `references/sources.md` says where.

## What needs the owner's clear yes

Each of these is asked for by name, every time. An earlier yes covers only what it named.

- Publishing, restarting live servers, changing who can play.
- Anything that costs Robux, and creating passes, products, badges or uploaded assets: none can be deleted.
- Changing prices, chances or saved data of a live game.
- Banning, messaging or notifying players.
- Deleting or overwriting anything you did not make in this session.
- Installing a plugin, package or tool, or enabling an MCP permission.

**A public game is somebody's evening.** Never Play, test or run write code in the live place with the real
save: Studio reads and writes the **live** data stores. Use a local copy, or the mock store
(`references/test-and-debug.md`).

## The traps that cost the most

| You see | Cause and fix |
|---|---|
| Players lose progress | A failed load was treated as a new player, and then saved over the old data. No loaded profile: no play, no save |
| A purchase is paid and never given | Several or missing `ProcessReceipt` handlers, or "granted" returned before the save was confirmed. One handler, granted once per `PurchaseId`, confirmed only when saved |
| Pass benefits stay after a free trial or a refund | Ownership was saved or cached. Ask `UserOwnsGamePassAsync` each time it matters, never write it to the save |
| An exploiter gets free items | The server believed the client. The client sends a wish ("buy item 3"); the server checks type, range, distance, price and cooldown, then acts |
| The game freezes a few seconds after joining | Everything starts in one frame. Spread the start over frames, show the first screen first |
| The tutorial or a timer is half over when the player arrives | It started on `PlayerAdded`, during loading or a pre-roll ad. Wait for `player.Presence == Enum.PlayerPresence.Connected` |
| UI covers the chat, the top bar or the thumbstick | Reserved zones were ignored: chat top left, thumbstick bottom left, jump bottom right. `references/ui-and-input.md` |
| Surfaces flicker | Two faces lie in the same plane. Move one by 0.01-0.05 studs; `shared/Seams.luau` in Snow Dig finds them |
| Code changes don't arrive in Studio | The Rojo plugin does not reconnect after `rojo serve` restarts. Reconnect, read the change list, accept, then check in Edit that the change is there |
| Models vanished after a Rojo sync | Rojo mapped a folder that lives only in the place. Never map it; Rojo can't create mesh ids |
| "Fixed" but players still have the bug | Saved is not published, and publishing does not move players off old servers |
| A screenshot is black or empty | Studio is minimised or covered, or the area has not streamed in yet |
| A test run is green | Zero tests ran. Check that the total is what you expect |
| A model from the Store "works fine" | Hidden scripts. Look through every descendant first; copy only the meshes out |
| Numbers feel fine to you, new players leave | You know the game. Look at the funnel, then watch a stranger play in silence |

## Which file to read

| Task or symptom | File |
|---|---|
| Studio, MCP tools, Rojo, screenshots, input in tests, permissions, Open Cloud | `references/studio-and-mcp.md` |
| Structure, modules, Luau traps, remotes, cheating, player-written text, chat | `references/code-and-network.md` |
| Saving, migrating saves, leaderboards, passes, products, receipts, random items, prices | `references/data-and-money.md` |
| Windows, buttons, phone layout, gamepad, prompts, input | `references/ui-and-input.md` |
| Lag, freezes, memory, part budgets, streaming | `references/performance.md` |
| Maps, models, Store assets, lighting, effects, animation, sound | `references/world-look-and-sound.md` |
| Idea, core loop, first minutes, economy, goals, reasons to return, what to build next | `references/game-design.md` |
| Unit tests, safe test saves, several players, phones, finding a bug | `references/test-and-debug.md` |
| Store page, publishing, audience, badges, analytics, updates, events | `references/launch-and-liveops.md` |
| Starting another game | `references/new-game.md` |
| Where to look things up, dates that are coming, where this knowledge is from | `references/sources.md` |

Most real tasks need two: a new shop window is UI **and** money; a new zone is world **and** design.

## How to build

**Tracer bullet first:** the thinnest version that goes all the way through input, server, save and screen. Play
it. Then widen it. A system built layer by layer is only playable, and only wrong, at the very end.

**Rules apart from Roblox:** prices, chances, unlock conditions and dates live in pure modules that take the time
and the random number as arguments. Those get unit tests. Instances, remotes and tweens stay thin around them.

**One owner for each thing:** one module changes coins, one function writes the player's attributes, one place
holds the numbers.

## When is it done

Say "done" only with evidence you saw in this session:

- [ ] Formatter and linter clean, unit tests green with the expected total.
- [ ] Played it in a test copy: the new thing works, and the output has no new errors.
- [ ] Tried it as a new player, on a phone screen, and with what a hostile client could send.
- [ ] Looked at it: a screenshot of anything visual, from where the player stands.
- [ ] Test switches are off, the real store is back, the guide is updated.
- [ ] What was **not** tried is named (a real phone, a full server, a real purchase).

## Keep it alive

A lesson that cost more than ten minutes and would help another game goes into the matching reference file as
*you see → cause → fix*, in the same commit. One that is only about this game goes in the project's guide. Replace a
wrong line instead of adding a second one, and put a date on anything Roblox can change.
