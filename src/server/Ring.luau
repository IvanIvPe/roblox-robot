--!strict
-- What stands in the ring: the covers, how much each of them still takes, and when a broken one comes up again. No
-- instances here, so Balance fights in the same ring; whoever wants to show it gets `changed`, with the place it was hit
-- from.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Maps = require(Shared.Arena.Maps)
local Plan = require(Shared.Arena.Plan)
local Fight = require(Shared.Mech.Fight)
local Field = require(Shared.Mech.Field)

local Clock = require(script.Parent.Clock)

local Ring = {}
Ring.__index = Ring

-- A broken one comes up again only when nobody stands this near.
local FREE = 14

type Changed = (index: number, share: number, standing: boolean, from: Vector3?) -> ()
type Cover = Field.Cover & { health: number, backAt: number }
type Data = {
	map: Maps.Map,
	field: Field.Field,
	covers: { Cover },
	changed: Changed,
}
export type Ring = typeof(setmetatable({} :: Data, Ring))

function Ring.new(at: CFrame, map: Maps.Map, changed: Changed?): Ring
	local covers: { Cover } = {}
	for i, spot in map.covers do
		covers[i] =
			{ position = at * spot, radius = map.radius, standing = true, health = map.health, backAt = math.huge }
	end
	return setmetatable(
		{
			map = map,
			field = {
				center = at.Position,
				radius = Plan.RADIUS,
				wall = Plan.WALL,
				covers = covers :: any,
			} :: Field.Field,
			covers = covers,
			changed = changed or function() end,
		} :: Data,
		Ring
	)
end

function Ring.hurt(self: Ring, index: number, damage: number, from: Vector3)
	local cover = self.covers[index]
	if not cover.standing or damage <= 0 then
		return
	end
	cover.health = math.max(cover.health - damage, 0)
	if cover.health <= 0 then
		cover.standing, cover.backAt = false, Clock.now() + self.map.back
	end
	self.changed(index, cover.health / self.map.health, cover.standing, from)
end

-- A punch or a power of a mech on `root` hits the covers it reaches too.
function Ring.strike(self: Ring, root: CFrame, reach: number, arc: number, damage: number)
	for i, cover in self.covers do
		if Fight.reaches(root, cover.position, reach, arc) then
			self:hurt(i, damage, root.Position)
		end
	end
end

-- A mech that is `thick` hits the covers it touches.
function Ring.touch(self: Ring, position: Vector3, thick: number, damage: number)
	for i, cover in self.covers do
		if ((cover.position - position) * Vector3.new(1, 0, 1)).Magnitude < cover.radius + thick + 2 then
			self:hurt(i, damage, position)
		end
	end
end

-- All of them new, as soon as there is room.
function Ring.reset(self: Ring)
	for i, cover in self.covers do
		if cover.standing then
			cover.health = self.map.health
			self.changed(i, 1, true)
		else
			cover.backAt = 0
		end
	end
end

-- `bodies` is where somebody stands: a cover never comes up under them.
function Ring.update(self: Ring, bodies: { Vector3 })
	local now = Clock.now()
	for i, cover in self.covers do
		if cover.standing or now < cover.backAt then
			continue
		end
		local free = true
		for _, body in bodies do
			if ((body - cover.position) * Vector3.new(1, 0, 1)).Magnitude < cover.radius + FREE then
				free = false
				break
			end
		end
		if free then
			cover.standing, cover.health, cover.backAt = true, self.map.health, math.huge
			self.changed(i, 1, true)
		end
	end
end

return Ring
