# Launch and running the game

Rules here were read in December 2026. Read the page again before relying on one (`sources.md`).

## Who can play

| Audience | What Roblox asks of the creator |
|---|---|
| 16+ and trusted friends | Account at least 2 days old, age check, the question about age-restricted content |
| Everyone, from 5 years | Also: verified identity, 2-step verification, the whole content questionnaire (at most Minimal or Mild for 5-8), 2 months of Plus/Premium **or** a refundable 1,000 Robux fee per game, and **100 unique plays by highly engaged 16+ players within 60 days** |

So a new game starts with 16+ whatever we do, and the first goal is those 100 plays. "Public" can still mean "friends only": Publish settings > Manage Audience >
Manage access. A friend who can't join is usually this switch, or the age.

## The page

- **Name:** what you do, plus the twist; one or two emoji; then leave it alone. **First sentence:** what the player does.
- **Thumbnails** 1920 x 1080, under 3 MB, 16:9. A custom one is required to appear on Home. Keep 2-5 active for the home page, Roblox shows each player the one that works for
  them. Leave the bottom edge empty, the player count covers it.
- Large faces, one action, bright, readable at the size of a stamp. Our first pictures were wide views without action; we replaced them. Let the numbers in the Home Page tab decide, not taste.
- **Video:** real gameplay only, no voice, no lyrics, no claims; 3 uploads a month, rejected ones count. Music from Roblox's own catalog is allowed (2026-12). One piece of music over the whole
  film, cuts and hits on its beat, effects under it; never a separate faded sound per clip. Stay under 30 s: the docs name no limit, other sources do `[C]`.
- **Icon** 512 x 512: one character, one object, no text.
- Pictures, name and text show what is really in the game. Misleading or copied ones reduce how often it is shown.
- Pass and badge pictures are cut to a circle.
- 5 badges a day (GMT) are free, each one more costs 100 Robux. Badges can't be deleted.

## Before publishing

- [ ] Real store on, DEV buttons only in Studio, no debug lines.
- [ ] New player from zero, on a phone; two players; one cheap real purchase in the published game.
- [ ] Maximum players set to what was tested.
- [ ] Questionnaire answered truthfully (random items for Robux: yes, if there are any).
- [ ] Analytics wired. Without them the first days teach nothing.
- [ ] Clear yes from the owner. The owner publishes.

## Every update

1. **Save format or remotes changed?** Take a snapshot of the data stores first.
2. Publish.
3. Old servers go on running with the old version. In Creator Hub > Configurations > Server management > Restart Servers choose **only servers with outdated versions**, with a few minutes'
   delay. For a small visual change let them end by themselves.
4. Look at errors by version for the first hour. Know which version to go back to.
5. Anything risky or timed sits behind a value in Experience Configs, with a default in the code, so it can be switched off without publishing.

Rhythm that Roblox recommends: content every 2-4 weeks that takes less than 3 weeks to make, from systems that exist already (new pets, a zone, quests), and rarely a new
system. Announce it as an event on the game's page.

## Measuring

Events go out only from the **server** of a **published** game. Studio sends nothing. *View Events* shows them soon, the charts need about a day.

| Log this | To learn |
|---|---|
| Onboarding funnel, one step per first success | Where do new players stop? |
| Second funnel by minutes: 1, 3, 5, 10, 20, 30, 60 | How long do they stay the first time? |
| On leaving: minutes, step or zone, first or later visit | When and where do they leave? |
| Economy: each source and each thing bought, with the real balance after it | What is never bought? What gives too much? |

- A later step counts the earlier ones as done, a repeated one is ignored. Filters look at the first step.
- Names from a short fixed list. No player names or ids in them.
- Fewer than a few hundred players: the numbers jump. Watching three people is worth more.

**What decides how often Home shows the game** (only players who come from there count): how many of those who see it play; how few leave within 60 seconds and within 3 minutes; on how many days they return
in the first month; minutes a day, up to 60; then playing with friends and spending. Averages per player, so a small game is not at a disadvantage. Order of work: thumbnail → first minute → tomorrow → friends.

Experiments need many players and 14-60 days. Until then change one thing at a time and note the date.

## Notifications (checked December 2026)

Roblox sends a player "your egg has hatched" when the server asks for it (Open Cloud, *Experience notifications*).

- Conditions: the game has 100 visits, the player is 13+ and turned them on, at most one a day per player. Delivery is never certain, so nothing may depend on it.
- The owner makes two things: a notification string (Creator Dashboard > Engagement > Notifications) and an API key with `user.user-notification:read` and `:write`,
  kept in the game's **secrets store**, never in code. HTTP requests must be allowed.
- Ask with `PromptOptIn` only after the player pressed a button that says what for; Roblox shows its question once in 30 days.
- Schedule it when the wait begins, not when the player leaves: leaving gives no time to save the id. Cancel it when they are in the game at that moment.
- Only about something of the player's own that is really ready. No adverts, no false hurry, and no gameplay behind it. Not at night: the client can send its clock.
- Secrets can't be read in a normal Studio test: make every failure mean "no notification", and test the rest without them.

## Events and dates

- The end date sits in one place, and server time decides. Test the minute before and after.
- Decide beforehand what happens with leftover event money and unfinished things.
- After the event: the text on the page, pictures, shop page, music. Write that date in the plan on the day you start the event.
