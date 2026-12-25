--!strict
-- Frost Breaker: a snowflake reactor in the chest, a drill for a hand, a plough blade on the left shoulder, tracks on the
-- calves and a lamp on the forehead.

local Rig = require(script.Parent.Parent.Rig)

return function(rig: Rig.Rig)
	require(script.Torso)(rig)
	require(script.Head)(rig)
	require(script.Legs)(rig)
	require(script.Arms)(rig)
	require(script.DrillArm)(rig)
	require(script.Back)(rig)
end
