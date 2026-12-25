--!strict
-- Magma Breaker: a hunched forge golem. A furnace with a grate in the chest, bull horns, broken black rock with lava in the
-- cracks, two exhaust pipes on the back, a furnace door on the left shoulder and a claw of four talons for a hand.

local Rig = require(script.Parent.Parent.Rig)

return function(rig: Rig.Rig)
	require(script.Torso)(rig)
	require(script.Head)(rig)
	require(script.Legs)(rig)
	require(script.Arms)(rig)
	require(script.ClawArm)(rig)
	require(script.Back)(rig)
end
