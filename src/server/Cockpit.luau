--!strict
-- The place of the driver in one corner of a fight. The character of the driver waits invisible above the mech, so that its
-- name floats there, and gets out in front of it. `put` moves it all, with the driver, to another mech. Who drives is
-- decided in Demo and Room.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Robots = require(ReplicatedStorage:WaitForChild("Shared").Mech.Robots)

local Ground = require(script.Parent.Ground)

local Cockpit = {}
Cockpit.__index = Cockpit

local ABOVE = 44
local OUT = 15

-- Where the mech comes to stand without a driver, and what moves a place beside it out of walls and covers.
type Rest = () -> (CFrame, (place: Vector3) -> Vector3)
type Data = {
	-- Carries the attributes of the mech.
	state: Instance?,
	size: number,
	seat: Part,
	driver: Player?,
	restore: { () -> () },
	rest: Rest,
	gone: (player: Player) -> (),
}
export type Cockpit = typeof(setmetatable({} :: Data, Cockpit))

-- `gone`: the driver is dead or has left the game, but still sits here.
function Cockpit.new(rest: Rest, gone: (player: Player) -> ()): Cockpit
	local seat = Instance.new("Part")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
	seat.Transparency = 1
	seat.Size = Vector3.one
	seat.Parent = workspace
	return setmetatable(
		{
			state = nil :: Instance?,
			size = 1,
			seat = seat,
			driver = nil :: Player?,
			restore = {},
			rest = rest,
			gone = gone,
		} :: Data,
		Cockpit
	)
end

-- Whether a player could get in anywhere now.
function Cockpit.fit(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return player:IsDescendantOf(Players)
		and humanoid ~= nil
		and humanoid.RootPart ~= nil
		and humanoid.Health > 0
		and (character :: Model):IsDescendantOf(workspace)
end

local function mark(self: Cockpit)
	local state, driver = self.state, self.driver
	if state then
		state:SetAttribute("Who", if driver then driver.DisplayName else nil)
		state:SetAttribute("Driver", if driver then driver.UserId else nil)
	end
end

-- Into another mech, which stands on `root`.
function Cockpit.put(self: Cockpit, state: Instance, root: CFrame, robot: Robots.Robot)
	self.state, self.size = state, robot.scale
	self.seat.CFrame = root + Vector3.yAxis * 5
	mark(self)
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

-- From wherever the player is. They must be `fit`.
function Cockpit.enter(self: Cockpit, player: Player)
	self:leave()
	local character = player.Character :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = humanoid.RootPart :: BasePart

	self.driver = player
	mark(self)
	humanoid:UnequipTools()
	hide(character, self.restore)
	root.Anchored = true
	player.ReplicationFocus = self.seat
	local function check()
		if self.driver == player then
			self.gone(player)
		end
	end
	local died = humanoid.Died:Connect(check)
	local removed = player.CharacterRemoving:Connect(check)
	table.insert(self.restore, function()
		died:Disconnect()
		removed:Disconnect()
		player.ReplicationFocus = nil
		root.Anchored = false
	end)
end

function Cockpit.leave(self: Cockpit)
	local player = self.driver
	if not player then
		return
	end
	self.driver = nil
	mark(self)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.RootPart then
		local rest, open = self.rest()
		local under = rest.Rotation + open(rest * Vector3.new(0, 0, -OUT))
		local y = Ground.under(under.Position) + humanoid.HipHeight + humanoid.RootPart.Size.Y / 2 + 0.5
		-- Looks back at the mech.
		character:PivotTo(CFrame.new(under.X, y, under.Z) * rest.Rotation * CFrame.Angles(0, math.pi, 0))
	end
	for _, undo in self.restore do
		undo()
	end
	table.clear(self.restore)
end

-- Follows the mech, which stands on `root`.
function Cockpit.move(self: Cockpit, root: CFrame)
	self.seat.CFrame = root + Vector3.yAxis * 5
	local character = self.driver and self.driver.Character
	if character then
		character:PivotTo(root + Vector3.yAxis * (ABOVE * self.size))
	end
end

-- The fight is over.
function Cockpit.close(self: Cockpit)
	self:leave()
	self.seat:Destroy()
end

return Cockpit
