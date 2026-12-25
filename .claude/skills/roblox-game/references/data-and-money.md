# Saving and Robux

## Saving

Use **ProfileStore** (one session per player, autosave, a `.Mock` store for tests). ProfileService and DataStore2 are the
old generation. Snow Dig's `server/Data.luau` is the example: `TEMPLATE`, `sanitize`, `migrate`.

- **No profile, no game.** If loading fails, tell the player and let them leave. Never carry on with default data that would be saved.
- Every new field has a default in the template, a repair in `sanitize`, and a line in the DEV reset.
- Saved numbers that point into a list (`Tool = 7`) move when the list changes. Either save the name, or raise
  `Version` and add a migration step. Test it with a save from **before** the change.
- **Don't throw away names you don't know.** After an update old servers run on for hours; a player who takes a new pet there and back has lost it when
  the repair on loading removes unknown names. Put them aside in the save and give them back when they are known (`shared/Kept.luau` in Snow Dig).
  Publish this **before** the first update that adds such names, and restart the old servers.
- Save what can't be worked out again: coins, things owned, counts. Not: rates, passes, whatever is derived.
- Put the user id in the key with a fixed prefix (`Player_123`). Roblox can then delete it by template on a right-to-be-forgotten request.
- One `NaN`, one infinity or broken UTF-8 text in the table makes the whole save fail. `sanitize` before saving, too.
- `UpdateAsync` can run its function several times. No side effects inside.
- **A failed write is an unknown write.** It may have gone through. Read it back without the cache before giving something again.
- Offline earnings: compute them in the same step that writes the new "last seen", put a cap on them, ignore short breaks.
- Trading between two players has no shared transaction. Keep a transfer record that both sides can finish later, or don't build trading.

Limits (docs, December 2026), for the whole game per minute: reads 300 + 40 × players, writes 300 + 20 × players; ordered lists
300 + 2 × players. `UpdateAsync` counts as both. One key: 4 MB of data, 4 MB of writes per minute; key and store names 50 characters.
A normal game with ProfileStore is far below this; a save after every purchase in a clicker is not.

**Before an update that changes the save format:** take a data store snapshot (Open Cloud, once a day), publish, then
restart the outdated servers. Old and new servers must not write the same save. Versions keep the first write of each
UTC hour for 30 days, so one player's progress can be brought back.

Leaderboards: an ordered data store with whole numbers, written every few minutes and on leaving, never on every change. `SetAsync` of an
ordered store fails with 517 "Additional parameter UserIds not allowed" when it gets a list of user ids: leave the third argument out
(seen 2026-12-25; it only shows with the real store).
Studio tests write to a store with another name.

## Passes

- Give what a pass brings **while playing**, from a fresh ownership check. Never write "owns pass" or its benefit in the save.
- Free trials exist since December 2, 2026 (off until switched on for each pass). During a trial `UserOwnsGamePassAsync` is true and
  `PromptGamePassPurchaseFinished` reports a purchase. For anything permanent ask
  `MarketplaceService:GetPassOwnershipAsync(player, passId)` and require `.Owned`.
- No event tells you that a trial ended or a refund happened. Ask again on joining, on use, or every minute; Roblox caches it.
- If the question fails, the answer is "don't know": keep what the player has now and ask again.
- Coins, potions and anything used up are developer products, not passes.
- The owner of the game owns every pass. Test the "not owned" case with a switch or another account.

## Products and receipts

- `ProcessReceipt` is set **once**, in one server script, before anybody can buy. Products are also sold on the store page,
  so a receipt can arrive on joining, before the data has loaded: wait for the profile, or answer `NotProcessedYet`.
- `PromptProductPurchaseFinished` is not proof of a purchase. Use it only to close a window.
- The same receipt can come again. Keep the last ~100 `PurchaseId`s **in the player's save**, in the same write as the reward.
- Return `PurchaseGranted` only when the save that holds the id is confirmed. Until then `NotProcessedYet`; Roblox asks again.

```luau
MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and waitForProfile(player)
	local grant = Products[info.ProductId]
	if profile and grant and recordOnce(profile, info.PurchaseId, grant) then -- true only after the save is confirmed
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
```

`server/Premium.luau` in Snow Dig is the whole thing, tested.

## Random things for Robux

This also covers eggs bought with coins that can be bought with Robux, luck boosts and pity systems.

- Before the purchase show **every** result with its real percentage, adding up to 100%. With a luck boost show the changed numbers.
- `PolicyService:GetPolicyInfoForPlayerAsync(player)`: with `ArePaidRandomItemsRestricted` don't offer it. No answer means not allowed.
- The content questionnaire has a question about it. Answer truthfully.

## Prices and offers that feel fair

- Sell time and comfort. Never the only way forward, never strength over other players.
- Three steps: a cheap first one, a middle one that is the best deal, a big one.
- Nothing pops up in the first minutes. A new player opens the shop when they want something from it.
- The best place for an offer is where the wish appears: a full bag, a locked slot, the next tool. One offer at a time.
- Show the price in the player's own terms ("+45% digging"), and the real remaining time. No fake countdowns, no pressure on children.
- Read prices with `GetProductInfoAsync` on the client if regional prices or price tests are on, so the shown price is the real one.
- One real purchase of the cheapest item, in the published game, before trusting any of it.
