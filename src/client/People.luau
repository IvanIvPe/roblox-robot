--!strict
-- The other players on this server, as the server says it in their attributes (server/Demo), and everything one can ask it
-- about them. For the choice screen and for the plate of a challenge.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Arena"):WaitForChild("Maps"))
local Mech = Shared:WaitForChild("Mech")
local Modes = require(Mech:WaitForChild("Modes"))
local Robots = require(Mech:WaitForChild("Robots"))
local Mine = require(script.Parent:WaitForChild("Mine"))

local me = Players.LocalPlayer

local People = {
	-- Something about somebody is different.
	changed = Instance.new("BindableEvent"),
	-- The robot that the player looks at in the choice screen; nil until then.
	robot = nil :: string?,
}

-- `wish` is what a press on the player does, see `wishes` in server/Demo; nil when there is nothing to do.
export type Row = { player: Player, name: string, text: string, wish: string?, word: string, order: number }

local waiting = false
local function changed()
	-- Once for all attributes of that moment.
	if not waiting then
		waiting = true
		task.defer(function()
			waiting = false
			People.changed:Fire()
		end)
	end
end

local function follow(player: Player)
	player.AttributeChanged:Connect(changed)
	changed()
end

function People.doing(player: Player): string
	return (player:GetAttribute("MechDoing") :: string?) or "free"
end

-- The robot this player fights with: the one on the choice screen, or the one of the last time.
function People.mine(): string
	local save = Mine.save
	return People.robot or (if save and Robots.byId[save.Robot] then save.Robot else Robots.list[1].id)
end

-- Tells the server. Returns whether it was done, and if not, why.
function People.wish(name: string, about: any?): (boolean, string?)
	local reached, ok, message = pcall(function()
		return (ReplicatedStorage:WaitForChild("MechHall") :: RemoteFunction):InvokeServer(name, People.mine(), about)
	end)
	if not reached then
		return false, "That did not work. Try again."
	end
	return ok, message
end

-- The game of the lobby that `player` sits in, or the usual one.
function People.game(player: Player): Modes.Mode
	return Modes.byId[(player:GetAttribute("MechGame") :: string?) or ""] or Modes.usual
end

-- The map of that lobby: an id of Maps, or Maps.RANDOM.
function People.map(player: Player): string
	return (player:GetAttribute("MechGameMap") :: string?) or Maps.RANDOM
end

-- Whoever is in the same lobby, by seat; empty without one.
function People.lobby(): { Player }
	local id = me:GetAttribute("MechLobby")
	local seats = {}
	if id then
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("MechLobby") == id then
				table.insert(seats, player)
			end
		end
		table.sort(seats, function(a, b)
			return ((a:GetAttribute("MechSeat") :: number?) or 9) < ((b:GetAttribute("MechSeat") :: number?) or 9)
		end)
	end
	return seats
end

-- The seconds left of a challenge from `one` to `other`, or nil.
function People.asks(one: Player, other: Player): number?
	if one:GetAttribute("MechAsks") ~= other.UserId then
		return nil
	end
	local left = ((one:GetAttribute("MechAsksUntil") :: number?) or 0) - workspace:GetServerTimeNow()
	return if left > 0 then left else nil
end

-- "vs Ivo, 2 : 1" of a player in a fight, from their side; of the other games how far they are.
local function fight(player: Player): string
	local room = ReplicatedStorage:FindFirstChild("MechRooms") :: any
	room = room and room:FindFirstChild(player:GetAttribute("MechRoom") or "")
	local game = room and room:GetAttribute("MechGame")
	if player:GetAttribute("MechCup") then
		return "In a cup"
	elseif game == "waves" then
		return `Fights wave {room:GetAttribute("MechWave") or 1}`
	end
	local own, theirs
	for _, mech in if room then room:GetChildren() else {} do
		if mech.Name == "Mech" then
			if mech:GetAttribute("Driver") == player.UserId then
				own = mech
			else
				theirs = mech
			end
		end
	end
	if not own or not theirs then
		return "Fighting"
	elseif game == "teams" then
		return `2 vs 2, {own:GetAttribute("Wins") or 0} : {theirs:GetAttribute("Wins") or 0}`
	elseif not theirs:GetAttribute("Who") then
		return "Fights the computer"
	end
	return `vs {theirs:GetAttribute("Who")}, {own:GetAttribute("Wins") or 0} : {theirs:GetAttribute("Wins") or 0}`
end

local function row(player: Player): Row
	local doing = People.doing(player)
	local text, wish, word, order = "Free", "challenge", "CHALLENGE", 3
	local left = People.asks(me, player)
	if People.asks(player, me) then
		text, wish, word, order = "Challenges you!", "accept", "ACCEPT", 1
	elseif left then
		text, wish, word, order = `Has {math.ceil(left)} s to answer`, "cancel", "CANCEL", 1
	elseif doing == "lobby" then
		local id, count = player:GetAttribute("MechLobby"), 0
		for _, other in Players:GetPlayers() do
			count += if other:GetAttribute("MechLobby") == id then 1 else 0
		end
		local mode = People.game(player)
		text = `{mode.name} lobby, {count}/{mode.seats}`
		if count < mode.seats then
			wish, word, order = "enter", "JOIN", 2
		else
			wish, word, order = nil :: any, "", 5
		end
	elseif doing == "computer" or doing == "duel" then
		text, wish, word, order = fight(player), "watch", "WATCH", 4
	elseif doing == "new" then
		text, wish, word, order = "Just arrived", nil :: any, "", 6
	end
	return { player = player, name = player.DisplayName, text = text, wish = wish, word = word, order = order }
end

-- All others, first those one can fight at once.
function People.rows(): { Row }
	local rows = {}
	for _, player in Players:GetPlayers() do
		if player ~= me then
			table.insert(rows, row(player))
		end
	end
	table.sort(rows, function(a, b)
		return if a.order ~= b.order then a.order < b.order else a.player.UserId < b.player.UserId
	end)
	return rows
end

Players.PlayerAdded:Connect(follow)
Players.PlayerRemoving:Connect(changed)
for _, player in Players:GetPlayers() do
	follow(player)
end

return People
