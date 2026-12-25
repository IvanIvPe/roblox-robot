# Code, network and cheating

## Structure that worked

```text
src/shared   pure rules and numbers, both sides can read them
src/server   the truth: data, money, chances, world
src/client   what the player sees; one module per window or effect
tests        one file per shared module
```

- `Config` holds every number and list. Items are looked up by name; only the save stores a place in a list.
- One start script per side starts modules in a fixed order and hands them a shared `ctx`. Inside `start` a module uses only the
  ones before it.
- The server writes the player's visible state in **one** function (attributes on the player), and every window listens to
  those. No remote is needed for "coins changed".
- A place with its own rules (a zone, a round) is one object per place, not `if zone == 3` in ten files.
- Before adding a module, ask what would happen without it. If the answer is "one function moves", don't add it.

## Luau and engine traps

| You see | Cause and fix |
|---|---|
| "Out of local registers" | 200 locals in one function. Move a system out into a module |
| A script stops with no message | An error inside `coroutine.resume`. Use `task.spawn` |
| Something runs one step too late | Signals are deferred: handlers run after the current code. Don't count on a handler having run in the next line |
| `require` hangs the whole game | A module yields at the top (`WaitForChild` with no end, a web call). Load in `start` |
| The first player gets no data | `PlayerAdded` was connected after they joined. Connect, then also loop over `Players:GetPlayers()` with the same function |
| Data lost when leaving | The code in `PlayerRemoving` yields before it reads the character or the player's children, and they are gone (stricter since November 2026 `[C]`). Read first, yield later |
| A list arrives with holes, keys turned into text | Remotes and JSON can't mix numbered and named keys. Send one kind |
| The same colour is found again and again as a new one | `Color3` and `Vector2` are equal with `==`, but as keys of a table every one is its own. Use `color:ToHex()` or `tostring(vector)` as the key |
| Two timers drift apart | Each side counts by itself. Send the **end time** once and compare it with `Workspace:GetServerTimeNow()` |
| Memory grows with every window opened | Connections of destroyed things. Keep them in one cleanup list per window or player |

- Use `task.*`, `Instance.new` with the parent set last, `PivotTo`, `LoadCharacterAsync`, and `TeleportAsync` with
  `ReservedServerId` for reserved servers. Look up others in `deprecated.md` (`sources.md`).
- `NaN` passes every `<` and `>` check. Test numbers from a client with `x == x` and against a range.

## Remotes

What the docs promise:

- `RemoteEvent` messages to one client arrive, in order, **also across different RemoteEvents**. A `RemoteFunction` has no fixed order
  against them, and neither do attributes. `[C]`
- `UnreliableRemoteEvent` loses anything over 1,000 bytes, and anything sent too fast. Good for effects, wrong for rewards.
- A client that fires too fast is slowed down, not dropped, on a normal remote.
- `InvokeClient` can wait forever. The server fires an event and lets the client answer.
- An instance that the client can't see (streamed out, or in `ServerStorage`) arrives as `nil`.

Order inside every server handler: **rate limit → type of every argument → is it finite and in range → game
rules (alive, near, unlocked, enough coins) → change → tell**. Take the coins and give the item in one step
without a yield between them.

A `ProximityPrompt` is a remote too: `Triggered` runs once for every press, so a prompt that buys something can be spammed. You see: coins
gone for eggs nobody saw. Fix: the server refuses until the shortest honest show is over, and the client sets
`ProximityPromptService.Enabled = false` from the press until the show ends, with a timer that turns it back on if no answer comes.

```luau
buyFunction.OnServerInvoke = function(player: Player, kind: unknown, index: unknown): (boolean, string?)
	local session = sessions[player]
	if not session or not limiter:allow(player) then
		return false, "Try again in a moment."
	end
	if kind ~= "Tool" and kind ~= "Bag" then
		return false
	end
	if type(index) ~= "number" or index % 1 ~= 0 then -- NaN and infinity stop here too
		return false
	end
	return Shop.buy(session, kind, index) -- checks the price and the unlock again
end
```

**A vehicle that the server moves, smooth for its driver:** the driver sends wishes (own time, direction, aim) and runs the same movement
code ahead. The server answers with the position and the time of the wish it belongs to. You see: the vehicle is pulled back all the time →
the client compared the old position of the server with its own newest one → keep the last 2 s of the own way, compare with the place at
that time, and move only by the difference. Measured in the robot project with 220 ms ping: 0.15 studs off. Test it with the network simulator.

**Computer opponents:**

- Let the computer write the same wishes as a player (direction, aim, shield, attack), and one module carry them out. Then it can't cheat, and
  every rule is tested by a duel of two computers.
- You see: it hardly ever shoots → its aiming mistake was rolled again with every thought, so the gun never settled → roll it once for each shot.
- You see: the same side wins nearly always → the one that is updated first cancels the hit of the other → a hit that is nearly there lands anyway.
- You see: a player with a slow connection can't block or dodge anything → the server judges the hit before the news of the shield arrives → decide it as
  late as that player's messages need to the server, with a small limit (0.2 s), because the client tells the time and could lie.
- Count before you balance: length of a round, who won, health left, and how often each weapon was used.

## Thinking like a cheater

- Ask for every new remote: *what is the worst call somebody can make, 100 times a second?*
- A name from the client is looked up in the table of actions itself, and nothing found means return. A list for the buttons can hold names
  without an action, and then the server throws an error for every such message.
- `ProximityPrompt`, `ClickDetector` and `Touched` can be faked. Check the distance and the state again on the server.
- Everything in `ReplicatedStorage` and every client script can be read. Secrets, prices that count and random rolls stay on
  the server.
- Better than catching a cheat: make it worthless (rewards come from server time and server counts, not from client
  reports). For movement-based competition look at Server Authority before writing speed checks.
- The client may guess the look (a puff, a sound) at once. The number waits for the server.
- DEV remotes exist only when `RunService:IsStudio()`, checked on the server. A DEV menu for the owner in the live game: keep its script, list and
  remote on the server and clone them into the **owner's PlayerGui** (it is sent to no other client), compare `UserId` with
  `game.CreatorId` again on every call, take only listed commands, and keep its numbers out of rankings and analytics.

## Text written by players

- Anything one player writes and another one sees (pet names, signs, plot names) goes through
  `TextService:FilterStringAsync` on the server, then `GetNonChatStringForBroadcastAsync`. If filtering fails, show nothing. Filter
  again when loading saved text.
- At most one change per player per 60 seconds, enforced on the server. If players can talk through a sign, Roblox limits all text in the
  game for at least a day and asks for an update.
- Escape player text and names before putting them in RichText.
- Leave `AutoLocalize` off on labels that show names.

## Chat

- From **May 2027** platform-integrated chat is required. Code then can't read messages: `TextChatMessage.Text` is empty and
  `Player.Chatted` is no help. Don't build anything on reading the chat; commands use `TextChatCommand`.
- Prefixes and tags through `OnIncomingMessage` are not supported there. A tag over the head is safer than one in the chat.
- The chat window belongs top left, where every game has it. Move your own UI instead.
