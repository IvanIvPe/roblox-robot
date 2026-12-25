--!strict
-- The place where mechs fight: a circle that they can't leave, and cover that stands in it until it breaks. Seen from above
-- only: every cover is a circle that is higher than what flies at a chest. The same on the server, on every client and in
-- Balance.

local CollectionService = game:GetService("CollectionService")

local Field = {}

export type Cover = { position: Vector3, radius: number, standing: boolean }
export type Field = {
	center: Vector3,
	-- For the middle of a mech, and for what is shot.
	radius: number,
	wall: number,
	covers: { Cover },
}

-- Models of covers for the clients, with the attributes `Radius` and `Standing`.
Field.TAG = "MechCover"

local FLAT = Vector3.new(1, 0, 1)
-- Going around a cover it stays this far from it.
local ROOM = 1.5
-- It starts to turn away from the edge this many studs before it.
local EDGE = 14

-- The first standing cover on the way, and how far away it is. `room` makes the covers bigger, for something thick.
function Field.blocked(field: Field, from: Vector3, to: Vector3, room: number?): (Cover?, number)
	local way = (to - from) * FLAT
	local length = way.Magnitude
	local first: Cover?
	local nearest = length
	if length < 0.01 then
		return nil, length
	end
	local direction = way / length
	for _, cover in field.covers do
		if cover.standing then
			local offset = (cover.position - from) * FLAT
			local radius = cover.radius + (room or 0)
			local middle = offset:Dot(direction)
			local beside = offset:Dot(offset) - middle * middle
			if beside < radius * radius then
				local half = math.sqrt(radius * radius - beside)
				-- Behind it already, or not there yet.
				if middle + half > 0 and middle - half < nearest then
					first, nearest = cover, math.max(middle - half, 0)
				end
			end
		end
	end
	return first, nearest
end

-- Which way to walk to get to `to` around the covers, 1 long; `thick` is half the width of the mech.
function Field.way(field: Field, from: Vector3, to: Vector3, thick: number): Vector3
	local direct = (to - from) * FLAT
	if direct.Magnitude < 0.01 then
		return Vector3.zero
	end
	local way = direct.Unit
	-- A little less than its real width: right beside a cover it must not think that it is stuck.
	local cover = Field.blocked(field, from, to, thick - ROOM)
	if cover then
		local across = way:Cross(Vector3.yAxis)
		-- On the side where it passes already, so that it never changes its mind halfway.
		local side = if (from - cover.position):Dot(across) >= 0 then 1 else -1
		local corner = cover.position + across * (side * (cover.radius + thick + ROOM))
		local round = (corner - from) * FLAT
		if round.Magnitude > 0.1 then
			way = round.Unit
		end
	end
	-- Along the edge instead of against it. A straight way to a place inside never leaves the circle.
	local out = (from - field.center) * FLAT
	local near = (out.Magnitude - (field.radius - EDGE)) / EDGE
	if near > 0 and ((to - field.center) * FLAT).Magnitude > field.radius then
		local outward = way:Dot(out.Unit)
		if outward > 0 then
			local along = way - out.Unit * (outward * math.min(near * 1.5, 1))
			way = if along.Magnitude > 0.2 then along.Unit else -out.Unit
		end
	end
	return way
end

-- The place behind a cover, seen from `enemy`.
function Field.behind(cover: Cover, enemy: Vector3, thick: number): Vector3
	local away = (cover.position - enemy) * FLAT
	local way = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
	return cover.position + way * (cover.radius + thick + 0.5)
end

-- The nearest free place: inside the circle of `radius` and not in a cover.
function Field.open(field: Field, position: Vector3, thick: number, radius: number?): Vector3
	local place = position
	for _, cover in field.covers do
		local offset = (place - cover.position) * FLAT
		local least = cover.radius + thick
		if cover.standing and offset.Magnitude < least then
			local out = if offset.Magnitude > 0.01 then offset.Unit else Vector3.xAxis
			place += out * (least - offset.Magnitude)
		end
	end
	local out = (place - field.center) * FLAT
	local most = radius or field.radius
	if out.Magnitude > most then
		place += out.Unit * (most - out.Magnitude)
	end
	return place
end

local covers: { Cover }?

-- On a client: all covers that are there, kept up to date.
function Field.seen(): { Cover }
	if covers then
		return covers
	end
	local list: { Cover } = {}
	covers = list
	local known: { [Instance]: Cover } = {}
	local function add(model: Instance)
		local cover = {
			position = (model :: Model):GetPivot().Position,
			radius = model:GetAttribute("Radius") :: number,
			standing = model:GetAttribute("Standing") == true,
		}
		known[model] = cover
		table.insert(list, cover)
		model:GetAttributeChangedSignal("Standing"):Connect(function()
			cover.standing = model:GetAttribute("Standing") == true
		end)
	end
	CollectionService:GetInstanceAddedSignal(Field.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Field.TAG):Connect(function(model)
		local at = known[model] and table.find(list, known[model])
		if at then
			table.remove(list, at)
		end
		known[model] = nil
	end)
	for _, model in CollectionService:GetTagged(Field.TAG) do
		add(model)
	end
	return list
end

return Field
