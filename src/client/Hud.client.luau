--!strict
-- The health, the shield and the power of two mechs at the top of the screen while they fight, the countdown and the words of the round
-- in the middle; on a phone they are beside the buttons of Roblox, where nothing else fits. Whoever drives has the own mech on the left, and on the right the enemy that was under the crosshair last. All others
-- have a small bar below: friends on the left, enemies on the right.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Mech = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mech")
local Fight = require(Mech:WaitForChild("Fight"))
local Helm = require(Mech:WaitForChild("Helm"))
local Points = require(Mech:WaitForChild("Points"))
local Robots = require(Mech:WaitForChild("Robots"))
local Sounds = require(Mech:WaitForChild("Sounds"))
local TAG = (require(Mech) :: any).TAG

local Mine = require(script.Parent:WaitForChild("Mine"))

local INK, SNOW = Color3.fromRGB(13, 17, 34), Color3.fromRGB(240, 247, 255)
local GHOST, EMPTY = Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 70, 60)
local FROST, FIRE = Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 150, 60)
local WIDTH, MIDDLE = 300, 64
local PIP_STEP = 27
-- With touch: how much larger the names are written (everything is smaller there), and the air around the bars.
local LARGER, AIR = 1.2, 6
-- Seconds from the knockout until the winner is named.
local NAMED = 2.2
local GOLD = Color3.fromRGB(255, 208, 70)
-- The points of a fight: seconds after the winner is named, how long they count up, and how long they stay.
local GAIN_AFTER, GAIN_COUNTS, GAIN_STAYS = 0.5, 0.8, 5.5

local player = Players.LocalPlayer
local tick, unlocked = Sounds.around("Tick"), Sounds.around("Unlock")

local gui = Instance.new("ScreenGui")
gui.Name = "MechFightHud"
gui.ResetOnSpawn = false
gui.Enabled = false

local top = Instance.new("Frame")
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 6)
top.Size = UDim2.fromOffset(2 * WIDTH + MIDDLE, 84)
top.BackgroundTransparency = 1
top.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = top

local function text(parent: Instance, size: number, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	label.TextSize = size
	label.TextColor3 = SNOW
	label.TextXAlignment = align
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = math.max(size / 11, 2)
	stroke.Parent = label
	label.Parent = parent
	return label
end

local score = text(top, 24, Enum.TextXAlignment.Center)
score.AnchorPoint = Vector2.new(0.5, 0)
score.Position = UDim2.new(0.5, 0, 0, 20)
score.Size = UDim2.fromOffset(MIDDLE, 26)
-- Over the number of the wave.
local above = text(top, 12, Enum.TextXAlignment.Center)
above.AnchorPoint = Vector2.new(0.5, 0)
above.Position = UDim2.new(0.5, 0, 0, 6)
above.Size = UDim2.fromOffset(MIDDLE, 14)
above.Text = "WAVE"

local words = text(gui, 72, Enum.TextXAlignment.Center)
words.AnchorPoint = Vector2.one / 2
words.Position = UDim2.fromScale(0.5, 0.3)
words.Size = UDim2.new(0.8, 0, 0, 90)
-- Names of players can be long.
words.TextScaled = true
local most = Instance.new("UITextSizeConstraint")
most.MaxTextSize = 72
most.Parent = words
words.TextTransparency = 1
local wordsScale = Instance.new("UIScale")
wordsScale.Parent = words
local wordsLine = words:FindFirstChildOfClass("UIStroke") :: UIStroke
wordsLine.Transparency = 1

-- Over the big words: what this round or match is about.
local title = text(gui, 26, Enum.TextXAlignment.Center)
title.AnchorPoint = Vector2.new(0.5, 1)
title.Position = UDim2.new(0.5, 0, 0.3, -50)
title.Size = UDim2.new(0.9, 0, 0, 30)
title.Text = ""
-- Under the bars: a note of the server for some seconds.
local line = text(gui, 20, Enum.TextXAlignment.Center)
line.AnchorPoint = Vector2.new(0.5, 0)
line.Position = UDim2.new(0.5, 0, 0, 100)
line.Size = UDim2.new(0.9, 0, 0, 24)
line.TextWrapped = true
line.TextYAlignment = Enum.TextYAlignment.Top
line.Text = ""
local note, noteUntil = "", 0

-- Under the big words: what the fight gave, for what, and what comes next.
local gained = text(gui, 34, Enum.TextXAlignment.Center)
gained.TextColor3 = GOLD
local reasons = text(gui, 18, Enum.TextXAlignment.Center)
local goal = text(gui, 18, Enum.TextXAlignment.Center)
for i, label in { gained, reasons, goal } do
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0.3, ({ 44, 84, 108 })[i])
	label.Size = UDim2.new(0.9, 0, 0, if i == 1 then 38 else 22)
	label.Text = ""
end
local gainUntil = 0

type Side = {
	model: Instance?,
	name: TextLabel,
	bar: Frame,
	ghost: Frame,
	energy: Frame,
	-- One for each boost it can have, beside the energy.
	boosts: { Frame },
	-- The name of its power, bright when it is ready, over a bar that fills up; and what hits left on it.
	special: TextLabel,
	cooldown: Frame,
	state: TextLabel,
	-- What the bars show now, 0 to 1.
	health: number,
	late: number,
	wait: number,
	power: number,
}

-- `way` 1 is the left side, which empties towards the middle; -1 the right one.
local function side(way: number): Side
	local onLeft = way == 1
	local anchor = if onLeft then 0 else 1
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(anchor, 0)
	holder.Position = UDim2.fromScale(anchor, 0)
	holder.Size = UDim2.new(0, WIDTH, 1, 0)
	holder.Parent = top

	local name = text(holder, 16, if onLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
	name.Size = UDim2.new(1, 0, 0, 20)
	name.TextTruncate = Enum.TextTruncate.AtEnd

	local function box(y: number, height: number, inset: number): Frame
		local back = Instance.new("Frame")
		back.Position = UDim2.fromOffset(inset * anchor, y)
		back.Size = UDim2.new(1, -inset, 0, height)
		back.BackgroundColor3 = INK
		back.BackgroundTransparency = 0.25
		back.BorderSizePixel = 0
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 3
		stroke.Parent = back
		back.Parent = holder
		return back
	end
	local function fill(back: Frame, color: Color3): Frame
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(anchor, 0)
		bar.Position = UDim2.fromScale(anchor, 0)
		bar.Size = UDim2.fromScale(1, 1)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.Parent = back
		return bar
	end
	local special = text(holder, 14, if onLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
	special.Position = UDim2.fromOffset(0, 66)
	special.Size = UDim2.new(1, 0, 0, 16)
	local state = text(holder, 14, if onLeft then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left)
	state.Position = UDim2.fromOffset(0, 66)
	state.Size = UDim2.new(1, 0, 0, 16)
	local back = box(23, 18, 0)
	local ghost, bar = fill(back, GHOST), fill(back, SNOW)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 185))
	shine.Parent = bar
	local boosts = {}
	for i = 1, 3 do
		local pip = box(46, 6, 0)
		pip.AnchorPoint = Vector2.new(1 - anchor, 0)
		pip.Position = UDim2.new(1 - anchor, -way * (i - 1) * PIP_STEP, 0, 46)
		pip.Size = UDim2.fromOffset(PIP_STEP - 8, 6)
		boosts[i] = fill(pip, SNOW)
	end
	return {
		model = nil,
		name = name,
		bar = bar,
		ghost = ghost,
		energy = fill(box(46, 6, 90), SNOW),
		boosts = boosts,
		special = special,
		cooldown = fill(box(57, 4, 150), SNOW),
		state = state,
		health = 1,
		late = 1,
		wait = 0,
		power = 1,
	}
end
local left, right = side(1), side(-1)

-- A small bar for another mech, the first one of its side right below the big ones.
type Small = { box: Frame, name: TextLabel, bar: Frame, shown: number }
local SMALL_WIDTH, SMALL_STEP, SMALLS = 170, 26, 3
local function small(way: number, index: number): Small
	local anchor = if way == 1 then 0 else 1
	local holder = Instance.new("Frame")
	holder.Name = "Small"
	holder.AnchorPoint = Vector2.new(anchor, 0)
	holder.Position = UDim2.new(anchor, 0, 0, 90 + (index - 1) * SMALL_STEP)
	holder.Size = UDim2.fromOffset(SMALL_WIDTH, SMALL_STEP - 4)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = top
	local name = text(holder, 12, if way == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
	name.Size = UDim2.new(1, 0, 0, 13)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local back = Instance.new("Frame")
	back.Position, back.Size = UDim2.fromOffset(0, 14), UDim2.new(1, 0, 0, 6)
	back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel = INK, 0.25, 0
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = INK, 2
	stroke.Parent = back
	back.Parent = holder
	local bar = Instance.new("Frame")
	bar.AnchorPoint, bar.Position = Vector2.new(anchor, 0), UDim2.fromScale(anchor, 0)
	bar.Size, bar.BorderSizePixel = UDim2.fromScale(1, 1), 0
	bar.Parent = back
	return { box = holder, name = name, bar = bar, shown = 1 }
end
local friends: { Small }, enemies: { Small } = {}, {}
for i = 1, SMALLS do
	friends[i], enemies[i] = small(1, i), small(-1, i)
end

local function say(message: string, color: Color3, hold: number)
	words.Text, words.TextColor3 = message, color
	words.TextTransparency, wordsLine.Transparency = 0, 0
	wordsScale.Scale = 1.7
	TweenService:Create(wordsScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(hold, function()
		if words.Text == message then
			local fade = TweenInfo.new(0.4)
			TweenService:Create(words, fade, { TextTransparency = 1 }):Play()
			TweenService:Create(wordsLine, fade, { Transparency = 1 }):Play()
		end
	end)
end

local function number(model: Instance, name: string): number
	return (model:GetAttribute(name) :: number?) or 0
end

-- The mechs of the fight by their side of the arena, in the order they came.
local teams: { [number]: { Model } } = { [-1] = {}, [1] = {} }

-- The player in it, or else the robot.
local function nameOf(model: Instance): string
	return (model:GetAttribute("Who") :: string?) or string.upper(Robots.of(model).name)
end

local function show(place: Side, model: Instance)
	local robot = Robots.of(model)
	local level = ReplicatedStorage:GetAttribute("MechLevel")
	place.name.Text = nameOf(model) .. (if level and not model:GetAttribute("Driver") then `  -  {level}` else "")
	if place.model == model then
		return
	end
	place.model = model
	place.bar.BackgroundColor3 = robot.bar
	place.energy.BackgroundColor3 = SNOW
	place.special.Text = string.upper(robot.power.name)
	place.cooldown.BackgroundColor3 = robot.glow
	for i, pip in place.boosts do
		(pip.Parent :: Frame).Visible = i <= robot.boost.count
		pip.BackgroundColor3 = robot.bar
	end
	place.health, place.late, place.power = 1, 1, 1
end

local function standing(model: Instance?): boolean
	return model ~= nil and model:GetAttribute("Down") ~= true
end

-- The enemy for the big bar: the one that was aimed at last, or the first one that stands.
local function opponent(list: { Model }): Model?
	local target = Helm.target
	if target and standing(target) and table.find(list, target) then
		return target
	end
	local now = right.model :: Model?
	if now and standing(now) and table.find(list, now) then
		return now
	end
	for _, model in list do
		if standing(model) then
			return model
		end
	end
	return if now and table.find(list, now) then now else list[1]
end

local function fill(places: { Small }, list: { Model }, except: Model?, dt: number)
	local count = 0
	for _, model in list do
		local place = places[count + 1]
		if model ~= except and place then
			count += 1
			local health = Robots.left(model)
			place.box.Visible = true
			place.name.Text = nameOf(model)
			place.name.TextTransparency = if standing(model) then 0 else 0.5
			place.bar.BackgroundColor3 = Robots.of(model).bar
			place.shown += (health - place.shown) * (1 - math.exp(-dt * 12))
			place.bar.Size = UDim2.fromScale(place.shown, 1)
		end
	end
	for i = count + 1, #places do
		places[i].box.Visible, places[i].shown = false, 1
	end
end

-- Who gets which bar.
local function arrange(dt: number)
	local own: Model?
	local place = -1
	for each, list in teams do
		for _, model in list do
			if model:GetAttribute("Driver") == player.UserId then
				own, place = model, each
			end
		end
	end
	local mine, other = own or teams[place][1], opponent(teams[-place])
	if mine then
		show(left, mine)
	end
	if other then
		show(right, other)
	end
	fill(friends, teams[place], mine, dt)
	fill(enemies, teams[-place], other, dt)
end

-- "IVO WINS", "IVO & ANA WIN"
local function victory(list: { Model }): string
	local people, robots = {}, {}
	for _, model in list do
		local who = model:GetAttribute("Who") :: string?
		if who then
			table.insert(people, who)
		end
		table.insert(robots, string.upper(Robots.of(model).name))
	end
	local names = if #people > 0 then people else robots
	return `{table.concat(names, " & ")} {if #names > 1 then "WIN" else "WINS"}`
end

-- Where the bars are: in the middle under the bar of Roblox, or in it with touch.
local placedFor = ""
local function fit()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local screen = workspace.CurrentCamera.ViewportSize
	local free = GuiService.TopbarInset
	local now = `{touch} {screen} {free.Min} {free.Max}`
	if now == placedFor then
		return
	end
	placedFor = now
	local wide = 2 * WIDTH + MIDDLE
	local x, y = 0, 6
	if touch and free.Width > 0 then
		scale.Scale = math.min((free.Width - 2 * AIR) / wide, 1)
		local half = wide * scale.Scale / 2 + AIR
		-- In the middle of the screen if there is room for that.
		x = math.clamp(screen.X / 2, free.Min.X + half, math.max(free.Max.X - half, free.Min.X + half)) - screen.X / 2
		y = AIR / 2 - free.Height
	else
		scale.Scale = math.min(screen.X * 0.5 / wide, 1)
	end
	top.Position = UDim2.new(0.5, x, 0, y)
	line.Position = UDim2.new(0.5, 0, 0, if touch then 30 else 100)
	-- With touch it is on the round button, and here a small button would lie over it.
	left.special.Visible = not touch
	for i, friend in friends do
		-- With touch the small buttons are at the left: nearer to the middle.
		friend.box.Position = UDim2.fromOffset(if touch then WIDTH - SMALL_WIDTH else 0, 90 + (i - 1) * SMALL_STEP)
	end
	for _, each in { left, right } do
		each.name.TextSize = if touch then 16 * LARGER else 16
		each.special.TextSize = if touch then 14 * LARGER else 14
		each.state.TextSize = each.special.TextSize
	end
end

local function waves(): boolean
	return ReplicatedStorage:GetAttribute("MechGame") == "waves"
end

-- `model` was knocked out.
local function fallen(model: Model, own: number)
	for _, friend in teams[own] do
		if standing(friend) then
			say("K.O.", EMPTY, 0.7)
			return
		end
	end
	if waves() and own == 1 then
		-- The words about the wave come with `break`.
		return
	end
	say("K.O.", EMPTY, 1.6)
	task.delay(NAMED, function()
		if ReplicatedStorage:GetAttribute("MechFight") ~= "over" or not model.Parent then
			return
		elseif waves() then
			local survived = ((ReplicatedStorage:GetAttribute("MechWave") :: number?) or 1) - 1
			local best = if Mine.save then Mine.save.Waves else 0
			say("GAME OVER", EMPTY, 3)
			title.Text = if survived > 0
					and survived >= best
					and Helm.model
				then `Your best run: {survived} {if survived == 1 then "wave" else "waves"}!`
				elseif Helm.model and best > 0 then `Waves survived: {survived}     Your best: {best}`
				else `Waves survived: {survived}`
		else
			local winners = teams[-own]
			if winners[1] then
				say(victory(winners), Robots.of(winners[1]).bar, 2.6)
				title.Text = (ReplicatedStorage:GetAttribute("MechTitle") :: string?) or ""
			end
		end
	end)
end

local function follow(instance: Instance)
	local model = instance :: Model
	local own = model:GetAttribute("Side") :: number
	table.insert(teams[own], model)
	model:GetAttributeChangedSignal("Down"):Connect(function()
		if model:GetAttribute("Down") and model.Parent then
			fallen(model, own)
		end
	end)
end

local function forget(model: Instance)
	for _, list in teams do
		local at = table.find(list, model :: Model)
		if at then
			table.remove(list, at)
		end
	end
end

-- Between two waves.
local state = ReplicatedStorage:GetAttribute("MechFight")
ReplicatedStorage:GetAttributeChangedSignal("MechFight"):Connect(function()
	local before = state
	state = ReplicatedStorage:GetAttribute("MechFight")
	local wave = ReplicatedStorage:GetAttribute("MechWave")
	if state == "break" then
		say(`WAVE {wave} CLEAR`, GOLD, 2.2)
	elseif state == "on" and before == "break" and waves() then
		say(string.upper((ReplicatedStorage:GetAttribute("MechTitle") :: string?) or ""), SNOW, 1.2)
	end
end)

local function showGain(gain: Points.Gain)
	local save = Mine.save
	if gain.points == 0 or not save then
		return
	end
	local mine = os.clock() + GAIN_STAYS
	gainUntil = mine
	local parts = {}
	for _, one in gain.lines do
		table.insert(parts, `{one.text} +{one.points}`)
	end
	reasons.Text = table.concat(parts, "     ")
	-- What the robot of this fight can get next.
	local model = Helm.model
	local id = if model then model:GetAttribute("Robot") :: string else save.Robot
	local robot = Robots.byId[id]
	local aim = if robot then Points.goal(save, id) else nil
	goal.Text, goal.TextColor3 = "", SNOW
	local ready = false
	if aim then
		local name = `{aim.paint.name} for {robot.name}`
		-- It has just become possible, not three fights ago.
		ready = aim.missing == 0 and not aim.wins and save.Points - gain.points < (aim.paint.price or 0)
		if aim.missing == 0 then
			goal.Text, goal.TextColor3 = `New color ready: {name}. Unlock it where you choose robots.`, GOLD
		elseif aim.wins then
			goal.Text = `Hard wins to go: {aim.missing}. Then: {name}`
		else
			goal.Text = `{Points.amount(aim.missing)} to go: {name}`
		end
	end
	local steps = math.min(gain.points, 14)
	for i = 1, steps do
		if gainUntil ~= mine then
			return
		end
		gained.Text = `+{math.round(gain.points * i / steps)} POINTS`
		task.wait(GAIN_COUNTS / steps)
	end
	if ready and gui.Enabled then
		Sounds.play(unlocked)
	end
end

Mine.gained.Event:Connect(function(gain: Points.Gain)
	-- The state of the fight may come a moment later than this.
	task.wait(0.2)
	if ReplicatedStorage:GetAttribute("MechFight") == "over" then
		task.wait(NAMED + GAIN_AFTER)
	end
	showGain(gain)
end)

-- 3, 2, 1, FIGHT! by the clock of the server, so that everybody starts at the same moment.
local start, last = 0, 0
local function countDown(now: number)
	local new = (ReplicatedStorage:GetAttribute("MechStart") :: number?) or 0
	if new ~= start then
		start, last = new, math.huge
	end
	local seconds = math.max(math.ceil(start - now), 0)
	if seconds == last then
		return
	end
	last = seconds
	if seconds > 0 then
		say(tostring(seconds), SNOW, 0.6)
		title.Text = (ReplicatedStorage:GetAttribute("MechTitle") :: string?) or ""
		Sounds.play(tick)
	else
		title.Text = ""
		-- Not for whoever comes in the middle of a round.
		if now - start < 1.5 then
			say(if ReplicatedStorage:GetAttribute("MechFight") == "lesson" then "TRAINING" else "FIGHT!", SNOW, 1)
		end
	end
end

local function update(dt: number)
	gui.Enabled = state ~= nil and state ~= "off" and not Helm.choosing and not Helm.board
	if not gui.Enabled then
		return
	end
	arrange(dt)
	local now = workspace:GetServerTimeNow()
	if state ~= "over" then
		countDown(now)
	end
	-- Not in front of the crosshair, when the next fight starts early because somebody has left.
	local gains = os.clock() < gainUntil and (state ~= "on" or not Helm.model)
	gained.Visible, reasons.Visible, goal.Visible = gains, gains, gains
	local noted = os.clock() < noteUntil
	-- Both are written in the same place.
	title.Visible = not noted
	line.Text = if noted then note else ""
	fit()
	-- Between the small bars there is less room for the note.
	local narrow = friends[1].box.Visible or enemies[1].box.Visible
	line.Size = if narrow
		then UDim2.fromOffset((2 * WIDTH + MIDDLE - 2 * SMALL_WIDTH - 20) * scale.Scale, 72)
		else UDim2.new(0.9, 0, 0, 24)
	for _, place in { left, right } do
		local model = place.model
		if model then
			local health = Robots.left(model)
			if health < place.health then
				place.wait = 0.45
			end
			place.health = health
			-- What was lost stays for a moment, then runs after the bar.
			place.wait -= dt
			if place.late < health then
				place.late = math.min(place.late + dt * 1.2, health)
			elseif place.wait <= 0 then
				place.late = math.max(place.late - dt * 0.5, health)
			end
			place.bar.Size = UDim2.fromScale(math.min(health, place.late), 1)
			place.ghost.Size = UDim2.fromScale(place.late, 1)
			local energy = number(model, "Energy") / Fight.ENERGY
			place.power += (energy - place.power) * (1 - math.exp(-dt * 14))
			place.energy.Size = UDim2.fromScale(place.power, 1)
			place.energy.BackgroundColor3 = if energy * Fight.ENERGY <= Fight.ENERGY_LEAST then EMPTY else SNOW

			local robot = Robots.of(model)
			local boosts = if model == Helm.model
				then Helm.boosts
				else Fight.boosts(robot, number(model, "BoostFull"), now)
			for i, pip in place.boosts do
				local loaded = math.clamp(boosts - i + 1, 0, 1)
				pip.Size = UDim2.fromScale(loaded, 1)
				pip.BackgroundTransparency = if loaded > 0.999 then 0 else 0.55
			end
			local wait = math.max(number(model, "PowerAt") - now, 0)
			place.cooldown.Size = UDim2.fromScale(1 - math.min(wait / robot.power.cooldown, 1), 1)
			place.special.TextTransparency = if wait > 0 then 0.55 else 0
			place.special.TextColor3 = if wait > 0 then SNOW else robot.bar
			local message, color = "", SNOW
			if now < number(model, "FortressUntil") then
				message, color = "FORTRESS", robot.bar
			elseif now < number(model, "ChillUntil") then
				message, color = "FROZEN", FROST
			elseif model:GetAttribute("Burning") == true then
				message, color = "BURNING", FIRE
			end
			place.state.Text, place.state.TextColor3 = message, color
		end
	end
	above.Visible = waves()
	if above.Visible then
		score.Text = tostring(ReplicatedStorage:GetAttribute("MechWave") or 1)
	elseif left.model and right.model then
		score.Text = `{number(left.model, "Wins")} : {number(right.model, "Wins")}`
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(follow)
for _, model in CollectionService:GetTagged(TAG) do
	follow(model)
end
CollectionService:GetInstanceRemovedSignal(TAG):Connect(forget);
(ReplicatedStorage:WaitForChild("MechNote") :: RemoteEvent).OnClientEvent:Connect(function(message: string)
	note, noteUntil = message, os.clock() + 5
end)
RunService.PreRender:Connect(update)
gui.Parent = player:WaitForChild("PlayerGui")
