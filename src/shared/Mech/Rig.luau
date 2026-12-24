--!strict
-- The list of moving pieces: which piece hangs on which, and where its joint is.

local Shape = require(script.Parent.Shape)

local Rig = {}
Rig.__index = Rig

export type Piece = { name: string, parent: string?, joint: CFrame, shape: Shape.Shape }
type Data = { pieces: { Piece }, byName: { [string]: Piece } }
export type Rig = typeof(setmetatable({} :: Data, Rig))

function Rig.new(): Rig
	return setmetatable({ pieces = {}, byName = {} } :: Data, Rig)
end

-- `joint` is in the frame of the parent. The piece is drawn in the frame of its own joint, before any turning.
function Rig.add(self: Rig, name: string, parent: string?, joint: CFrame, draw: (shape: Shape.Shape) -> ()): Piece
	assert(not self.byName[name], `piece {name} exists already`)
	assert(not parent or self.byName[parent], `piece {name}: no parent {parent}`)
	local shape = Shape.new()
	draw(shape)
	local piece = { name = name, parent = parent, joint = joint, shape = shape }
	self.byName[name] = piece
	table.insert(self.pieces, piece)
	return piece
end

function Rig.mirrorFrame(frame: CFrame): CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = frame:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end

-- Two pieces, drawn once: name .. "R" and its mirror image name .. "L". A parent that ends in "*" is a pair as well.
function Rig.pair(self: Rig, name: string, parent: string, joint: CFrame, draw: (shape: Shape.Shape) -> ())
	local right = self:add(name .. "R", (string.gsub(parent, "%*$", "R")), joint, draw)
	local left = self:add(name .. "L", (string.gsub(parent, "%*$", "L")), Rig.mirrorFrame(joint), function() end)
	left.shape = right.shape:mirrored()
end

-- Where every piece stands when the hips are at `hips` and the joints are turned by `transforms`.
function Rig.solve(self: Rig, hips: CFrame, transforms: { [string]: CFrame }): { [string]: CFrame }
	local frames = {}
	for _, piece in self.pieces do
		if piece.parent then
			local frame = frames[piece.parent] * piece.joint
			local transform = transforms[piece.name]
			frames[piece.name] = if transform then frame * transform else frame
		else
			frames[piece.name] = hips
		end
	end
	return frames
end

return Rig
