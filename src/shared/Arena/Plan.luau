--!strict
-- The arena in numbers: the same for the rules, for the models and for Balance, which fights without models.
-- Its frame lies in the middle, on top of the floor: the first mech starts on -X, the second on +X, and both look at the
-- middle. Everything is the same on both sides, or the fight would not be fair.

local v3 = Vector3.new

local Plan = {}

-- The middle of a mech can't go further out than this. The inner face of the wall stands at WALL (measured to the middle
-- of a side), so that arms and shoulders have room.
Plan.RADIUS = 120
Plan.WALL = 134
Plan.SIDES = 24
-- From the middle to where a mech starts.
Plan.HALF = 63.5

-- Between two mechs of one team at the start.
local BESIDE = 44

-- Where mech number `index` of `count` on this side starts, in the frame of the arena: it looks straight over to the other side.
function Plan.home(side: number, index: number, count: number): CFrame
	local z = (index - (count + 1) / 2) * BESIDE
	return CFrame.lookAt(v3(side * Plan.HALF, 0, z), v3(0, 0, z))
end

-- Cover: pillars that stop shots until they break. A mech of any size fits between them and past them.
Plan.COVERS = {
	v3(0, 0, 38),
	v3(0, 0, -38),
	v3(62, 0, 62),
	v3(-62, 0, -62),
	v3(62, 0, -62),
	v3(-62, 0, 62),
}
Plan.COVER_RADIUS = 8
-- Higher than every muzzle and every chest: what flies at a mech behind it, it stops.
Plan.COVER_HEIGHT = 28
-- Plates that fall off one by one before it breaks.
Plan.COVER_PLATES = 6

-- Nothing solid may stand above this line behind the wall: the camera of a driver hangs there.
function Plan.free(radius: number): number
	return 16 + (radius - 140) * (50 - 16) / (205 - 140)
end

-- Instances of the arena that the clients look for.
Plan.TAG = "MechArena"

return Plan
