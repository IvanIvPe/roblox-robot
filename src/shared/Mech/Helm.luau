--!strict
-- What the player of this client does: the mech they drive, or the screen they look at. The client script Drive writes the
-- wishes, Puppet moves the mech by them at once (without waiting for the server) and writes back where it is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Helm = {
	model = nil :: Model?,
	-- Where to walk: flat, in the world, up to 1 long.
	move = Vector3.zero,
	-- What the crosshair points at.
	aim = nil :: Vector3?,
	-- The enemy that was under the crosshair last.
	target = nil :: Model?,
	-- The shield is held up, and the button for punch and shot.
	guard = false,
	attack = false,
	-- How far a finger moved on one of the round buttons since the last frame, in pixels: that turns the camera too.
	drag = Vector2.zero,

	root = CFrame.identity,
	-- The open cannon points at the crosshair and may fire.
	ready = false,

	-- Fire it for a boost to where the driver walks. Puppet says every frame whether the mech may, and how many it has (see
	-- Fight.boosts); then `way` is where it goes, and Puppet starts it at once.
	boost = Instance.new("BindableEvent"),
	mayBoost = false,
	boosts = 0,
	way = nil :: Vector3?,
	-- How much of a boost is still felt, 1 when it begins.
	rush = 0,

	-- Fire it to open the screen where the player chooses a robot; `choosing` is true while that is open.
	choose = Instance.new("BindableEvent"),
	choosing = false,
	-- Fire it to watch the fight through the camera of the arena, and to stop that.
	watch = Instance.new("BindableEvent"),
	watching = false,
	-- The board of the cup covers the middle of the screen.
	board = false,
	-- Fire it to change between the camera behind the mech and the one inside its head; `cockpit` is true inside.
	view = Instance.new("BindableEvent"),
	cockpit = false,
}

-- The countdown runs: whatever the driver holds counts for nothing yet.
function Helm.held(): boolean
	return workspace:GetServerTimeNow() < ((ReplicatedStorage:GetAttribute("MechStart") :: number?) or 0)
end

-- Rays of the camera don't stop at players: the driver of the other mech stands invisible above it.
function Helm.people(): { Instance }
	local characters = {}
	for _, player in game:GetService("Players"):GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	return characters
end

return Helm
