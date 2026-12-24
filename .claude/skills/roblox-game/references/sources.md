# Where to look, what is coming, where this is from

## Looking things up

Never guess an address and never trust memory for a limit or a method name.

| Need | Where |
|---|---|
| Which page exists | `https://create.roblox.com/docs/llms.txt` (list), `.../docs/reference/engine/llms.txt` (classes), `.../docs/cloud/llms.txt` |
| Search | `https://create.roblox.com/docs/api/search?q=<words, percent-encoded>` (JSON with addresses) |
| A page as text | its address with `.md` at the end |
| Recommended now | MCP `get_best_practices`, or `https://create.roblox.com/docs/best-practices.json` |
| Out of date | `https://create.roblox.com/docs/reference/engine/deprecated.md` |
| Changes with a date | `https://create.roblox.com/docs/en-us/updates/pending.md` |
| This week's engine | `https://create.roblox.com/docs/release-notes/llms.txt` |

Skip `llms-full.txt`: it is far too big. A page that is missing here answers with a web page instead of text.

## Dates that are coming

Read on 2026-12-22. When a date has passed, check it, move the fact to its file and delete the line.

| Date | What | Touches |
|---|---|---|
| January 2027 `[C]` | New default file format for places saved from the cloud | Tools that read `.rbxl` |
| 2027-02-15 `[C]` | Pre-roll ads also in games that change how joining works | Start timers after `Player.Presence` is `Connected` |
| **2027-02-18** | R15 joints become `AnimationConstraint`; writing `C0`/`C1` fails | Tool, arm and shoulder movements |
| **May 2027** | Platform-integrated chat required | Reading messages, prefixes, chat commands |
| no date | `ReserveServer` and `TeleportToPrivateServer` go away | `TeleportAsync` with `ReservedServerId` |

## Where the knowledge is from

Written in our own words from our work on Snow Dig, Roblox's documentation (December 2026) and these repositories, read on 2026-12-22:

| Source | Licence | What it gave |
|---|---|---|
| [tabooharmony/roblox-brain](https://github.com/tabooharmony/roblox-brain) | MIT, © 2026 TabooHarmony | The idea to keep only what goes wrong, as symptom → cause → fix; traps with saving, debugging, publishing, MCP |
| [el4cteo/roblox-skills](https://github.com/el4cteo/roblox-skills) | MIT, © 2026 EL4CTEO | The newest API facts and dates; order of checks in remotes; receipts; review list |
| [msayib/roblox-dev-skill](https://github.com/msayib/roblox-dev-skill) | MIT, © 2026 | Safe work of an AI in Studio; which properties only a person can set |
| [AshExplained/roblox-skills](https://github.com/AshExplained/roblox-skills) | MIT, © 2026 AshExplained | Phases with an exit, scoring ideas, checking Store assets, feedback in three parts |
| [brockmartin/roblox-game-skill](https://github.com/brockmartin/roblox-game-skill) | **no licence**: no text taken | A few general design ideas, checked elsewhere |
| [EL4CTEO/rbx-studio-mcp](https://github.com/EL4CTEO/rbx-studio-mcp) | MIT, © 2026 | A tool, not a skill. Not installed (`studio-and-mcp.md`) |

**Left out, because it is old or wrong today:** ProfileService, Premium Payouts, touch buttons through `ContextActionService`, "at most 10,000 parts" as a rule, retention
percentages without a source, data store limits of 250 a minute (the docs say 300), "badges can't be made through MCP" (they can, we did), "Edit is closed during a playtest" (it is
open).

## Refreshing this skill

Every two or three months, or when a line here turns out wrong:

1. Read `get_best_practices` and `pending.md`; go through the dates above.
2. Check every number with a limit against its page. Remove a `[C]` that a page confirms, and a line that is no longer true.
3. Look at the changelogs of the first three repositories. Take a fact only after checking it.
4. Delete before adding: a line that nobody would get wrong any more goes out.
