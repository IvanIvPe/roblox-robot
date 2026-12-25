--!strict
-- Iron Colossus: a walking fortress on short pillars. A turret for a head, battlements on the shoulders, a tower shield, a
-- generator with a ring gear on the back and a square war hammer that opens like a crown around the cannon.

local Rig = require(script.Parent.Parent.Rig)

return function(rig: Rig.Rig)
	require(script.Torso)(rig)
	require(script.Head)(rig)
	require(script.Legs)(rig)
	require(script.Arms)(rig)
	require(script.Shield)(rig)
	require(script.HammerArm)(rig)
	require(script.Back)(rig)
end
