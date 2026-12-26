--!strict
-- The shape of what is saved of a player: every field with its default, and the repair of what comes back. Progress loads
-- and stores it. Paints and robots are saved by their ids; a name that this version of the game doesn't know stays in
-- the save, it is only not used (see Points.owns).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Points = require(Shared.Mech.Points)

local Save = {}

-- A new field gets its default in old saves too (`Reconcile` of ProfileStore). A change of what an old one means needs
-- the next Version, and a step for it before `repair`.
Save.TEMPLATE = {
	Version = 1,
	Points = 0,
	Earned = 0,
	Wins = 0,
	HardWins = {},
	Paints = {},
	Wearing = {},
	Day = 0,
	Waves = 0,
	Cups = 0,
	Robot = "",
	Level = "",
	Mode = "",
	Map = "",
	Taught = false,
	Cockpit = false,
	Bare = false,
} :: Points.Save

-- Far more than anybody can earn, and still exact.
local MOST = 1e12

local function whole(value: any): number
	-- "Not a number" fails the comparison.
	return if type(value) == "number" and value >= 0 and value <= MOST then math.floor(value) else 0
end

local function text(value: any): string
	return if type(value) == "string" and #value <= 40 then value else ""
end

-- A new table with the entries of `value` that `keep` makes something of.
local function each<T>(value: any, keep: (value: any) -> T?): { [string]: T }
	local result = {}
	if type(value) == "table" then
		for name, entry in value do
			local new = if type(name) == "string" then keep(entry) else nil
			if new ~= nil then
				result[name] = new
			end
		end
	end
	return result
end

-- Makes everything valid, in place: whatever was in the store, the game can work with it afterwards.
function Save.repair(data: any)
	data.Version = Save.TEMPLATE.Version
	data.Points = whole(data.Points)
	-- What one has was earned once.
	data.Earned = math.max(whole(data.Earned), data.Points)
	data.Wins = whole(data.Wins)
	data.Day = whole(data.Day)
	data.Waves, data.Cups = whole(data.Waves), whole(data.Cups)
	data.HardWins = each(data.HardWins, whole)
	data.Paints = each(data.Paints, function(bought)
		return each(bought, function(has): boolean?
			return if has == true then true else nil
		end)
	end)
	data.Wearing = each(data.Wearing, function(paint): string?
		return if type(paint) == "string" then paint else nil
	end)
	data.Robot, data.Level, data.Mode = text(data.Robot), text(data.Level), text(data.Mode)
	data.Map = text(data.Map)
	-- Who has earned something knows how to fight; saves from before the training have no word about it.
	data.Taught = data.Taught == true or data.Earned > 0
	data.Cockpit = data.Cockpit == true
	data.Bare = data.Bare == true
end

return Save
