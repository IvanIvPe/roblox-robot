--!strict
-- The mech that the player of this client drives. The client script Drive writes the wishes, Puppet moves the mech by them
-- at once (without waiting for the server) and writes back where it is.

local Helm = {
	model = nil :: Model?,
	-- Where to walk: flat, in the world, up to 1 long.
	move = Vector3.zero,
	-- What the crosshair points at.
	aim = nil :: Vector3?,
	-- The shield is held up.
	guard = false,

	root = CFrame.identity,
	-- The open cannon points at the crosshair and may fire.
	ready = false,

	-- Fire it to open the screen where the player chooses a robot; `choosing` is true while that is open.
	choose = Instance.new("BindableEvent"),
	choosing = false,
}

return Helm
