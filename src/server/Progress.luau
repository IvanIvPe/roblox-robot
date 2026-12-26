--!strict
-- What players have reached: loads it when they come, stores it while they play and when they go, and is the only one that
-- changes it. The rules are in Points, the shape in Save.
-- **Without a loaded save nothing is counted and nothing is written**: whoever's save can't be reached may play, but gets
-- a note instead of points. A failed load is never treated like a new player, or it would overwrite the old save.
--
-- `MechProgress` (server to one client): the save, and what the last fight gave. `MechPaint(robot, paint, buy)`: a wish.
-- `MechView(inside, bare)`: which camera the player drives with, and whether without the list of controls, for the next time.
-- What is nil stays as it is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Funnel = require(script.Parent.Funnel)
local ProfileStore = require(script.Parent.Packages.ProfileStore)
local Ranking = require(script.Parent.Ranking)
local Save = require(script.Parent.Save)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Paints = require(Shared.Mech.Paints)
local Points = require(Shared.Mech.Points)
local Robots = require(Shared.Mech.Robots)

local Progress = {}

-- Changing it starts everybody anew. Studio has its own, so that tests never touch the save of a real player.
local STORE = "MechSave" .. (if RunService:IsStudio() then "_StudioTest" else "")
-- The player hears about it when loading takes longer than this.
local SLOW = 12
local WISH_COOLDOWN = 0.05
local HOUR = 3600

local store = ProfileStore.New(STORE, Save.TEMPLATE)
local profiles: { [Player]: any } = {}
local wished: { [Player]: number } = {}
-- By both user ids: matches in the last hour.
local met: { [string]: { count: number, since: number } } = {}

local progressRemote = Instance.new("RemoteEvent")
progressRemote.Name = "MechProgress"
progressRemote.Parent = ReplicatedStorage
local paintRemote = Instance.new("RemoteFunction")
paintRemote.Name = "MechPaint"
paintRemote.Parent = ReplicatedStorage
local viewRemote = Instance.new("RemoteEvent")
viewRemote.Name = "MechView"
viewRemote.Parent = ReplicatedStorage

-- Writes a line on the screen of one player.
Progress.note = nil :: ((player: Player, message: string) -> ())?

local function note(player: Player, message: string)
	if Progress.note then
		Progress.note(player, message)
	end
end

local function saveOf(player: Player): Points.Save?
	local profile = profiles[player]
	return if profile and profile:IsActive() then profile.Data else nil
end

local function today(): number
	return os.time() // 86400
end

local function stat(player: Player, name: string, value: number)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	local entry = folder:FindFirstChild(name) :: IntValue?
	if not entry then
		local new = Instance.new("IntValue")
		new.Name = name
		new.Parent = folder
		entry = new
	end
	(entry :: IntValue).Value = value
end

local function publish(player: Player, save: Points.Save, gain: Points.Gain?)
	stat(player, "Score", save.Earned)
	stat(player, "Wins", save.Wins)
	Ranking.score(player, save.Earned)
	progressRemote:FireClient(player, save, gain)
end

function Progress.join(player: Player)
	if profiles[player] then
		return
	end
	task.delay(SLOW, function()
		if player.Parent == Players and not profiles[player] then
			note(player, "Your points are still loading. Fights don't count until then.")
		end
	end)
	-- Tries again and again until it has the save, or the player is gone.
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		return
	end
	-- For requests to delete the data of a person.
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	Save.repair(profile.Data)
	profile.OnSessionEnd:Connect(function()
		if profiles[player] == profile then
			profiles[player] = nil
			note(player, "Your points are open on another server. Fights here don't count.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	if not profile.Data.Taught then
		Funnel.join(player)
	end
	publish(player, profile.Data)
end

function Progress.leave(player: Player)
	local profile = profiles[player]
	profiles[player], wished[player] = nil, nil
	Ranking.leave(player)
	if profile then
		profile:EndSession()
	end
end

-- The paint that this player's robot wears.
function Progress.paint(player: Player, robot: string): string
	local save = saveOf(player)
	return if save then Points.wearing(save, robot) else Paints.USUAL
end

-- Whether this is a new player who has not had the training. Without a save nobody knows, and there is none.
function Progress.untaught(player: Player): boolean
	local save = saveOf(player)
	return save ~= nil and not save.Taught
end

function Progress.taught(player: Player)
	local save = saveOf(player)
	if save and not save.Taught then
		save.Taught = true
		publish(player, save)
	end
end

-- For the next time the screen opens.
function Progress.chose(player: Player, robot: string, level: string?, mode: string?, map: string?)
	local save = saveOf(player)
	if save then
		save.Robot, save.Level, save.Mode = robot, level or save.Level, mode or save.Mode
		save.Map = map or save.Map
	end
end

-- A fight of this player with `robot` is over, see Points.Fight; `rivals` are the players on the other side.
function Progress.fought(player: Player, robot: string, fight: { [string]: any }, rivals: { Player })
	local save = saveOf(player)
	if not save then
		note(player, "Your points are still loading, so this fight didn't count.")
		return
	end
	local again = 0
	for _, against in rivals do
		local a, b = player.UserId, against.UserId
		local pair = met[`{math.min(a, b)}/{math.max(a, b)}`]
		again = math.max(again, if pair and os.clock() - pair.since < HOUR then pair.count else 0)
	end
	local whole: any = table.clone(fight)
	whole.again, whole.day = again, today()
	local gain = Points.give(save, robot, whole)
	if save.Wins > 0 then
		Funnel.reach(player, "First win")
	end
	publish(player, save, gain)
end

-- Two players have finished a match. Call it after `fought` for both.
function Progress.met(one: Player, other: Player)
	local key = `{math.min(one.UserId, other.UserId)}/{math.max(one.UserId, other.UserId)}`
	local pair = met[key]
	if not pair or os.clock() - pair.since >= HOUR then
		met[key] = { count = 1, since = os.clock() }
	else
		pair.count += 1
	end
end

function paintRemote.OnServerInvoke(player: Player, robot: unknown, paint: unknown, buy: unknown): (boolean, string?)
	if type(robot) ~= "string" or not Robots.byId[robot] then
		return false, "Unknown robot"
	elseif type(paint) ~= "string" or not Paints.byId[robot][paint] then
		return false, "Unknown color"
	end
	local save = saveOf(player)
	if not save then
		return false, "Your points are still loading"
	end
	local clock = os.clock()
	if clock - (wished[player] or 0) < WISH_COOLDOWN then
		return false, "One moment"
	end
	wished[player] = clock
	if buy == true then
		local problem = Points.buy(save, robot, paint)
		if problem then
			return false, problem
		end
		Funnel.reach(player, "First color")
	elseif not Points.owns(save, robot, paint) then
		return false, "You don't have this color yet"
	end
	save.Wearing[robot] = paint
	publish(player, save)
	return true
end

viewRemote.OnServerEvent:Connect(function(player: Player, inside: unknown, bare: unknown)
	local save = saveOf(player)
	if not save then
		return
	end
	if type(inside) == "boolean" then
		save.Cockpit = inside
	end
	if type(bare) == "boolean" then
		save.Bare = bare
	end
end)

function Progress.start()
	Ranking.start()
	Players.PlayerAdded:Connect(Progress.join)
	Players.PlayerRemoving:Connect(Progress.leave)
	for _, player in Players:GetPlayers() do
		task.spawn(Progress.join, player)
	end
end

return Progress
