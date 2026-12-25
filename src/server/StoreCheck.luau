--!strict
-- Writes a save into the real data store, reads it back like a player who comes again, and deletes it. Only in Studio and
-- only in the store of the tests. In a running test (Play), on the server:
-- `print(require(game.ServerScriptService.MechServer.StoreCheck)())`; the last line must be PASS.
-- It needs "Enable Studio Access to API Services"; without that it says so. With `true` it uses the memory instead of the
-- store, to try the check itself.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local ProfileStore = require(script.Parent.Packages.ProfileStore)
local Save = require(script.Parent.Save)

return function(memory: boolean?): string
	assert(RunService:IsStudio(), "only in Studio")
	while ProfileStore.DataStoreState == "NotReady" do
		task.wait()
	end
	local state = ProfileStore.DataStoreState
	if state ~= "Access" and not memory then
		return `FAIL: the data store can't be reached ({state})`
	end
	local lines, failed = {}, 0
	local function check(name: string, good: boolean)
		failed += if good then 0 else 1
		table.insert(lines, `{if good then "PASS" else "FAIL"}  {name}`)
	end
	local store: any = ProfileStore.New("MechSave_StudioTest", Save.TEMPLATE)
	if memory then
		store = store.Mock
	end
	local key = "Check_" .. HttpService:GenerateGUID(false)

	local first = store:StartSessionAsync(key)
	check("a new save", first ~= nil and first.Data.Points == 0 and first.Data.Taught == false)
	if first then
		local data = first.Data
		data.Points, data.Earned, data.Wins, data.Taught = 45, 105, 3, true
		data.Paints.Frost, data.Wearing.Frost, data.HardWins.Volt = { Reef = true }, "Reef", 2
		data.Robot, data.Level = "Frost", "Hard"
		first:EndSession()
		-- Until the last save is written.
		local began = os.clock()
		while first:IsActive() and os.clock() - began < 20 do
			task.wait()
		end
		local again = store:StartSessionAsync(key)
		check("comes back", again ~= nil)
		if again then
			again:Reconcile()
			Save.repair(again.Data)
			local save = again.Data
			check("points, score and wins", save.Points == 45 and save.Earned == 105 and save.Wins == 3)
			check("the training", save.Taught == true)
			check("a paint, and that it is worn", save.Paints.Frost.Reef == true and save.Wearing.Frost == "Reef")
			check("hard wins", save.HardWins.Volt == 2)
			check("the last robot and level", save.Robot == "Frost" and save.Level == "Hard")
			again:EndSession()
		end
	end
	task.wait(1)
	check("deleted again", store:RemoveAsync(key) == true and store:GetAsync(key) == nil)
	table.insert(
		lines,
		if failed == 0 then `PASS: all {#lines} ({if memory then "memory" else "data store"})` else "FAIL"
	)
	return table.concat(lines, "\n")
end
