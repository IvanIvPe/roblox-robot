# Starting another game

A new game is a new folder next to `../RobloxIgra/dig-prototype/`, in the same repo, with its own place on Roblox. Each phase ends when its
**exit** is true. Before each phase name the thinking level you recommend and why, and wait for the go-ahead (`CLAUDE.md`).

| Phase | Do | Exit |
|---|---|---|
| 1. Idea | One line, three comparable games with the *why*, scores 1-5 (`game-design.md`) | The owner chose one idea and one twist |
| 2. Grey prototype | Only the moment loop, plain blocks, no saving | The owner plays 5 minutes and wants to go on. If not: change the idea, not the colours |
| 3. Slice | One zone with real looks; input, server, save, screen, sound; the first 10 minutes | A scripted new player reaches the times in `game-design.md`; a stranger understands it without help |
| 4. Width | Zones, items, goals, reasons to return, one after the other, each playable | Economy printed in minutes; content for the first week |
| 5. Money and numbers | Passes, products, receipts, analytics | Test purchases right, double receipts give once, charts wired |
| 6. Launch | `launch-and-liveops.md`, phone, two clients, load | Every box ticked or named as not tried; the owner publishes |
| 7. Live | Look at the funnel, fix the biggest hole first | A date for the next look |

Phase 2 is there to throw ideas away cheaply. Keep it to a day or two.

## Decide early, expensive to change later

Shared or private world · what is saved for good and what is reset · currency and size of the numbers · maximum players · how a zone or round
is added · landscape or portrait · mouse, touch and gamepad from the first day · does it need Server Authority (competitive movement) or not ·
the prefix of the save key.

## Setting up

1. Folder `<game>/` with `default.project.json`, `selene.toml`, `stylua.toml`, `src/shared`, `src/server`, `src/client`, `tests/Cases`. Copy the
   first three from `../RobloxIgra/dig-prototype/` and change the name.
2. The owner creates and opens the new place in Studio, saves it, and gives its place id. Write the id in `CLAUDE.md`.
3. `rojo serve <game>\default.project.json --port 34873`: another port than the first game, so both can run. In the plugin enter that port. Check **by place
   id** that you connect the right place: syncing one game into the other one's place replaces its scripts.
4. `GUIDE.md` (where everything is, remotes, saved fields, how to test) and `PLAN.md` (why, decisions, phases) from the first day; both short.
5. In `CLAUDE.md`: which game is active, and its rules.
6. First commit after an empty Play without errors and one green unit test.

## Take from Snow Dig, don't write again

Paths are in `../RobloxIgra/dig-prototype/`. Copy, then remove what belongs to digging. Don't link the two games together.

| Piece | File | Work |
|---|---|---|
| Unit test runner | `tests/RunUnitTest.luau` | none |
| Saving library | `src/server/Packages/ProfileStore.luau` and its licence | none |
| Numbers as text (830.0K) | `src/shared/Format.luau` | none |
| Flickering surfaces, part builders | `src/shared/Seams.luau`, `Toy.luau` | none |
| Hands on a tool | `src/client/Arms.luau` | none; read the joint change in `world-look-and-sound.md` |
| Friends on the server | `src/server/Friends.luau` | none |
| Leaderboards | `src/server/Leaderboards.luau` | store names, statistics |
| Save template, repair, migration | `src/server/Data.luau` | own fields, **own store name** |
| Passes, receipts, policy | `src/server/Premium.luau`, `src/shared/Perks.luau` | own list in `Config`, new ids |
| Analytics | `src/server/Analytics.luau` | own steps |
| Windows, buttons, phone layout | `src/client/Ui.luau` | colours, places |
| Buttons that appear when needed, tutorial | `src/shared/Reveal.luau`, `Tutorial.luau`, `src/client/Reveal.luau`, `Guide.luau` | own steps |
| Daily, playtime gifts, goals | `src/shared/Daily.luau`, `Playtime.luau`, `Goals.luau` | rewards by income |
| Sounds on the Audio API | `src/client/Sounds.luau` | own list |
| Egg opening, rare moments | `src/shared/EggShow.luau`, `src/client/Juice.luau`, `Hatchery.luau` | own models |
| DEV panel | `src/client/Dev.luau` and the end of `init.server.luau` | own commands |

The looks, names and main idea are never copied: a second game that looks like the first one takes its players.
