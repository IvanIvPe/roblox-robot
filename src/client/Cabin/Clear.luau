--!strict
-- Keeps the window clear: the pieces of the driver's own mech that come right in front of the crosshair, like a hammer that
-- is swung past the head, are not drawn on this client until they have passed. The head itself never is.

local Clear = {}
Clear.__index = Clear

-- Studs from the eyes, before the size of the robot: nearer than NEAR a piece is always in the way, nearer than FAR when it
-- reaches into the middle of the view, a cone that is WIDE wide for each stud.
local NEAR, FAR, WIDE = 3, 11, 0.42
local STEPS = 7
-- How quickly a piece goes and comes back (a share for each second).
local FADES = 22

type Piece = { main: BasePart, parts: { BasePart }, head: boolean, gone: number }
export type Clear = typeof(setmetatable({} :: { pieces: { Piece }, size: number }, Clear))

function Clear.new(model: Model, size: number): Clear
	local byName: { [string]: Piece } = {}
	local pieces = {}
	-- `Hand`, `Hand_glow` and `Hand_line` are one piece.
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local name = string.match(part.Name, "^([^_]+)") or part.Name
			local piece = byName[name]
			if not piece then
				piece = { main = part, parts = {}, head = string.find(name, "^Head") ~= nil, gone = 0 }
				byName[name] = piece
				table.insert(pieces, piece)
			end
			if part.Name == name then
				piece.main = part
			end
			table.insert(piece.parts, part)
		end
	end
	return setmetatable({ pieces = pieces, size = size }, Clear)
end

local function outside(point: Vector3, half: Vector3): number
	return (point - point:Min(half):Max(-half)).Magnitude
end

local function covers(part: BasePart, eye: CFrame, size: number): boolean
	local half = part.Size / 2
	local from = part.CFrame:PointToObjectSpace(eye.Position)
	local far = outside(from, half)
	if far > FAR * size then
		return false
	elseif far < NEAR * size then
		return true
	end
	local way = part.CFrame:VectorToObjectSpace(eye.LookVector)
	for i = 1, STEPS do
		local along = FAR * size * i / STEPS
		if outside(from + way * along, half) < along * WIDE then
			return true
		end
	end
	return false
end

function Clear.update(self: Clear, eye: CFrame, dt: number)
	for _, piece in self.pieces do
		local wanted = if piece.head or covers(piece.main, eye, self.size) then 1 else 0
		local gone = piece.gone
		if gone ~= wanted then
			gone += (wanted - gone) * (1 - math.exp(-FADES * dt))
			if math.abs(wanted - gone) < 0.04 then
				gone = wanted
			end
			piece.gone = gone
			for _, part in piece.parts do
				part.LocalTransparencyModifier = gone
			end
		end
	end
end

function Clear.stop(self: Clear)
	for _, piece in self.pieces do
		piece.gone = 0
		for _, part in piece.parts do
			part.LocalTransparencyModifier = 0
		end
	end
end

return Clear
