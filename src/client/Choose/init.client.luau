--!strict
-- The screen where the player chooses a robot, the game (Modes), the map (Maps) and whom to play it with: the computer with its robot and level, or real
-- players, by a challenge or in a lobby (server/Hall). It opens once by itself when the player has arrived, when `Helm.choose` fires,
-- after a game with players, who are in the lobby then, and after the waves and a cup. While it is open `Helm.choosing` is true, the camera is in the
-- hangar of Stage and the character stands still. It closes with the X, or when this player drives a mech.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(script.Parent:WaitForChild("Keys"))
local Mine = require(script.Parent:WaitForChild("Mine"))
local Models = require(script.Parent:WaitForChild("Models"))
local People = require(script.Parent:WaitForChild("People"))
local Panel = require(script:WaitForChild("Panel"))
local Stage = require(script:WaitForChild("Stage"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Light = require(Shared:WaitForChild("Arena"):WaitForChild("Light"))
local Maps = require(Shared:WaitForChild("Arena"):WaitForChild("Maps"))
local Mech = Shared:WaitForChild("Mech")
local Helm = require(Mech:WaitForChild("Helm"))
local Levels = require(Mech:WaitForChild("Levels"))
local Modes = require(Mech:WaitForChild("Modes"))
local Paints = require(Mech:WaitForChild("Paints"))
local Points = require(Mech:WaitForChild("Points"))
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))

local USUAL_VIEW = 70
local player = Players.LocalPlayer

-- Far above everything else in the place.
local PLACE = CFrame.new(0, 3000, 0)
-- After the choice moves on, this long until the robot on the table changes: running over the cards builds nothing.
local SETTLES = 0.12
-- Before the default scripts look at the same keys, and before our own buttons.
local PRIORITY = 3000
-- After the server said yes, the player sits in the robot within this time.
local PATIENCE = 5
-- And gets out of it within this one.
local GETS_OUT = 3
-- A paint that the player has is worn as soon as they have looked at it for this long.
local WEARS = 0.3
-- The server hears of another robot in the lobby after this time.
local TELLS = 0.25
-- How often the seconds of a challenge are written anew.
local TICKS = 0.25
-- Radians for one screen width, and for a second with the thumbstick.
local DRAG, STICK = 5, 2.6

-- The finished models that have arrived, by id.
local templates = Models.ready

local stage: Stage.Stage?
local connections: { RBXScriptConnection } = {}
-- Counts the openings: what comes late for an old one does nothing.
local opening = 0
local busy = false
local chosen = Robots.list[1]
-- On the robot now, also one that the player doesn't have yet.
local paint = Paints.USUAL
local changed = 0
-- The first visit: only the robots to choose from, and the easiest enemy.
local fresh = false
-- Until the player has chosen something, the robot of the last time is shown.
local touched = false
-- Counts the changes of the paint.
local tried = 0
-- What stands on the table: the robot, its paint, and whether its model was there.
local shownId: string?
local shownPaint = ""
local shownReady = false
-- 0 is a random enemy.
local enemy = 0
local level = table.find(Levels.list, Levels.usual) or 1
-- The game, in Modes.list.
local mode = 1
-- The id of a map, or a random one every time.
local map = Maps.RANDOM
-- The player wants to fight a real player, and the one in the list that the keys are on.
local players = false
local rival: Player?
-- What was before, for the way back.
local before: { frame: CFrame, fov: number, touch: boolean, players: boolean }?

local panel: Panel.Panel
local hints: () -> ()
local look: () -> ()
local padKey = Keys.name

local tick, picked, go = Sounds.around("Tick"), Sounds.around("Pick"), Sounds.around("Go")
local unlocked = Sounds.around("Unlock")

-- A dark curtain over the cut from one place to the other.
local curtain = Instance.new("ScreenGui")
curtain.Name = "MechCurtain"
curtain.ResetOnSpawn = false
curtain.IgnoreGuiInset = true
curtain.DisplayOrder = 30
curtain.Enabled = false
local cloth = Instance.new("Frame")
cloth.Size = UDim2.fromScale(1, 1)
cloth.BackgroundColor3 = Color3.fromRGB(13, 17, 34)
cloth.BorderSizePixel = 0
cloth.Parent = curtain

local function cut()
	curtain.Enabled = true
	cloth.BackgroundTransparency = 0
	local lift = TweenService:Create(cloth, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		BackgroundTransparency = 1,
	})
	lift.Completed:Connect(function(state)
		-- A newer cut stops this one before its end.
		if state == Enum.PlaybackState.Completed then
			curtain.Enabled = false
		end
	end)
	lift:Play()
end

-- What the plate is about now. New players only fight the computer.
local function view(): Panel.View
	return if People.doing(player) == "lobby" then "lobby" elseif players and not fresh then "players" else "computer"
end

-- The game that is on the screen: in a lobby that of the lobby. New players begin with a duel.
local function playing(): Modes.Mode
	return if view() == "lobby" then People.game(player) elseif fresh then Modes.usual else Modes.list[mode]
end

-- Whether this player may change the game of the lobby.
local function hosts(): boolean
	return People.lobby()[1] == player
end

-- Where it is played: new players begin in the city.
local function place(): string
	return if view() == "lobby" then People.map(player) elseif fresh then Maps.usual.id else map
end

local function mapBuilt(id: string): boolean
	return id == Maps.RANDOM or Models.arena[id] ~= nil
end

local function against()
	local input = UserInputService.PreferredInput
	local may = view() ~= "lobby" or hosts()
	local function key(keyboard: string, pad: Enum.KeyCode): string
		return if not may
			then ""
			elseif input == Enum.PreferredInput.KeyboardAndMouse then `[{keyboard}]`
			elseif input == Enum.PreferredInput.Gamepad then `[{padKey(pad)}]`
			else ""
	end
	panel:against(playing(), Robots.list[enemy], Levels.list[level], Mine.save, key("M", Enum.KeyCode.ButtonL3))
	panel:where(place(), mapBuilt, key("B", Enum.KeyCode.ButtonR3))
end

-- Is every robot there that the button FIGHT needs? The computers of the bigger games can be any of them.
local function complete(): boolean
	local now = view()
	if now == "computer" and playing().id ~= "duel" or now == "lobby" then
		for _, robot in Robots.list do
			if not templates[robot.id] then
				return false
			end
		end
	end
	return templates[chosen.id] ~= nil
end

local function refresh()
	local there = mapBuilt(place())
	local ready = complete() and there
	local waits = view() == "lobby" and player:GetAttribute("MechReady") == true
	panel:turn(
		if busy then "starting" elseif not ready then "building" elseif waits then "waiting" else "ready",
		if there or not templates[chosen.id] then nil else `the map {Maps.byId[place()].name}`
	)
end

-- Into the back of the hangar with the parts of this map, or of the stadium.
local function store(id: string)
	local now = stage
	if now then
		now:store(Models.arena[id])
		if Models.covers[id] then
			now:store(Models.covers[id])
		end
	end
end

-- The robots are built one after another while the server starts.
local function built(id: string)
	if stage then
		stage:warm(Robots.byId[id], templates[id])
	end
	panel:ready(id)
	refresh()
end

-- Writes the robot and its paint on the screen.
local function present()
	panel:choose(Robots.painted(chosen.id, paint))
	panel.colors:show(Mine.save, chosen.id, paint)
end

local function take(id: string)
	chosen = Robots.byId[id]
	paint = if Mine.save then Points.wearing(Mine.save, id) else Paints.USUAL
	changed = os.clock()
	People.robot = id
	present()
	look()
end

local told = 0
local function pick(id: string)
	if busy or id == chosen.id then
		return
	end
	touched = true
	Sounds.play(picked)
	take(id)
	told += 1
	local mine = told
	task.delay(TELLS, function()
		if mine == told and view() == "lobby" then
			People.wish("robot")
		end
	end)
end

-- Tells the server which paint to wear or to buy.
local function wish(robot: string, id: string, buy: boolean): (boolean, string?)
	local reached, ok, message = pcall(function()
		return (ReplicatedStorage:WaitForChild("MechPaint") :: RemoteFunction):InvokeServer(robot, id, buy)
	end)
	return reached and ok, if reached then message else nil
end

-- Wears what the player looks at, if they have it. Yields.
local function wear()
	tried += 1
	local save = Mine.save
	if save and Points.owns(save, chosen.id, paint) and Points.wearing(save, chosen.id) ~= paint then
		wish(chosen.id, paint, false)
	end
end

local function try(id: string)
	if busy or id == paint then
		return
	end
	touched = true
	paint = id
	tried += 1
	local mine = tried
	Sounds.play(tick)
	present()
	task.delay(WEARS, function()
		if mine == tried and Helm.choosing then
			wear()
		end
	end)
end

local function nextPaint()
	if fresh then
		return
	end
	local list = Paints.lists[chosen.id]
	local index = 1
	for i, entry in list do
		if entry.id == paint then
			index = i
		end
	end
	try(list[index % #list + 1].id)
end

local buying = false
local function unlock()
	local save = Mine.save
	if busy or buying or fresh or not save or Points.owns(save, chosen.id, paint) then
		return
	end
	local entry = Paints.byId[chosen.id][paint]
	if entry.wins then
		panel:say(`Win {entry.wins} fights with this robot on Hard, on Extreme or against players.`)
		return
	elseif entry.price and save.Points < entry.price then
		panel:say(`{Points.amount(entry.price - save.Points)} to go. Win fights to get them.`)
		return
	end
	buying = true
	local ok, message = wish(chosen.id, paint, true)
	buying = false
	if ok then
		Sounds.play(unlocked)
		if stage then
			stage.flash = 2.5
		end
	elseif Helm.choosing then
		panel:say(message or "That did not work. Try again.")
	end
end

-- The save has come, or something in it is different.
local function saveChanged()
	local save = Mine.save
	if not save then
		return
	end
	if fresh ~= not save.Taught then
		fresh = not save.Taught
		if fresh then
			level, enemy = 1, 0
		end
		panel:simplify(fresh)
		hints()
	end
	if not touched and not busy then
		-- What was fought with the last time.
		if Robots.byId[save.Robot] then
			chosen = Robots.byId[save.Robot]
			-- The server must hear of the one that is on the screen.
			People.robot = chosen.id
		end
		for i, each in Levels.list do
			if each.id == save.Level then
				level = i
			end
		end
		for i, each in Modes.list do
			if each.id == save.Mode then
				mode = i
			end
		end
		if Maps.known(save.Map) then
			map = save.Map
		end
		paint = Points.wearing(save, chosen.id)
	end
	present()
	against()
	refresh()
end

local function move(way: number)
	local index = table.find(Robots.list, chosen) or 1
	local nextOne = Robots.list[(index - 1 + way) % #Robots.list + 1]
	pick(nextOne.id)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = panel.cards[nextOne.id].button
	end
end

-- Up and down in the list of players.
local function changeRival(way: number)
	local rows = People.rows()
	local index = 0
	for i, row in rows do
		index = if row.player == rival then i else index
	end
	if #rows > 0 then
		index = if index == 0 then 1 else (index - 1 + way) % #rows + 1
		rival = rows[index].player
		Sounds.play(tick)
		look()
		panel.rivals:reach(index)
	end
end

local function changeEnemy(way: number)
	if view() == "players" then
		-- The list goes down, the enemies go up.
		changeRival(-way)
		return
	elseif busy or fresh or view() ~= "computer" or playing().id ~= "duel" then
		return
	end
	enemy = (enemy + way) % (#Robots.list + 1)
	Sounds.play(tick)
	against()
end

-- Everything that is about whom to fight.
function look()
	local now = view()
	local seats = People.lobby()
	local keys = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local call = "FIGHT!"
	if now == "players" then
		call = "OPEN A LOBBY"
		local rows = People.rows()
		local there = false
		for _, row in rows do
			there = there or row.player == rival
		end
		if not there then
			rival = if rows[1] then rows[1].player else nil
		end
		panel.rivals:show(rows, rival, if keys then "[E]" else "")
	elseif now == "lobby" then
		-- It stays like this when the player leaves the lobby.
		local what = playing()
		mode = table.find(Modes.list, what) or mode
		map = place()
		for i, each in Levels.list do
			if each.id == player:GetAttribute("MechGameLevel") then
				level = i
			end
		end
		panel.rivals:sit(
			seats,
			what,
			Levels.list[level],
			hosts(),
			if keys then "[E]" else "",
			if keys then "[Q]" else ""
		)
		if player:GetAttribute("MechReady") then
			local other: Player?
			for _, each in seats do
				if each ~= player and not each:GetAttribute("MechReady") then
					other = other or each
				end
			end
			call = `WAITING FOR {if other then string.upper(other.DisplayName) else "A PLAYER"}...`
		end
	end
	panel:turnTo(now, call)
	against()
	refresh()
end

local function choosePlayers(on: boolean)
	if busy or fresh or players == on or view() == "lobby" then
		return
	end
	players = on
	touched = true
	Sounds.play(tick)
	look()
	hints()
end

-- Asks the server for something about another player and says what is wrong with it. Yields.
local function ask(name: string, about: any?): boolean
	local ok, message = People.wish(name, about)
	if not ok and message and Helm.choosing then
		panel:say(message)
	end
	return ok
end

-- Another game, in the lobby for everybody in it. Yields.
local function choose(index: number)
	if busy or fresh or Modes.list[index] == playing() then
		return
	end
	touched = true
	Sounds.play(tick)
	if view() == "lobby" then
		ask("game", { Modes.list[index].id, Levels.list[level].id, place() })
		return
	end
	mode = index
	look()
	hints()
end

-- Another map, in the lobby for everybody in it. Yields.
local function chooseMap(id: string)
	if busy or fresh or id == place() then
		return
	end
	touched = true
	Sounds.play(tick)
	if view() == "lobby" then
		ask("game", { playing().id, Levels.list[level].id, id })
		return
	end
	map = id
	against()
	refresh()
end

local function nextMode()
	choose((table.find(Modes.list, playing()) or 1) % #Modes.list + 1)
end

local function nextMap()
	-- After the last one the random one again.
	local index = table.find(Maps.list, Maps.byId[place()]) or 0
	local new = Maps.list[index + 1]
	chooseMap(if new then new.id else Maps.RANDOM)
end

local function changeLevel(way: number)
	local now = view()
	if busy or fresh or not playing().levels or now == "players" then
		return
	end
	local new = (level - 1 + way) % #Levels.list + 1
	if now == "lobby" then
		if playing().id ~= "duel" then
			Sounds.play(tick)
			ask("game", { playing().id, Levels.list[new].id, place() })
		end
		return
	end
	touched = true
	level = new
	Sounds.play(tick)
	against()
end

local function humanoidOf(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- The controls ran just before this: whatever they wished, the character stays where it is.
local function hold()
	local humanoid = humanoidOf()
	if humanoid then
		player:Move(Vector3.zero)
		humanoid.Jump = false
	end
end

local context = Instance.new("InputContext")
-- Not "MechChoose": that is the RemoteFunction in the same place.
context.Name = "MechChooseInput"
context.Priority = PRIORITY
context.Sink = true
context.Enabled = false

local function action(name: string, keys: { Enum.KeyCode }, pressed: (() -> ())?)
	local new = Instance.new("InputAction")
	new.Name = name
	new.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = new
	end
	if pressed then
		new.Pressed:Connect(function()
			-- Not while the player writes in the chat.
			if not UserInputService:GetFocusedTextBox() then
				pressed()
			end
		end)
	end
	new.Parent = context
end
-- The right thumbstick turns the robot.
local stick = Instance.new("InputAction")
stick.Name = "TurnRobot"
stick.Type = Enum.InputActionType.Direction2D
local thumb = Instance.new("InputBinding")
thumb.KeyCode = Enum.KeyCode.Thumbstick2
thumb.Parent = stick
stick.Parent = context

local function close()
	if not Helm.choosing then
		return
	end
	Helm.choosing = false
	opening += 1
	busy = false
	cut()

	RunService:UnbindFromRenderStep("MechChooseHold")
	RunService:UnbindFromRenderStep("MechChooseView")
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	context.Enabled = false
	panel.gui.Enabled = false
	panel:hush()
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(panel.gui) then
		GuiService.SelectedObject = nil
	end
	if stage then
		stage:destroy()
		stage = nil
	end
	Light.hangar(false)
	shownId, shownReady = nil, false

	local old = before
	before = nil
	if old then
		GuiService.TouchControlsEnabled = old.touch
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, old.players)
		end)
		local camera = workspace.CurrentCamera
		camera.FieldOfView = old.fov
		-- In a mech Drive has already turned the camera to where it looks.
		if not Helm.model then
			camera.CFrame = old.frame
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end

-- What a press on a player in the list does.
local function press(row: People.Row)
	if busy or not row.wish or not Helm.choosing then
		return
	end
	touched, rival = true, row.player
	Sounds.play(picked)
	look()
	wear()
	if ask(row.wish, row.player.UserId) and row.wish == "watch" then
		close()
		Helm.watch:Fire()
	end
end

local function leaveLobby()
	Sounds.play(tick)
	players = true
	ask("quit")
end

local function fight()
	if busy or not Helm.choosing or not complete() or not mapBuilt(place()) then
		return
	end
	local now = view()
	if now ~= "computer" then
		touched = true
		Sounds.play(if now == "lobby" then go else picked)
		wear()
		if now == "players" then
			ask("open", { playing().id, Levels.list[level].id, place() })
		else
			ask("ready", player:GetAttribute("MechReady") ~= true)
		end
		return
	end
	busy = true
	touched = true
	Sounds.play(go)
	refresh()
	local mine = opening
	wear()
	local what = playing().id
	local foe = if what == "duel" then Robots.list[enemy] else nil
	local reached, ok, message = pcall(function()
		local remote = ReplicatedStorage:WaitForChild("MechChoose", 5) :: RemoteFunction?
		if not remote then
			return false, "The server is not ready yet."
		end
		return remote:InvokeServer(chosen.id, if foe then foe.id else nil, Levels.list[level].id, what, place())
	end)
	if mine ~= opening then
		return
	end
	if reached and ok then
		-- `draw` closes the screen as soon as the player sits in the robot.
		task.wait(PATIENCE)
		if mine == opening then
			close()
		end
		return
	end
	busy = false
	refresh()
	panel:say(if reached and type(message) == "string" then message else "That did not work. Try again.")
end

function hints()
	local input = UserInputService.PreferredInput
	panel:fingers(input == Enum.PreferredInput.Touch)
	if input == Enum.PreferredInput.Gamepad then
		local left, right = padKey(Enum.KeyCode.ButtonL1), padKey(Enum.KeyCode.ButtonR1)
		panel:hints(
			`[{padKey(Enum.KeyCode.ButtonX)}]`,
			`{left} / {right}  robot     Right stick  turn     {padKey(Enum.KeyCode.ButtonB)}  close`
		)
		panel.colors:hint(`[{padKey(Enum.KeyCode.ButtonY)}]`, `[{padKey(Enum.KeyCode.ButtonR2)}]`)
	elseif input == Enum.PreferredInput.KeyboardAndMouse then
		local now = view()
		local more = if fresh
			then ""
			elseif now == "computer" then (if playing().id == "duel" then "    W / S  enemy" else "")
				.. (if playing().levels then "    Q / E  level" else "")
				.. "    C  with players"
			elseif now == "players" then "    W / S  player    C  vs computer"
			else ""
		panel:hints("[Enter]", `A / D  robot{more}    X  close`)
		panel.colors:hint("[F]", "[R]")
	else
		panel:hints("", "Drag to turn the robot")
		panel.colors:hint("", "")
	end
	if input == Enum.PreferredInput.Gamepad and not GuiService.SelectedObject then
		GuiService.SelectedObject = panel.cards[chosen.id].button
	end
end

-- Turning by hand: a mouse button or a finger that went down on the free part of the screen.
local dragged: InputObject?
local last, lastAt = 0, 0

local function startDrag(input: InputObject)
	local kind = input.UserInputType
	if not dragged and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
		dragged, last, lastAt = input, input.Position.X, os.clock()
	end
end

local function drag(input: InputObject)
	local mouse = dragged and dragged.UserInputType == Enum.UserInputType.MouseButton1
	if not stage or not dragged then
		return
	end
	if input == dragged or (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local now = os.clock()
		stage:drag((input.Position.X - last) / workspace.CurrentCamera.ViewportSize.X * DRAG, now - lastAt)
		last, lastAt = input.Position.X, now
	end
end

local function endDrag(input: InputObject)
	local mouse = Enum.UserInputType.MouseButton1
	if dragged and (input == dragged or (dragged.UserInputType == mouse and input.UserInputType == mouse)) then
		dragged = nil
		if stage then
			stage:release()
		end
	end
end

-- Before the physics step: the robot moves.
local function animate(dt: number)
	if not stage then
		return
	end
	local ready = templates[chosen.id] ~= nil
	if (shownId ~= chosen.id or shownReady ~= ready) and os.clock() - changed > SETTLES then
		shownId, shownReady, shownPaint = chosen.id, ready, paint
		stage:show(Robots.painted(chosen.id, paint), paint, templates[chosen.id])
	elseif shownId == chosen.id and shownPaint ~= paint then
		shownPaint = paint
		stage:paint(Robots.painted(chosen.id, paint), paint)
	end
	local push = stick:GetState()
	if typeof(push) == "Vector2" and math.abs(push.X) > 0.15 then
		stage:drag(push.X * STICK * dt, dt)
		stage:release()
	end
	stage:step(dt)
end

-- Where the default camera would move.
local function draw()
	if Helm.model then
		close()
		return
	end
	if not stage then
		return
	end
	local camera = workspace.CurrentCamera
	-- A new character gives the camera back to the default scripts.
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local screen = camera.ViewportSize
	local free = panel:free(screen)
	camera.CFrame, camera.FieldOfView = stage:view(screen, free.X, free.Y)
	camera.Focus = PLACE
end

local function open()
	if Helm.choosing or Helm.model then
		return
	end
	Helm.choosing = true
	opening += 1
	cut()

	local camera = workspace.CurrentCamera
	before = {
		frame = camera.CFrame,
		-- Not the wide one of the cockpit: the driver may be on foot when this screen closes.
		fov = if Helm.cockpit and Helm.model then USUAL_VIEW else camera.FieldOfView,
		touch = GuiService.TouchControlsEnabled,
		players = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList),
	}
	GuiService.TouchControlsEnabled = false
	-- The list of players lies where our plate is.
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)

	Light.hangar(true)
	local new = Stage.new(workspace, PLACE)
	stage = new
	for id, template in templates do
		new:warm(Robots.byId[id], template)
	end
	for id in Models.arena do
		task.spawn(store, id)
	end
	-- Not in a paint that was only tried on.
	take(chosen.id)
	local save = Mine.save
	if save and save.Robot == chosen.id and Mine.canUnlock() then
		-- The one that can be unlocked now is what the player came for.
		paint = (Points.goal(save, chosen.id) :: Points.Goal).paint.id
		present()
	end
	changed = 0
	look()
	panel.gui.Enabled = true
	panel:arrange()
	context.Enabled = true
	hints()

	dragged = nil
	table.insert(connections, RunService.PreSimulation:Connect(animate))
	table.insert(connections, panel.area.InputBegan:Connect(startDrag))
	table.insert(connections, UserInputService.InputChanged:Connect(drag))
	table.insert(connections, UserInputService.InputEnded:Connect(endDrag))
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(hints))
	table.insert(
		connections,
		People.changed.Event:Connect(function()
			look()
			hints()
		end)
	)
	-- The score of the others and the seconds of a challenge.
	local mine = opening
	task.spawn(function()
		while mine == opening do
			task.wait(TICKS)
			if mine == opening and view() == "players" then
				look()
			end
		end
	end)
	RunService:BindToRenderStep("MechChooseHold", Enum.RenderPriority.Input.Value + 1, hold)
	RunService:BindToRenderStep("MechChooseView", Enum.RenderPriority.Camera.Value, draw)
end

panel = Panel.new({
	pick = pick,
	paint = try,
	unlock = unlock,
	enemy = function()
		changeEnemy(1)
	end,
	level = function()
		changeLevel(1)
	end,
	tab = choosePlayers,
	mode = function(id)
		choose(table.find(Modes.list, Modes.byId[id]) or 1)
	end,
	map = chooseMap,
	nextMode = nextMode,
	nextMap = nextMap,
	rival = press,
	leave = leaveLobby,
	fight = fight,
	close = close,
})
for id in templates do
	built(id)
end
Models.arrived.Event:Connect(built)
Models.arenaArrived.Event:Connect(function(id)
	task.spawn(store, id)
	against()
	refresh()
end)

local Key = Enum.KeyCode
action("Before", { Key.A, Key.Left, Key.ButtonL1 }, function()
	move(-1)
end)
action("Next", { Key.D, Key.Right, Key.ButtonR1 }, function()
	move(1)
end)
action("EnemyBefore", { Key.S, Key.Down }, function()
	changeEnemy(-1)
end)
action("EnemyNext", { Key.W, Key.Up }, function()
	changeEnemy(1)
end)
action("LevelBefore", { Key.Q }, function()
	changeLevel(-1)
end)
action("LevelNext", { Key.E }, function()
	if view() == "lobby" then
		leaveLobby()
	elseif view() == "players" then
		for _, row in People.rows() do
			if row.player == rival then
				press(row)
				return
			end
		end
	else
		changeLevel(1)
	end
end)
action("Tab", { Key.C, Key.ButtonL2 }, function()
	choosePlayers(not players)
end)
action("Game", { Key.M, Key.ButtonL3 }, nextMode)
action("Map", { Key.B, Key.ButtonR3 }, nextMap)
action("Paint", { Key.F, Key.ButtonY }, nextPaint)
action("Unlock", { Key.R, Key.ButtonR2 }, unlock)
action("Fight", { Key.Return, Key.KeypadEnter, Key.ButtonX }, fight)
action("Close", { Key.X, Key.Backspace, Key.ButtonB }, close)
-- Nothing happens on these; they must not reach the game behind the screen.
action("Nothing", { Key.Space, Key.T, Key.G })
context.Parent = ReplicatedStorage

local gui = player:WaitForChild("PlayerGui")
panel.gui.Parent = gui
curtain.Parent = gui

-- From inside a mech one gets out first.
Helm.choose.Event:Connect(function()
	if Helm.model then
		(ReplicatedStorage:WaitForChild("MechCommand") :: RemoteEvent):FireServer("Leave")
		local began = os.clock()
		while Helm.model and os.clock() - began < GETS_OUT do
			task.wait()
		end
	end
	open()
end)
Mine.changed.Event:Connect(saveChanged)
saveChanged();
(ReplicatedStorage:WaitForChild("MechNote") :: RemoteEvent).OnClientEvent:Connect(function(message: string)
	if Helm.choosing then
		panel:say(message)
	end
end)

local function back()
	local began = os.clock()
	while Helm.model and os.clock() - began < GETS_OUT do
		task.wait()
	end
	open()
end
-- After a game with players all are in their lobby.
local did = People.doing(player)
player:GetAttributeChangedSignal("MechDoing"):Connect(function()
	local fought = did == "duel"
	did = People.doing(player)
	if did == "lobby" and fought then
		back()
	end
end)
-- The waves or a cup against the computer have come to their end.
player:GetAttributeChangedSignal("MechBack"):Connect(back)
-- Between the fights of a cup its board is there (Cup), not this screen.
player:GetAttributeChangedSignal("MechCup"):Connect(function()
	if player:GetAttribute("MechCup") then
		close()
	end
end)

-- Once by itself, when nothing lies over the game any more.
while player.Presence ~= Enum.PlayerPresence.Connected do
	player:GetPropertyChangedSignal("Presence"):Wait()
end
open()
