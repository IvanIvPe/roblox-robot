# Testing and finding bugs

## A safe place to test

Studio uses the **live** data stores when API access is on. So one of these:

- **Local copy** (best for a public game): save the place as `.rbxl`, open it in a second Studio. Without a game id nothing can be saved, so even "Reset" is
  harmless. Rojo can sync into it.
- **Mock store:** `store.Mock:StartSessionAsync(...)` in the data module. Check in Edit that the change arrived **before** Play, and put it back before
  committing: a search for `.Mock` in `src` must find nothing.
- **Separate test game** on Roblox, for things that need real purchases, teleports or several real players.

Don't Play in the live place with the real store: the test takes the session lock of the owner's save.

## Unit tests

- Pure modules in `shared`, no Roblox calls inside; time and random numbers are arguments.
- `../RobloxIgra/dig-prototype/tests/RunUnitTest.luau` is a small runner without dependencies; copy it. Roblox's own guide: skill `rbx-unit-test`.
- **Read the total**, not only the colour. 0 of 0 is also green.
- Worth testing: prices in order, chances add up to 100%, every item has a model and a place in a shop, old saves migrate, double receipts give once,
  dates at the edges of an event, nobody can buy what is locked.
- Every bug gets a test that is red first, if the rule can be tested without the screen.

## Playing it

- **As a new player**, by a script on a clean save: walk, act, sell, buy; print the time of each first thing. Then once by hand.
- **On a phone:** simulator 667 x 375 and 800 x 360, chat open, every window. Then a real phone for speed and for thumbs.
- **Late joiner:** join when the round, the event or the storm is already running.
- **Two clients:** both see the same, both are paid, one leaves in the middle.
- **Bad behaviour:** click ten times quickly, open two windows, reset the character in the middle of the action, fire the remote with rubbish.
- **Coming back:** leave, join again, everything is there exactly once.
- **Without DEV help at least once.** DEV shortcuts skip the code that players go through: ours dug out houses that belonged to nobody.

## Finding a bug

1. **Make it happen on demand**, in the shortest way. No fix before you can see it fail.
2. Is the code running the new version? Look for the changed line in Studio, or the version in the live game. This is the answer surprisingly often.
3. Write three possible causes, with what you would see if each is true. Test the cheapest one that rules out the most.
4. Put prints with one tag (`[DBG-shop]`) on the way: sent, received, accepted, shown. The bug lies between the last one that appears and the first that is missing.
5. Fix the cause, run the same steps again, then search the code for the same mistake elsewhere.
6. Remove every line with the tag.

**Only in the live game?** Studio has no delay, no strangers and one computer. Look first at the Creator Hub's error report by version and at the server's console in the
game. Then add measuring points to the live game (server time at send, receive, show), and only then guess. Studio's network simulator adds delay; reset it afterwards,
because it stays on.

## Showing that it works

Say what you did and what you saw, with the picture or the number. "Should work" is a guess. List what was not tried.
