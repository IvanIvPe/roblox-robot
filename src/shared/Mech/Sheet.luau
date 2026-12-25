--!strict
-- The colours of a robot as a small picture: a column for each colour of its armour, a row for each shade. The meshes only
-- point into it. Another picture on the same meshes is the same robot in other colours, so no mesh is made twice.

local AssetService = game:GetService("AssetService")

local Palette = require(script.Parent.Palette)

local Sheet = {}
Sheet.__index = Sheet

-- Every colour is a square of CELL pixels, so that its middle never mixes with a neighbour.
local CELL, COLUMNS, ROWS = 8, 32, 4
local SIZE = Vector2.new(CELL * COLUMNS, CELL * ROWS)
local SHADES = 3

-- Snow in the shade is blue, not grey.
local SNOW = { Color3.fromRGB(250, 253, 255), Color3.fromRGB(214, 230, 247), Color3.fromRGB(163, 198, 234) }
local LIGHT = { 1.14, 0.98, 0.66 }

-- `columns` by the hex code: as keys of a table two equal Color3 are not the same.
type Data = { colors: { Color3 }, columns: { [string]: number } }
export type Sheet = typeof(setmetatable({} :: Data, Sheet))

-- Light painted into the armour in three steps, like a cartoon, on top of the real light: 1 from above, 3 from below.
local function step(color: Color3, normal: Vector3): number
	if color == Palette.Frost.snow then
		return if normal.Y > 0.45 then 1 elseif normal.Y > -0.35 then 2 else 3
	end
	return if normal.Y > 0.3 then 1 elseif normal.Y > -0.18 then 2 else 3
end

local function shaded(color: Color3, shade: number): Color3
	if color == Palette.Frost.snow then
		return SNOW[shade]
	end
	local k = LIGHT[shade]
	return Color3.new(math.min(color.R * k, 1), math.min(color.G * k, 1), math.min(color.B * k, 1))
end

-- The finished colour of a face that looks along `normal`, for a mesh without a sheet.
function Sheet.shade(color: Color3, normal: Vector3): Color3
	return shaded(color, step(color, normal))
end

function Sheet.new(): Sheet
	return setmetatable({ colors = {}, columns = {} } :: Data, Sheet)
end

-- Where a face of this colour points to.
function Sheet.place(self: Sheet, color: Color3, normal: Vector3): Vector2
	local name = color:ToHex()
	local column = self.columns[name]
	if not column then
		table.insert(self.colors, color)
		column = #self.colors
		assert(column <= COLUMNS, "too many colours on one robot")
		self.columns[name] = column
	end
	return Vector2.new((column - 0.5) / COLUMNS, (step(color, normal) - 0.5) / ROWS)
end

-- The picture for these meshes, with every colour changed by `paint`. Call it when all meshes are made. Yields.
function Sheet.picture(self: Sheet, paint: (color: Color3) -> Color3): Content
	local pixels = buffer.create(SIZE.X * SIZE.Y * 4)
	buffer.fill(pixels, 0, 255)
	for column, color in self.colors do
		local new = paint(color)
		for shade = 1, SHADES do
			local final = shaded(new, shade)
			for y = (shade - 1) * CELL, shade * CELL - 1 do
				for x = (column - 1) * CELL, column * CELL - 1 do
					local at = (y * SIZE.X + x) * 4
					buffer.writeu8(pixels, at, math.round(final.R * 255))
					buffer.writeu8(pixels, at + 1, math.round(final.G * 255))
					buffer.writeu8(pixels, at + 2, math.round(final.B * 255))
				end
			end
		end
	end
	local image = AssetService:CreateEditableImage({ Size = SIZE })
	image:WritePixelsBuffer(Vector2.zero, SIZE, pixels)
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(image))
	image:Destroy()
	assert(result == Enum.CreateContentResult.Success, `picture failed: {result}`)
	return content
end

return Sheet
