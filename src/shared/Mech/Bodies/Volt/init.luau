--!strict
-- Volt Reaper: a thin duelist on long legs. A lightning bolt in the chest, one slit for a face, wings like an X on the back,
-- a sword on each arm and a shield of light.

local Rig = require(script.Parent.Parent.Rig)

return function(rig: Rig.Rig)
	require(script.Torso)(rig)
	require(script.Head)(rig)
	require(script.Legs)(rig)
	require(script.Arms)(rig)
	require(script.SwordArm)(rig)
	require(script.Back)(rig)
end
