# Game design

## Before building: is it worth a prototype?

Say it in one line: *You ___ (action) to ___ (wish), together with ___, and the twist is ___.* Then give 1-5 for each:

clear within 10 seconds · fun to repeat 1,000 times · something grows and is **seen** growing · better with friends · works with one thumb ·
room for new content without new systems · can be built in weeks · fair ways to earn · our own twist

Anything at 1 or 2 is changed on paper first. Look at three successful games of that kind, write down **why** each thing works, then make
our own answer to that why. Never their names, models, texts, maps or pictures.

The first prototype has only the loop, with grey blocks. If digging in grey is boring, snow won't save it.

## Three loops

| Loop | Length | Question |
|---|---|---|
| Moment | 5-30 s | Is the action itself nice? (dig, hit, collect) |
| Session | 5-20 min | Is there always a next thing nearly affordable? |
| Days | days, weeks | What waits for me tomorrow? What do I still not have? |

The player always sees one next goal on the screen, with how much is missing.

## The first minutes

This decides most of it: Roblox counts first visits under 60 seconds and under 3 minutes against the game.

| When | What must have happened |
|---|---|
| 0:05 | Moves, sees what to do without reading |
| 0:10-0:15 | First reward |
| 0:15-0:30 | First purchase, and the difference is visible |
| about 1:00 | First "wow" (a pet, something rare, a big change of the world) |
| 2:00-3:00 | First big shared success; a look at the next zone |
| 5:00-10:00 | A purchase or gift about every half minute; the longer goal is known |

- Teach by doing: an arrow and three words. One thing at a time, at the moment it is needed.
- A hint appears after the time in which **most** players have already managed it, only for those who have not.
- Hide everything that is not needed yet. No offer for Robux, no daily window, no long text.
- A training inside the first real fight works well: the enemy stands still and does only what is being taught, its damage stays, and the real fight right after is short. First win after 40 s.
- Every step needs an end by time. Play it once doing nothing: ours went in a circle between two steps for ever.
- Fix the first random reward: the first pet is guaranteed.
- Throwing away weak pets by itself: measure a new one by the best pets the player **owns**, not by those in use. Weak ones in use make almost
  every new pet "stronger", so nothing is thrown away and the inventory fills. New kinds and the rarest always stay.
- A script that plays like a new player gives the times above within a minute after every change. Real people are slower: count on it and measure with strangers.

## Economy

- Work with **minutes**, not with prices: price = income per minute at that point × minutes that it should take. Keep a function that prints them.
- At the start every 10-30 seconds something new, later every few minutes, a new zone after 30, 120, 300 minutes.
- Each step is clearly better (15-50%), and the shop says so ("+45% digging").
- For each source of coins there is something to spend them on, planned **before** the source is added.
- New rewards (daily, gifts, boosts) scale with the player's own income, or they skip the whole beginning for a beginner and are worthless
  later.
- In a shared world, shared success raises what **digging** (the main action) pays, it doesn't hand out coins. An income per
  second for everyone let a strong player make a beginner rich who only stood there, and the beginner's first hour was gone.
  Rewards by share of the work, full from about a quarter, so helping each other still pays.
- When a round ends with a reset, compare per minute: finishing it against stopping one step before the end. Stopping must pay less.
- A short event for the whole server (a common goal for a few minutes) runs by the clock (`workspace:GetServerTimeNow() % 1800`), not from the
  server's start: friends on other servers get it at the same moment, and "every half hour" is easy to remember. Make its effort follow
  the number of players **and the time that is left**, then play it alone with the weakest tool: on a new game that is the usual case.
- Event rewards use their own currency. The main economy stays whole.
- Expected value of anything random: the sum of value × chance. Calculate it, don't feel it.
- A new top item must not make the older ones worthless overnight; let players use the old ones they like.

## Reasons to come back

- Tomorrow: a daily reward that is not lost after a missed day, and something half-finished.
- A daily reward of only coins is no reason to return: a few minutes of play give the same. What works is a different
  thing each day, one thing at the end that exists nowhere else and is shown from day 1, and a line saying what tomorrow brings.
- Something that worked for the player while they were away, collected with one click. Cap the hours and keep it to minutes
  of play, so it pulls players back without replacing playing.
- This week: goals, a collection with visible gaps, an event with a real end date.
- With others: a bonus for friends on the server, shared success, seeing what others have. Nobody can take something from somebody.
- Before players run out of content something big must open. Community designers place that wall at 2-3 hours `[C]`; our second zone
  opens after about 35 minutes.
- Limited in time may be the way it looks. Strength that can never be got again makes new players leave.

## What to build next

1. Something is broken or loses progress → that first, always.
2. Many leave in the first 3 minutes → the beginning.
3. They play once and don't return → tomorrow's reason, longer goals.
4. They return, and run out → content (a zone, an egg, an event).
5. All of that is good → earning, then growth.

Decide with the funnel and with three strangers playing while you say nothing. Players' complaints are true, their solutions are often not:
look for what they miss.

## Working with the owner

- Give a recommendation with the reason and the price in work, not five equal options. Ask only what the owner alone can decide.
- One question at a time, in plain words, with a picture where it is about looks.
- A decision goes into the project's plan with the date and the reason.
- Phases end with something playable and a list of what was tried and what was not.
