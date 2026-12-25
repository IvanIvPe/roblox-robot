--!strict
-- The leaderboard: the score of every player (all points ever earned) in an ordered data store, one whole number with the
-- user id as the key. Roblox can show the same store in the "Friends" and "Global" lists of the player list, when the owner
-- registers it in Creator Hub (Leaderboard). Studio has a store of its own, so that tests never change the real one.
-- The best ones are in the attribute `MechTop` of ReplicatedStorage, as JSON: { { id, name, score } }, best first.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local ProfileStore = require(script.Parent.Packages.ProfileStore)
local Points = require(ReplicatedStorage:WaitForChild("Shared").Mech.Points)

local Ranking = {}

local STORE = "MechScore" .. (if RunService:IsStudio() then "_StudioTest" else "")
Ranking.ROWS = 10
-- Seconds between two looks at the store, and between two writes for the same player.
local READ, WRITE = 60, 120
local TRIES = 3
-- A server that closes waits so long for the last writes.
local CLOSING = 20

local saved: { Points.Row } = {}
local names: { [number]: string } = {}
-- The scores of the players here, and what of them this server has written.
local here: { [number]: number } = {}
local written: { [number]: number } = {}
local pending = 0

-- Nothing is saved in a Studio without access to the data stores.
local function open(): boolean
	while ProfileStore.DataStoreState == "NotReady" do
		task.wait(0.2)
	end
	return ProfileStore.DataStoreState == "Access"
end

local store: OrderedDataStore?
local function get(): OrderedDataStore
	local found = store or DataStoreService:GetOrderedDataStore(STORE)
	store = found
	return found
end

local function show()
	local rows = Points.rank(saved, here, Ranking.ROWS)
	for _, row in rows do
		local player = Players:GetPlayerByUserId(row.id)
		row.name = if player then player.DisplayName else names[row.id] or "Player"
	end
	ReplicatedStorage:SetAttribute("MechTop", HttpService:JSONEncode(rows))
end

local function write(id: number)
	local score = here[id]
	if not score or score <= 0 or written[id] == score then
		return
	end
	written[id] = score
	pending += 1
	task.spawn(function()
		local ok, problem = open(), "" :: any
		if ok then
			for try = 1, TRIES do
				ok, problem = pcall(function()
					-- Without the list of user ids that other stores take: an ordered one refuses the whole call. The key is
					-- the user id already.
					get():SetAsync(tostring(id), score)
				end)
				-- A newer score is on its way already.
				if ok or (written[id] ~= nil and written[id] ~= score) then
					break
				end
				task.wait(2 * try)
			end
			if not ok and written[id] == score then
				-- The next round tries again.
				written[id] = nil
				warn(`[Ranking] not saved: {problem}`)
			end
		end
		pending -= 1
	end)
end

local function read()
	local ok, page = pcall(function()
		return get():GetSortedAsync(false, Ranking.ROWS):GetCurrentPage()
	end)
	if not ok then
		warn(`[Ranking] not read: {page}`)
		return
	end
	local rows: { Points.Row } = {}
	local unknown = {}
	for _, entry in page do
		local id = tonumber(entry.key)
		if id then
			table.insert(rows, { id = id, name = "", score = entry.value })
			if not names[id] and id > 0 then
				table.insert(unknown, id)
			end
		end
	end
	if #unknown > 0 then
		local known, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(unknown)
		end)
		for _, info in if known then infos else {} do
			names[info.Id] = info.DisplayName
		end
	end
	saved = rows
end

-- The score of a player here, whenever it changes.
function Ranking.score(player: Player, score: number)
	here[player.UserId] = score
	show()
end

function Ranking.leave(player: Player)
	local id = player.UserId
	write(id)
	-- Stays on the board until the store is read again.
	local row = if here[id] then { id = id, name = player.DisplayName, score = here[id] } else nil
	names[id] = player.DisplayName
	if row then
		saved = Points.rank(saved, { [id] = row.score }, Ranking.ROWS)
	end
	here[id], written[id] = nil, nil
	show()
end

function Ranking.start()
	show()
	task.spawn(function()
		if not open() then
			return
		end
		local wrote = os.clock()
		while true do
			read()
			show()
			task.wait(READ)
			if os.clock() - wrote >= WRITE then
				wrote = os.clock()
				for id in here do
					write(id)
				end
			end
		end
	end)
	game:BindToClose(function()
		for id in here do
			write(id)
		end
		local since = os.clock()
		while pending > 0 and os.clock() - since < CLOSING do
			task.wait(0.1)
		end
	end)
end

return Ranking
