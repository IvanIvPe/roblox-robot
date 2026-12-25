--!strict
-- Turns a Shape into MeshParts: the painted armour, its glowing strips and the dark line around it.
-- Nothing is uploaded: the meshes are made in memory each time.
-- With a Sheet the armour takes its colours from a picture, which can be changed later; without one they are in the mesh.

local AssetService = game:GetService("AssetService")

local Palette = require(script.Parent.Palette)
local Shape = require(script.Parent.Shape)
local Sheet = require(script.Parent.Sheet)

local Meshes = {}

local WHITE = Color3.new(1, 1, 1)

-- Pushes every corner out along the faces that meet there, so that the line is about equally wide everywhere.
local function grown(solid: Shape.Solid): { Vector3 }
	local normals: { { Vector3 } } = {}
	for i in solid.points do
		normals[i] = {}
	end
	for _, t in solid.triangles do
		local a, b, c = solid.points[t.a], solid.points[t.b], solid.points[t.c]
		local normal = (b - a):Cross(c - a).Unit
		for _, corner in { t.a, t.b, t.c } do
			local known = false
			for _, other in normals[corner] do
				if other:Dot(normal) > 0.995 then
					known = true
					break
				end
			end
			if not known then
				table.insert(normals[corner], normal)
			end
		end
	end

	local result = {}
	for i, p in solid.points do
		local sum = Vector3.zero
		for _, normal in normals[i] do
			sum += normal
		end
		if sum.Magnitude < 1e-4 then
			result[i] = p
			continue
		end
		local direction = sum.Unit
		local least = 1
		for _, normal in normals[i] do
			least = math.min(least, direction:Dot(normal))
		end
		result[i] = p + direction * (solid.line / math.max(least, 0.45))
	end
	return result
end

local function middle(list: { { Vector3 } }): Vector3
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, points in list do
		for _, p in points do
			low, high = low:Min(p), high:Max(p)
		end
	end
	return (low + high) / 2
end

type Kind = "paint" | "glow" | "line"

local function make(
	solids: { Shape.Solid },
	kind: Kind,
	light: Color3,
	sheet: Sheet.Sheet?
): (MeshPart, Vector3, number)
	local corners = {}
	for i, solid in solids do
		corners[i] = if kind == "line" then grown(solid) else solid.points
	end
	local center = middle(corners)

	local mesh = AssetService:CreateEditableMesh()
	-- By their text: as keys two equal Color3 or Vector2 are not the same.
	local colors: { [string]: number } = {}
	local places: { [string]: number } = {}
	local count = 0
	for i, solid in solids do
		local ids = {}
		for k, p in corners[i] do
			ids[k] = mesh:AddVertex(p - center)
		end
		for _, t in solid.triangles do
			local b, c = t.b, t.c
			if kind == "line" then
				b, c = c, b
			end
			local pa, pb, pc = corners[i][t.a], corners[i][b], corners[i][c]
			local cross = (pb - pa):Cross(pc - pa)
			if cross.Magnitude < 1e-7 then
				continue
			end
			local normal = cross.Unit
			local face = mesh:AddTriangle(ids[t.a], ids[b], ids[c])
			local normalId = mesh:AddNormal(normal)
			mesh:SetFaceNormals(face, { normalId, normalId, normalId })
			if kind == "paint" and sheet then
				local place = sheet:place(t.color, normal)
				local placeId = places[tostring(place)]
				if not placeId then
					placeId = mesh:AddUV(place)
					places[tostring(place)] = placeId
				end
				mesh:SetFaceUVs(face, { placeId, placeId, placeId })
			end
			local color = if kind == "paint" and not sheet then Sheet.shade(t.color, normal) else WHITE
			local colorId = colors[color:ToHex()]
			if not colorId then
				colorId = mesh:AddColor(color, 1)
				colors[color:ToHex()] = colorId
			end
			mesh:SetFaceColors(face, { colorId, colorId, colorId })
			count += 1
		end
	end

	-- A finished mesh doesn't change any more: as fixed content it takes far less memory, and the server can send it.
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(result == Enum.CreateContentResult.Success, `mesh content failed: {result}`)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	mesh:Destroy()

	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	if kind == "glow" then
		part.Material = Enum.Material.Neon
		part.Color = light
		part.CastShadow = false
	elseif kind == "line" then
		part.Color = Palette.line
		part.CastShadow = false
	else
		part.Color = WHITE
	end
	return part, center, count
end

export type Part = { part: MeshPart, center: Vector3, kind: string, count: number }

-- The parts of one piece, with lights of the colour `light`. `center` is where the middle of the part lies in the frame of
-- the piece.
function Meshes.build(shape: Shape.Shape, light: Color3, sheet: Sheet.Sheet?): ({ Part }, number)
	local parts: { Part } = {}
	local triangles = 0
	local function add(solids: { Shape.Solid }, kind: Kind)
		if #solids == 0 then
			return
		end
		local part, center, count = make(solids, kind, light, sheet)
		table.insert(parts, { part = part, center = center, kind = kind, count = count })
		triangles += count
	end

	add(shape.paint, "paint")
	add(shape.glow, "glow")
	local lined = {}
	for _, solid in shape.paint do
		if solid.line > 0 then
			table.insert(lined, solid)
		end
	end
	add(lined, "line")
	return parts, triangles
end

return Meshes
