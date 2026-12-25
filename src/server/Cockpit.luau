--!strict
-- The place of the driver: a prompt at the feet of the mech, one driver at a time. The character of the driver waits
-- invisible above the mech, so that its name floats there, and gets out in front of it.

local Players = game:GetService("Players")

local Cockpit = {}
Cockpit.__index = Cockpit

local FLAT = Vector3.new(1, 0, 1)
local REACH = 22
-- The prompt is checked by the client; here with some room for lag.
local FARTHEST = REACH + 14
local ABOVE = 44
local OUT = 15

type Data = {
	model: Model,
	seat: Part,
	prompt: ProximityPrompt,
	driver: Player?,
	restore: { () -> () },
	rest: () -> CFrame,
	left: () -> (),
}
export type Cockpit = typeof(setmetatable({} :: Data, Cockpit))

-- `rest` says where the mech comes to stand without a driver; `entered` and `left` are called after the driver has changed.
function Cockpit.new(
	model: Model,
	root: CFrame,
	rest: () -> CFrame,
	entered: (player: Player) -> (),
	left: () -> ()
): Cockpit
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
	seat.Transparency = 1
	seat.Size = Vector3.one
	seat.CFrame = root + Vector3.yAxis * 5
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Frost Breaker"
	prompt.ActionText = "Drive"
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	seat.Parent = model
	model:SetAttribute("Drivable", true)

	local self = setmetatable(
		{
			model = model,
			seat = seat,
			prompt = prompt,
			driver = nil :: Player?,
			restore = {},
			rest = rest,
			left = left,
		} :: Data,
		Cockpit
	)
	prompt.Triggered:Connect(function(player)
		if self:enter(player) then
			entered(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if self.driver == player then
			self:leave()
		end
	end)
	return self
end

-- Makes a character invisible; what it does is undone by the functions in `restore`.
local function hide(character: Model, restore: { () -> () })
	local function hideOne(thing: any)
		if thing:IsA("BasePart") or thing:IsA("Decal") then
			local before = thing.Transparency
			thing.Transparency = 1
			table.insert(restore, function()
				thing.Transparency = before
			end)
		elseif
			thing:IsA("ParticleEmitter")
			or thing:IsA("Trail")
			or thing:IsA("Beam")
			or thing:IsA("Light")
			or thing:IsA("Fire")
			or thing:IsA("Smoke")
			or thing:IsA("Sparkles")
		then
			local before = thing.Enabled
			thing.Enabled = false
			table.insert(restore, function()
				thing.Enabled = before
			end)
		end
	end
	for _, thing in character:GetDescendants() do
		hideOne(thing)
	end
	-- Hats can arrive late.
	local added = character.DescendantAdded:Connect(hideOne)
	table.insert(restore, function()
		added:Disconnect()
	end)
end

function Cockpit.enter(self: Cockpit, player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if self.driver or not character or not humanoid or not root or humanoid.Health <= 0 then
		return false
	end
	if ((root.Position - self.seat.Position) * FLAT).Magnitude > FARTHEST then
		return false
	end

	self.driver = player
	self.prompt.Enabled = false
	self.model:SetAttribute("Driver", player.UserId)
	humanoid:UnequipTools()
	hide(character, self.restore)
	root.Anchored = true
	player.ReplicationFocus = self.seat
	local function goneCheck()
		if self.driver == player then
			self:leave()
		end
	end
	local died = humanoid.Died:Connect(goneCheck)
	local removed = player.CharacterRemoving:Connect(goneCheck)
	table.insert(self.restore, function()
		died:Disconnect()
		removed:Disconnect()
		player.ReplicationFocus = nil
		root.Anchored = false
	end)
	return true
end

function Cockpit.leave(self: Cockpit)
	local player = self.driver
	if not player then
		return
	end
	self.driver = nil
	self.model:SetAttribute("Driver", nil)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.RootPart then
		local rest = self.rest()
		local under = rest * CFrame.new(0, 0, -OUT)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { character }
		local ground = workspace:Raycast(under.Position + Vector3.yAxis * 30, Vector3.yAxis * -100, params)
		local height = humanoid.HipHeight + humanoid.RootPart.Size.Y / 2 + 0.5
		local y = (if ground then ground.Position.Y else rest.Y) + height
		-- Looks back at the mech.
		character:PivotTo(CFrame.new(under.X, y, under.Z) * rest.Rotation * CFrame.Angles(0, math.pi, 0))
	end
	for _, undo in self.restore do
		undo()
	end
	table.clear(self.restore)
	self.prompt.Enabled = true
	self.left()
end

-- Follows the mech, which stands on `root`.
function Cockpit.move(self: Cockpit, root: CFrame)
	self.seat.CFrame = root + Vector3.yAxis * 5
	local character = self.driver and self.driver.Character
	if character then
		character:PivotTo(root + Vector3.yAxis * ABOVE)
	end
end

Cockpit.ABOVE = ABOVE

return Cockpit
