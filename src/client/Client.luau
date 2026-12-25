-- Interface, cameras, sound and character movement on each player's device.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Collection = game:GetService("CollectionService")
local PromptService = game:GetService("ProximityPromptService")

local me = Players.LocalPlayer
local folder = RS:WaitForChild("DoorGame")
local Config = require(folder:WaitForChild("Config"))
local Story = require(folder:WaitForChild("Story"))
local Voice = require(script.Parent:WaitForChild("Voice"))
local Act, Tell, State = folder:WaitForChild("Act"), folder:WaitForChild("Tell"), folder:WaitForChild("State")
local map = workspace:WaitForChild("Map")
local camera = workspace.CurrentCamera
for _, path in { "Kitchen.ListStation.GuestList", "Utility.FuseStation.Fuse", "Door.DoorStation.Peep", "Kitchen.PhoneStation.Phone", "Windows.Bedroom.Lock", "Switches.Hall.Switch", "Switches.Utility room.Switch", "LivingRoom.RadioStation.Radio", "Bedroom.DiaryStation.Diary", "Chores.piano1.Chore", "Depot.VanInside6.Gui.Time", "Depot.Zone6", "Lobby.Fixer.Role", "Lobby.dark.Gui.Title", "Security.CamStreet", "Door.PeepCam",
	"Security.CamPorch", "Security.CamGarden", "Security.CamSide" } do -- the house may still be arriving
	local at = map
	for part in string.gmatch(path, "[^.]+") do at = at:WaitForChild(part) end
end

task.spawn(function() -- load every face before it is needed at the door
	game:GetService("ContentProvider"):PreloadAsync(folder:WaitForChild("Cast"):GetDescendants())
end)

local hex = Color3.fromHex
-- One dark, one warm white and candle amber. Red only ever means danger or a mistake.
local INK, BONE, DIM, AMBER, BLOOD = hex("0b0606"), hex("efe4d2"), hex("ab9a88"), hex("ffb95e"), hex("d8433f")
local PEN, PENDIM, REDPEN = hex("2a1c17"), hex("6a5346"), hex("a51f1c")
local TYPE = Font.fromEnum(Enum.Font.SpecialElite) -- typewriter: titles, speech and choices
local HAND = Font.fromEnum(Enum.Font.PatrickHand) -- handwriting: anything on paper
local CODE = Font.fromEnum(Enum.Font.Code) -- the security cameras
local LINED, PAPER, VIGNETTE, HAZE, NOISE = "rbxassetid://814669845", "rbxassetid://4061980967", "rbxassetid://192776775", "rbxassetid://18720640102", "rbxassetid://150468255"

-- HELPERS ------------------------------------------------------------------
local function make(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function corner(x, r) make("UICorner", { CornerRadius = r or UDim.new(1, 0) }, x) end
local function pad(x, l, t, r, b)
	make("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t or l), PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t or l) }, x)
end
local function list(x, gap, dir, align)
	return make("UIListLayout", { Padding = UDim.new(0, gap), FillDirection = dir or Enum.FillDirection.Vertical,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder }, x)
end
local order = 0
-- Text in a box of a set size gets smaller until it fits, instead of spilling out
local function fits(t, size)
	local function shrink()
		if t.AbsoluteSize.X < 1 or t.AbsoluteSize.Y < 1 then return end
		t.TextSize = size
		while not t.TextFits and t.TextSize > 9 do t.TextSize -= 1 end
	end
	t:GetPropertyChangedSignal("Text"):Connect(shrink)
	t:GetPropertyChangedSignal("AbsoluteSize"):Connect(shrink)
	task.defer(shrink)
end
local function text(parent, str, size, font, color, props)
	order += 1
	local t = make("TextLabel", { Text = str, TextSize = size, FontFace = font or TYPE, TextColor3 = color or BONE, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = order }, parent)
	for k, v in props or {} do t[k] = v end
	if t.AutomaticSize == Enum.AutomaticSize.None then fits(t, size) end
	return t
end
local function shadow(t) make("UIStroke", { Color = Color3.new(), Thickness = 1.6, Transparency = 0.45 }, t) return t end
local function clear(parent, props)
	props.BackgroundTransparency = 1
	return make("Frame", props, parent)
end
-- A choice is plain text that warms up when you point at it.
local bases, hots = {}, {}
local function tint(b, color) bases[b] = color b.TextColor3 = color end
local function choice(parent, str, size, ts, color, hot, props)
	order += 1
	local b = make("TextButton", { Text = str, RichText = true, Size = size, TextSize = ts or 18, FontFace = TYPE, AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, TextWrapped = true, SelectionImageObject = make("Frame", { BackgroundTransparency = 1 }) }, parent)
	for k, v in props or {} do b[k] = v end
	local nudge = b.TextXAlignment == Enum.TextXAlignment.Left and make("UIPadding", {}, b)
	hots[b] = hot or AMBER
	tint(b, color or BONE)
	fits(b, ts or 18)
	local function warm(on)
		TweenService:Create(b, TweenInfo.new(0.12), { TextColor3 = on and hots[b] or bases[b] }):Play()
		if nudge then TweenService:Create(nudge, TweenInfo.new(0.12), { PaddingLeft = UDim.new(0, on and 7 or 0) }):Play() end
	end
	b.MouseEnter:Connect(function() warm(true) end)
	b.MouseLeave:Connect(function() warm(false) end)
	b.SelectionGained:Connect(function() warm(true) end)
	b.SelectionLost:Connect(function() warm(false) end)
	return b
end
-- Labels that show their key on a keyboard or gamepad
local hints = {}
local function keyed(b, str, key, padKey, color)
	hints[b] = { str, key, padKey, color or "ab9a88" }
	local i, k = UIS.PreferredInput, nil
	if i == Enum.PreferredInput.KeyboardAndMouse then k = key elseif i == Enum.PreferredInput.Gamepad then k = padKey end
	b.Text = k and string.format('<font color="#%s">%s</font>  %s', hints[b][4], k, str) or str
end
local function sheetOf(parent, image, size, turn)
	return make("ImageLabel", { Image = image, Size = size, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = image == LINED and hex("ecd9a0") or hex("cbbd8e"), BorderSizePixel = 0, Rotation = turn or 0 }, parent) -- plain paper until the picture arrives
end

-- SCREENS ------------------------------------------------------------------
local pg = me:WaitForChild("PlayerGui")
for _, t in { "PlayerList", "Backpack", "Health", "EmotesMenu" } do pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType[t], false) end) end
local fx = make("ScreenGui", { Name = "Effects", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 1 }, pg)
local gui = make("ScreenGui", { Name = "DoorGame", ResetOnSpawn = false, DisplayOrder = 2 }, pg)
local root = make("Frame", { BackgroundTransparency = 1 }, gui)
local scale = make("UIScale", {}, root)

for i, id in { LINED, PAPER, VIGNETTE, HAZE, NOISE } do make("ImageLabel", { Image = id, Size = UDim2.fromOffset(2, 2), Position = UDim2.fromOffset(i * 2, 0), BackgroundTransparency = 1, ImageTransparency = 0.9 }, fx) end -- fetched now, not when first needed
local grade = make("ColorCorrectionEffect", { Name = "ScreenGrade", Enabled = true }, camera)
local vignette = make("ImageLabel", { Image = VIGNETTE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.5 }, fx)
-- Peephole: a round hole in the dark, with the edge of the lens going soft
local mask = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Visible = false }, fx)
corner(mask)
make("UIStroke", { Color = hex("050202"), Thickness = 1600 }, mask)
corner(make("ImageLabel", { Image = VIGNETTE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.25 }, mask))
local rim = make("Frame", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }, mask)
corner(rim)
make("UIGradient", { Rotation = 60, Color = ColorSequence.new(hex("8a6a44"), hex("1c120c")) }, make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, rim))
local static = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("060807"), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ClipsDescendants = true }, fx)
local noise = make("ImageLabel", { Image = NOISE, Size = UDim2.fromScale(1.4, 1.4), BackgroundTransparency = 1, ImageTransparency = 0.88 }, static)
for i = 0, 90 do make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, i / 90), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.72, BorderSizePixel = 0 }, static) end
local danger = make("ImageLabel", { Image = HAZE, ImageColor3 = hex("7d0d12"), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, fx)
local black = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 }, fx)
local function blink(t)
	black.BackgroundTransparency = 0
	TweenService:Create(black, TweenInfo.new(t or 0.35), { BackgroundTransparency = 1 }):Play()
end
-- Eyelids: close, do something, open
local lids = {}
for i = 0, 1 do lids[i + 1] = make("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 8 }, fx) end
local function eyes(middle)
	for _, l in lids do TweenService:Create(l, TweenInfo.new(0.13, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(1, 0.51) }):Play() end
	task.delay(0.16, function()
		middle()
		task.wait(0.12)
		for _, l in lids do TweenService:Create(l, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.fromScale(1, 0) }):Play() end
	end)
end

-- HUD: the candles are your lives, the clock is your goal. Nothing else stays on screen.
local hud = clear(root, { Size = UDim2.fromScale(1, 1) })
local top = clear(hud, { Size = UDim2.fromOffset(240, 60), Position = UDim2.fromOffset(16, 8) })
local wax, flames = {}, {}
for i = 1, 3 do
	local x = 6 + (i - 1) * 19
	wax[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, 42), Size = UDim2.fromOffset(9, 24), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, top)
	corner(wax[i], UDim.new(0, 2))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("ffe3ae"), hex("9b8a72")) }, wax[i])
	flames[i] = clear(top, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, 18), Size = UDim2.fromOffset(8, 14) })
	for _, g in { { 30, 0.93 }, { 19, 0.86 } } do
		corner(make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(g[1], g[1]), BackgroundColor3 = AMBER, BackgroundTransparency = g[2], BorderSizePixel = 0 }, flames[i]))
	end
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, flames[i])
	corner(f)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("ff9a3c"), hex("fff2c4")) }, f)
end
local clock = shadow(text(top, "12:00 AM", 26, TYPE, BONE, { Position = UDim2.fromOffset(66, 18), Size = UDim2.fromOffset(150, 28), TextWrapped = false }))
local under = shadow(text(top, "", 15, TYPE, DIM, { Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(220, 22) }))

local hall = shadow(text(hud, "", 20, TYPE, AMBER, { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(330, 0), RichText = true, LineHeight = 1.1 }))
do -- a dark label behind it, so it reads over the signs
	hall.BackgroundColor3, hall.BackgroundTransparency = Color3.fromRGB(16, 11, 10), 0.25
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = hall
end
local jobs = shadow(text(hud, "", 15, TYPE, BONE, { Position = UDim2.fromOffset(18, 80), Size = UDim2.fromOffset(330, 0), RichText = true, LineHeight = 1.1 }))

local notes = sheetOf(hud, LINED, UDim2.fromOffset(196, 0), 1.2)
notes.AutomaticSize, notes.Visible = Enum.AutomaticSize.Y, false
pad(notes, 36, 12, 12, 14) list(notes, 3)

local caption = shadow(text(root, "", 19, TYPE, BONE, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(460, 0), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 20 }))
local torchButton = choice(hud, "", UDim2.fromOffset(120, 44), 16, DIM, AMBER, { AnchorPoint = Vector2.new(1, 1), TextXAlignment = Enum.TextXAlignment.Center })

local votes = clear(hud, { Size = UDim2.fromOffset(196, 74), Visible = false })
list(votes, 0)
local voteText = shadow(text(votes, "", 14, TYPE, DIM))
local voteRow = clear(votes, { Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 900 })
list(voteRow, 8, Enum.FillDirection.Horizontal)
local voteIn = choice(voteRow, "", UDim2.fromOffset(90, 40), 17)
local voteOut = choice(voteRow, "", UDim2.fromOffset(98, 40), 17)
shadow(voteIn) shadow(voteOut)

local panels = {}
local function panel(name) local f = clear(root, { Size = UDim2.fromScale(1, 1), Visible = false }) panels[name] = f return f end
-- Darkness that spills in from the left, behind the title and the results
local function shade(parent)
	local f = make("Frame", { Size = UDim2.new(1, 900, 1, 400), Position = UDim2.fromOffset(-450, -200), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = -1 }, parent)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.26, 0.08), NumberSequenceKeypoint.new(0.4, 0.45), NumberSequenceKeypoint.new(0.52, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end

-- Lobby: the title over a slow shot of the house
local extras
local lobby = panel("lobby")
shade(lobby)
local lbox = clear(lobby, { Size = UDim2.new(0, 430, 1, 0), Position = UDim2.fromOffset(28, 0) })
list(lbox, 0).VerticalAlignment = Enum.VerticalAlignment.Center
text(lbox, "Don't Answer\nthe Door", 58, TYPE, BONE, { LineHeight = 0.95 })
local levelText = text(lbox, "", 18, TYPE, AMBER)
clear(lbox, { Size = UDim2.new(1, 0, 0, 10), LayoutOrder = order + 1 })
order += 1
clear(lbox, { Size = UDim2.new(1, 0, 0, 6), LayoutOrder = order + 1 })
order += 1
local start = choice(lbox, "Play", UDim2.new(1, 0, 0, 54), 34, AMBER, BONE)
local entered = false -- past the title screen
choice(lbox, "How to play", UDim2.new(1, 0, 0, 44), 22, BONE, AMBER).Activated:Connect(function() extras.how.start(false) end)
shadow(text(lobby, "Every liar gets one thing wrong. Check their story, their name and their face before you open the door. Keep one candle lit until 6 AM. How you keep the house decides how it ends.", 15, TYPE, DIM,
	{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -18), Size = UDim2.fromOffset(300, 0), TextXAlignment = Enum.TextXAlignment.Right }))
local softer = false
local soft = shadow(choice(lobby, "Softer scares: off", UDim2.fromOffset(190, 40), 15, DIM, AMBER, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 6), TextXAlignment = Enum.TextXAlignment.Right }))

-- Door: notes on the left, the visitor in the middle, what they say and what you do on the right
local door = panel("door")
local side = clear(door, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0, 200, 1, -12) })
list(side, 0).VerticalAlignment = Enum.VerticalAlignment.Center
local said = text(side, "", 18, TYPE, BONE, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 104), TextYAlignment = Enum.TextYAlignment.Bottom })
local function rule(parent)
	order += 1
	local h = clear(parent, { Size = UDim2.new(1, 0, 0, 17), LayoutOrder = order })
	make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = DIM, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, h)
end
rule(side)
local bWho = choice(side, "", UDim2.new(1, 0, 0, 38))
local bStory = choice(side, "", UDim2.new(1, 0, 0, 38))
local bWhat = choice(side, "", UDim2.new(1, 0, 0, 38))
local bLook = choice(side, "", UDim2.new(1, 0, 0, 38))
rule(side)
local bOut = choice(side, "Turn them away", UDim2.new(1, 0, 0, 44), 20)
local bIn = choice(side, "Hold to let in", UDim2.new(1, 0, 0, 44), 20, AMBER, BONE)
local fill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = AMBER, BorderSizePixel = 0 }, bIn)
local bLeave = choice(door, "", UDim2.fromOffset(130, 44), 16, DIM, AMBER, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -8) })

-- Cameras: an old security monitor
local GREEN = hex("b9e3c4")
local cams = panel("cameras")
local camName = shadow(text(cams, "", 20, CODE, GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 10), Size = UDim2.fromOffset(300, 24), TextXAlignment = Enum.TextXAlignment.Right }))
local camTime = shadow(text(cams, "", 16, CODE, GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 34), Size = UDim2.fromOffset(300, 20), TextXAlignment = Enum.TextXAlignment.Right }))
local camInfo = shadow(text(cams, "", 18, CODE, GREEN, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -62), Size = UDim2.fromOffset(420, 22), TextXAlignment = Enum.TextXAlignment.Center }))
local camBar = clear(cams, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -24, 0, 46) })
list(camBar, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)
local FEEDS = { "Porch", "Street", "Garden", "Side" }
local feed, feedSince, feedSent = "Porch", 0, false
local feedButtons = {}
local function camButton(w) return shadow(choice(camBar, "", UDim2.fromOffset(w, 46), 18, DIM, GREEN, { FontFace = CODE, TextXAlignment = Enum.TextXAlignment.Center })) end
for _, n in FEEDS do feedButtons[n] = camButton(106) end
local camLeave = camButton(130)

-- Guest list: a typed sheet with everyone's photo
local listP = panel("list")
local paper = sheetOf(listP, PAPER, UDim2.fromOffset(750, 384), -0.6)
paper.AnchorPoint, paper.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
pad(paper, 26, 18, 22, 14)
text(paper, "Expected tonight", 26, TYPE, PEN, { Size = UDim2.fromOffset(330, 30) })
local rowsLeft = clear(paper, { Size = UDim2.fromOffset(350, 240), Position = UDim2.fromOffset(0, 42) })
local rowsRight = clear(paper, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 330, 1, 0) })
list(rowsLeft, 0) list(rowsRight, 4)
local listClose = choice(paper, "", UDim2.fromOffset(200, 44), 18, PEN, REDPEN, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) })
-- A sepia photograph of one of the regulars
local function photo(parent, who)
	local f = make("Frame", { Size = UDim2.fromOffset(41, 52), BackgroundColor3 = hex("e9dcc0"), BorderSizePixel = 0, Rotation = who:byte() % 2 == 0 and 1.5 or -1.5 }, parent)
	make("UIStroke", { Color = PENDIM, Thickness = 1, Transparency = 0.5 }, f)
	local v = make("ViewportFrame", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = hex("8d7a60"), BorderSizePixel = 0,
		Ambient = hex("b9a688"), LightColor = hex("ffe9c4"), LightDirection = Vector3.new(-1, -1, 1), ImageColor3 = hex("f3dcb4") }, f)
	local source = folder:WaitForChild("Looks"):FindFirstChild(who .. "1" .. Config.People[who].items[1])
	if not source then return end
	local m = source:Clone()
	m.Parent = v
	local head
	for _, d in m:GetChildren() do if d.Name == "Head" then head = d end end
	local at = head and head.Position or m:GetPivot().Position
	local front = m:GetPivot().LookVector
	v.CurrentCamera = make("Camera", { FieldOfView = 34, CFrame = CFrame.lookAt(at + front * 4.2 + Vector3.new(0, 0.1, 0), at - Vector3.new(0, 0.25, 0)) }, v)
end

-- Phone: a page of the address book
local phoneP = panel("phone")
local pbox = sheetOf(phoneP, LINED, UDim2.fromOffset(400, 352), -1)
pbox.AnchorPoint, pbox.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
pad(pbox, 72, 18, 20, 10) list(pbox, 0)
text(pbox, "Call who? Are they at home?", 26, HAND, PEN)
local phoneSays = text(pbox, "", 18, HAND, REDPEN, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, 72), TextYAlignment = Enum.TextYAlignment.Center })
local firstCall, callRow
for i, id in { "vale", "pip", "reed", "sam", "nell", "moss" } do
	if i % 2 == 1 then order += 1 callRow = clear(pbox, { Size = UDim2.new(1, 0, 0, 44), LayoutOrder = order }) list(callRow, 8, Enum.FillDirection.Horizontal) end
	local b = choice(callRow, (Config.People[id].name:gsub(" the .*", "")), UDim2.new(0.5, -4, 1, 0), 24, PEN, REDPEN, { FontFace = HAND })
	firstCall = firstCall or b
	b.Activated:Connect(function() Act:FireServer("call", id) end)
end
local phoneClose = choice(pbox, "", UDim2.new(1, 0, 0, 42), 18, PENDIM, REDPEN)

-- Diary pages, and what the radio says
local paperP = panel("paper")
local sheet = sheetOf(paperP, LINED, UDim2.fromOffset(440, 0), 0.8)
sheet.AnchorPoint, sheet.Position, sheet.AutomaticSize = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Enum.AutomaticSize.Y
pad(sheet, 78, 24, 26, 12) list(sheet, 10)
local sheetTitle = text(sheet, "", 28, HAND, REDPEN)
local sheetText = text(sheet, "", 23, HAND, PEN)
local function fitSheet() -- a long page is written smaller, so it never runs off the screen
	sheetText.TextSize = 23
	while sheet.AbsoluteSize.Y > root.AbsoluteSize.Y - 16 and sheetText.TextSize > 13 do sheetText.TextSize -= 1 task.wait() end
end
sheetText:GetPropertyChangedSignal("Text"):Connect(function() task.defer(fitSheet) end)
local sheetClose = choice(sheet, "", UDim2.new(1, 0, 0, 44), 18, PENDIM, REDPEN)

-- Story scenes
local sceneP = panel("scene")
local barGui = make("ScreenGui", { Name = "SceneBars", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = -1, Enabled = false }, pg)
for i = 0, 1 do make("Frame", { Size = UDim2.fromScale(1, 0.14), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, barGui) end
local sceneTitle = shadow(text(sceneP, "", 44, TYPE, BONE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), TextXAlignment = Enum.TextXAlignment.Center }))
local sceneText = shadow(text(sceneP, "", 20, TYPE, BONE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(580, 0), TextXAlignment = Enum.TextXAlignment.Center }))
local skip = choice(sceneP, "Skip", UDim2.fromOffset(90, 44), 18, DIM, AMBER, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.935, 0), TextXAlignment = Enum.TextXAlignment.Right })

-- Hiding
local hideP = panel("hide")
local hideOut = shadow(choice(hideP, "", UDim2.fromOffset(200, 50), 20, BONE, AMBER, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), TextXAlignment = Enum.TextXAlignment.Center }))

-- Results
local results = panel("results")
shade(results)
local rbox = clear(results, { Size = UDim2.new(0, 500, 1, -24), Position = UDim2.fromOffset(28, 12) })
list(rbox, 6)
local rTitle = text(rbox, "", 38, TYPE)
local rSub = text(rbox, "", 16, TYPE, DIM)
local rRows = make("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = DIM,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), LayoutOrder = 900 }, rbox)
list(rRows, 2)
make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, rRows) -- the list takes whatever room is left, so the button always shows
local again = choice(rbox, "Play again", UDim2.new(1, 0, 0, 50), 28, AMBER, BONE)
again.LayoutOrder = 901
again.Activated:Connect(function() Act:FireServer("ready") again.Text = "Waiting for the others" end)
do
	local home = choice(rbox, "Back to the depot", UDim2.new(1, 0, 0, 40), 18, DIM, AMBER)
	home.LayoutOrder = 902
	home.Activated:Connect(function() Act:FireServer("leave") end)
end

local function fit()
	local v = gui.AbsoluteSize
	local s = math.clamp(math.min(v.X / 760, v.Y / 400), 0.6, 1.6)
	scale.Scale = s
	root.Size = UDim2.fromOffset(v.X / s, v.Y / s)
	local free = v.X / s / 2 - fx.AbsoluteSize.Y * 0.47 / s - 26 -- the dark either side of the peephole
	side.Size = UDim2.new(0, math.clamp(free, 164, 260), 1, -12)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fx:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

-- Free the mouse in first person while a panel is open
make("TextButton", { Modal = true, Text = "", BackgroundTransparency = 1, Size = UDim2.new() }, lobby)
for _, p in { door, cams, listP, phoneP, paperP, sceneP, hideP, results } do make("TextButton", { Modal = true, Text = "", BackgroundTransparency = 1, Size = UDim2.new() }, p) end

-- Swallows walking input while a panel is open
local block = make("InputContext", { Name = "BlockMovement", Priority = 3000, Sink = true, Enabled = false }, folder)
for _, k in { "W", "A", "S", "D", "Up", "Down", "Left", "Right", "Space" } do
	make("InputBinding", { KeyCode = Enum.KeyCode[k] }, make("InputAction", { Name = k, Type = Enum.InputActionType.Bool }, block))
end
make("InputBinding", { KeyCode = Enum.KeyCode.Thumbstick1 }, make("InputAction", { Name = "Stick", Type = Enum.InputActionType.Direction2D }, block))

-- PANELS -------------------------------------------------------------------
local open, hideView = nil, nil
local marks, relabel, guide
local FIRST = { lobby = start, door = bWho, cameras = feedButtons.Porch, list = listClose, phone = firstCall, paper = sheetClose, scene = skip, hide = hideOut, results = again }
local function show(name)
	if open == name then return end
	open = name
	Voice.hush("page") -- a page stops reading itself out once it's put down
	for n, p in panels do p.Visible = n == name end
	mask.Visible, static.Visible = name == "door", name == "cameras"
	vignette.Visible = name ~= "door"
	grade.Saturation, grade.Contrast, grade.TintColor = name == "cameras" and -0.9 or -0.08, name == "cameras" and 0.25 or 0.04, name == "cameras" and hex("b6e8c4") or Color3.new(1, 1, 1)
	PromptService.Enabled = name == nil
	barGui.Enabled = name == "scene"
	block.Enabled, GuiService.TouchControlsEnabled = name ~= nil, name == nil
	local scripted = name == "how" or name == "door" or name == "cameras" or name == "hide" or name == "lobby" or name == "results" or name == "cups"
	camera.CameraType = scripted and Enum.CameraType.Scriptable or Enum.CameraType.Custom
	if not scripted then
		camera.FieldOfView = 70
		local h = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if h then camera.CameraSubject = h end
	end
	torchButton.Visible = name == nil
	local spot = name == "door" and { 0.5, 0, 0, 36 } or (name == "list" or name == "phone" or name == "paper") and { 0.5, 0, 0, 4 } or name == "cameras" and { 0.5, 0, 1, -92 } or { 0.5, 0, 1, -64 }
	caption.AnchorPoint, caption.Position = Vector2.new(0.5, spot[3]), UDim2.new(unpack(spot))
	caption.BackgroundTransparency = (name == "list" or name == "phone" or name == "paper" or name == "shop" or name == "quiz") and 0.08 or 1 -- on its own dark strip over a page
	local bare = name == "how" or name == "shop" or name == "quiz" or name == "cups" or name == "scene" or name == "lobby" or name == "results" or name == "list" or name == "phone" or name == "paper"
	top.Visible, notes.Visible = not bare and State:GetAttribute("Phase") ~= "Lobby", not bare and notes:GetAttribute("Any") == true
	local left = name == "door" or name == "cameras" -- beside the peephole; out of the way while walking
	notes.AnchorPoint, notes.Position = Vector2.new(left and 0 or 1, 0), left and UDim2.fromOffset(14, 84) or UDim2.new(1, -14, 0, 12)
	votes.AnchorPoint, votes.Position = Vector2.new(0, left and 1 or 0), left and UDim2.new(0, 18, 1, -52) or UDim2.fromOffset(18, 186)
	jobs.Visible = name == nil
	hud.Visible = not bare
	if bare and name ~= "shop" and name ~= "quiz" and name ~= "cups" then caption.Visible = false end -- an old line never covers a page you've just opened
	if marks then marks() end
	if relabel then relabel() end
	GuiService.SelectedObject = name and UIS.PreferredInput == Enum.PreferredInput.Gamepad and FIRST[name] or nil
end
local function setFeed(n)
	feed, feedSince, feedSent = n, os.clock(), false
	camName.Text = "CAM " .. table.find(FEEDS, n) .. "  " .. n:upper()
	for k, b in feedButtons do tint(b, k == n and GREEN or DIM) end
	blink(0.25)
end
local function leave()
	if open == "hide" then Act:FireServer("unhide") show(nil)
	elseif open == "how" then show(not entered and "lobby" or nil)
	elseif open == "door" or open == "cameras" or open == "list" or open == "phone" or open == "paper" or open == "shop" or open == "quiz" or open == "cups" then show(nil) end
end
sheetClose.Activated:Connect(leave)
phoneClose.Activated:Connect(leave)
for n, b in feedButtons do b.Activated:Connect(function() setFeed(n) end) end
camLeave.Activated:Connect(leave)
listClose.Activated:Connect(leave)
hideOut.Activated:Connect(leave)
bLeave.Activated:Connect(leave)
bWho.Activated:Connect(function() Act:FireServer("ask", 1) end)
bWhat.Activated:Connect(function() Act:FireServer("ask", 2) end)
bStory.Activated:Connect(function() Act:FireServer("ask", 3) end)
bOut.Activated:Connect(function() Act:FireServer("out") end)
local function look() eyes(function() Act:FireServer("look") end) end
bLook.Activated:Connect(look)
local holding
bIn.MouseButton1Down:Connect(function() holding = os.clock() end)
bIn.SelectionLost:Connect(function() holding = nil end)
bIn.MouseLeave:Connect(function() holding = nil end)
bIn.MouseButton1Up:Connect(function() holding = nil end)

-- SOUND --------------------------------------------------------------------
local out = make("AudioDeviceOutput", { Name = "GameOut" }, folder)
local tracks = {}
for name, id in Config.Sounds do
	local p = make("AudioPlayer", { Name = name, Asset = id, Volume = 0.6 }, folder)
	make("Wire", { SourceInstance = p, TargetInstance = out }, p)
	tracks[name] = p
end
tracks.Ambience.Looping, tracks.Ambience.Volume = true, 0.35
tracks.Heartbeat.Looping, tracks.Birds.Volume = true, 0.4
tracks.Ambience:Play()
local function setSoft(on)
	if softer == on then return end
	softer = on
	soft.Text = "Softer scares: " .. (softer and "on" or "off")
	tracks.Sting.Volume, tracks.Heartbeat.Volume = softer and 0.1 or 0.6, softer and 0.2 or 0.6
end
soft.Activated:Connect(function() setSoft(not softer) Act:FireServer("soft", softer) end)
me:GetAttributeChangedSignal("Soft"):Connect(function() setSoft(me:GetAttribute("Soft") == true) end) -- it comes along in the van
local function play(name) local t = tracks[name] if t then t.TimePosition = 0 t:Play() end end

-- The front door opens and shuts on everyone's screen. While it's open, something unseen keeps the players in.
local doorParts, doorAngle = nil, make("NumberValue", {}, nil)
local doorStop = make("Part", { Name = "DoorStop", Size = Vector3.new(4.6, 8.8, 0.45), CFrame = CFrame.new(0, 5.4, -22), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, workspace)
local HINGE = CFrame.new(-2.3, 5.4, -22)
doorAngle.Changed:Connect(function(a)
	for p, cf in doorParts or {} do p.CFrame = HINGE * CFrame.Angles(0, math.rad(a), 0) * HINGE:Inverse() * cf end
end)
local doorOpen = false
local function door(on)
	if on == doorOpen then return end
	doorOpen = on
	if not doorParts then
		doorParts = {}
		for _, p in map.Door:GetChildren() do if p.Transparency == 0 then doorParts[p] = p.CFrame end end
	end
	doorStop.CanCollide = true
	local t = TweenService:Create(doorAngle, on and TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) or TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = on and 82 or 0 })
	t:Play()
	if on then play("Creak") end
	t.Completed:Once(function(how) if how == Enum.PlaybackState.Completed and not doorOpen and not on then doorStop.CanCollide = false play("Slam") end end)
end
local function swing() door(true) task.wait(2.6) if State:GetAttribute("Door") ~= true then door(false) end end
State:GetAttributeChangedSignal("Door"):Connect(function() door(State:GetAttribute("Door") == true) end)

-- FLASHLIGHT AND KEYS ------------------------------------------------------
local torchPart = make("Part", { Name = "Torch", Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false }, workspace)
local torch = make("SpotLight", { Range = 50, Angle = 70, Brightness = 2.6, Color = Color3.fromRGB(255, 240, 214), Shadows = true, Enabled = false }, torchPart)
local Hands = require(script.Parent:WaitForChild("Hands"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Endings = require(script.Parent:WaitForChild("Endings"))
torch:GetPropertyChangedSignal("Enabled"):Connect(function() Act:FireServer("torch", torch.Enabled) end) -- so the others see it too
local function toggleTorch() if open == nil then torch.Enabled = not torch.Enabled end end
local ctx = make("InputContext", { Name = "NightContext", Priority = 2000 }, folder)
local function action(name, key, pad_, touch, fn)
	local a = make("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, ctx)
	make("InputBinding", { KeyCode = key }, a)
	make("InputBinding", { KeyCode = pad_ }, a)
	if touch then make("InputBinding", { UIButton = touch }, a) end
	a.Pressed:Connect(fn)
end
action("Flashlight", Enum.KeyCode.F, Enum.KeyCode.ButtonY, torchButton, toggleTorch)
local function vote(v) if votes.Visible then Act:FireServer("vote", v) end end
voteIn.Activated:Connect(function() vote("in") end)
voteOut.Activated:Connect(function() vote("out") end)
-- Number keys pick a question at the door, a feed at the desk, and vote everywhere else
for i, k in { "One", "Two", "Three", "Four" } do
	action("Pick" .. i, Enum.KeyCode[k], ({ Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight })[i], nil, function()
		if open == "cameras" then setFeed(FEEDS[i])
		elseif open == "door" then if i == 4 then look() else Act:FireServer("ask", ({ 1, 3, 2 })[i]) end
		elseif open == nil and i <= 2 then vote(i == 1 and "in" or "out") end
	end)
end
action("Leave", Enum.KeyCode.Q, Enum.KeyCode.ButtonB, nil, leave)
local ASKS = { "Who are you?", "Who's next?", "Where were you?" }
local asks = ASKS
local function labels()
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	keyed(torchButton, touch and "Light" or "Flashlight", "F", "Y")
	torchButton.BackgroundTransparency, torchButton.BackgroundColor3 = touch and 0.45 or 1, Color3.new()
	torchButton.Size, torchButton.Position = touch and UDim2.fromOffset(62, 62) or UDim2.fromOffset(130, 40), touch and UDim2.new(1, -20, 0.72, 0) or UDim2.new(1, -8, 1, -6) -- clear of the jump button
	keyed(phoneClose, "Hang up", "Q", "B", "6a5346")
	keyed(sheetClose, sheet:GetAttribute("Radio") and "Stop listening" or "Close the diary", "Q", "B", sheet:GetAttribute("Radio") and "ab9a88" or "6a5346")
	keyed(listClose, "Put it back", "Q", "B", "6a5346")
	keyed(bLeave, "Step back", "Q", "B")
	keyed(camLeave, "Leave", "Q", "B")
	keyed(hideOut, "Come out", "Q", "B")
	keyed(bWho, asks[1], "1") keyed(bStory, asks[3], "2") keyed(bWhat, asks[2], "3") keyed(bLook, "Look again", "4")
	for i, n in FEEDS do keyed(feedButtons[n], n, tostring(i)) end
	if extras then extras.labels(touch) end
	local free = open == nil
	keyed(voteIn, "Let in", free and "1", free and "&lt;") keyed(voteOut, "Refuse", free and "2", free and "&gt;")
end
corner(torchButton)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(labels)
relabel = labels
labels()

-- Signs that point at whatever needs someone right now
local signs = {}
local function sign(key, part, str, urgent)
	local b = make("BillboardGui", { Name = key, Adornee = part, Size = UDim2.fromOffset(170, 44), AlwaysOnTop = true, Enabled = false, ResetOnSpawn = false, StudsOffsetWorldSpace = Vector3.new(0, 1.9, 0) }, pg)
	shadow(text(b, str, 17, TYPE, urgent and BLOOD or AMBER, { Size = UDim2.fromScale(1, 0), TextXAlignment = Enum.TextXAlignment.Center }))
	make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = urgent and BLOOD or AMBER, BorderSizePixel = 0 }, b)
	signs[key] = b
end
sign("Door", map.Door.DoorStation, "Someone's here")
sign("Fuse", map.Utility.FuseStation, "Fuse box")
for _, w in map.Windows:GetChildren() do if w:FindFirstChild("Lock") then sign(w.Name, w, "Lock this window", true) end end
for _, w in map.Switches:GetChildren() do if w:FindFirstChild("Switch") then sign("Lit" .. w.Name, w, "Switch this off", true) end end
function marks()
	local s, free = State:GetAttributes(), open == nil and not State:GetAttribute("Hunt") and not me:GetAttribute("Ghost")
	for k, b in signs do b.Enabled = free and (k == "Door" and s.Visitor == true or k == "Fuse" and s.Power == false and s.Phase == "Night" or k == s.Window or s.Event == "lights" and k:sub(1, 3) == "Lit" and (s.Lit or ""):find(k:sub(4), 1, true) ~= nil) or false end
end

-- Prompts: a key, an action, and a line that fills while you hold
local function restyle(p) if p:IsA("ProximityPrompt") then p.Style = Enum.ProximityPromptStyle.Custom end end
for _, d in map:GetDescendants() do restyle(d) end
map.DescendantAdded:Connect(restyle)
PromptService.PromptShown:Connect(function(p, input)
	if p.Style ~= Enum.ProximityPromptStyle.Custom then return end
	local b = make("BillboardGui", { Name = "Prompt", Adornee = p.Parent, Size = UDim2.fromOffset(230, 62), AlwaysOnTop = true, Active = true, ResetOnSpawn = false }, pg)
	local hit = make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, b)
	local row = clear(hit, { Size = UDim2.new(1, 0, 0, 40) })
	local flow = list(row, 10, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)
	flow.VerticalAlignment = Enum.VerticalAlignment.Center
	local key = make("TextLabel", { Size = UDim2.fromOffset(30, 30), BackgroundColor3 = INK, BackgroundTransparency = 0.35, TextColor3 = BONE, FontFace = TYPE, TextSize = 18,
		Text = input == Enum.ProximityPromptInputType.Touch and "" or input == Enum.ProximityPromptInputType.Gamepad and "X" or p.KeyboardKeyCode.Name }, row)
	corner(key)
	make("UIStroke", { Color = BONE, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, key)
	if input == Enum.ProximityPromptInputType.Touch then
		local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = BONE, BorderSizePixel = 0 }, key)
		corner(dot)
	end
	shadow(text(row, p.ActionText, 19, TYPE, BONE, { AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), TextWrapped = false }))
	local line = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = AMBER, BorderSizePixel = 0 }, hit)
	local went
	local began = p.PromptButtonHoldBegan:Connect(function()
		went = TweenService:Create(line, TweenInfo.new(p.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(170, 3) })
		went:Play()
	end)
	local ended = p.PromptButtonHoldEnded:Connect(function() if went then went:Cancel() end line.Size = UDim2.fromOffset(0, 3) end)
	hit.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then p:InputHoldBegin() end end)
	hit.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then p:InputHoldEnd() end end)
	p.PromptHidden:Wait()
	began:Disconnect() ended:Disconnect()
	b:Destroy()
end)

-- STATE --------------------------------------------------------------------
local function perk(role) return me:GetAttribute("Role") == role or #Players:GetPlayers() == 1 end
local function refresh()
	local s = State:GetAttributes()
	clock.Text = s.Clock or ""
	for i, f in flames do
		local lit = i <= (s.Candles or 0)
		if f.Visible and not lit then TweenService:Create(wax[i], TweenInfo.new(0.8), { Size = UDim2.fromOffset(9, 9) }):Play() elseif lit then wax[i].Size = UDim2.fromOffset(9, 24) end
		f.Visible, wax[i].BackgroundTransparency = lit, lit and 0 or 0.45
	end
	under.Text = me:GetAttribute("Ghost") and "You're a ghost until the next hour" or s.Power == false and "The power is out" or (s.Streak or 0) > 1 and s.Streak .. " right in a row" or ""
	levelText.Text = "Night " .. (s.Level or 1) .. (Story[s.Level or 1] and ". " .. Story[s.Level or 1].title or "")
	local mineFound = #string.split(me:GetAttribute("Endings") or "", ",")
	if (me:GetAttribute("Endings") or "") ~= "" then levelText.Text ..= "\nEndings found: " .. mineFound .. " of 6" end
	local lines = {}
	for i, l in string.split(not s.Event and s.Chores or "", "\n") do lines[i] = l:sub(1, 1) == "*" and '<font color="#8a7c6e"><s>' .. l:sub(2) .. "</s></font>" or guide and l == guide.words and '<font color="#ffc468">' .. l .. "</font>" or l end
	jobs.Text = s.Phase == "Night" and table.concat(lines, "\n") or ""
	camTime.Text = s.Power == false and "NO SIGNAL" or "REC"
	danger.Visible = s.Hunt == true and not softer
	local beat = tracks.Heartbeat
	if (s.Hunt or s.Event) and not beat.IsPlaying then beat:Play() elseif not s.Hunt and not s.Event and beat.IsPlaying then beat:Stop() end
	top.Visible = s.Phase ~= "Lobby" and hud.Visible
	local away = not (s.Phase == "Lobby" and entered) -- from the house, the depot doesn't exist
	if away ~= map:GetAttribute("Away") then
		map:SetAttribute("Away", away)
		for _, place in { map.Lobby, map.Depot } do for _, d in place:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = away and 1 or 0 end end end
	end
	if s.Phase and s.Phase ~= "Lobby" then entered = true end -- a van brought you, so there is no title screen
	if s.Phase == "Lobby" then
		if not entered then if open ~= "how" then show("lobby") end elseif open == "results" or open == "lobby" then torch.Enabled = false show(nil) end
	elseif open == "lobby" then show(nil) end
	if s.Phase ~= "Results" and open == "results" then show(nil) end
	if (s.Hunt or s.Event) and open and open ~= "hide" and open ~= "scene" then show(nil) end
	local van = me:GetAttribute("Van")
	hall.Text = s.Phase == "Lobby" and entered and (van and "You're in van " .. van or "Pick a van") .. '\n<font size="15" color="#efe4d2">'
		.. (van and s["Van" .. van .. "Go"] and "Here we go" or van and (s["Van" .. van] or 1) .. " of " .. Config.Vans[van] .. " aboard" .. (s["Van" .. van .. "T"] and ". Leaving in " .. s["Van" .. van .. "T"] or "") or "Walk into the back to join. Friends get in the same one.") .. "\n"
		.. (me:GetAttribute("Role") and "You're the " .. me:GetAttribute("Role") or "Jobs and games are in the waiting room") .. ((me:GetAttribute("Purse") or 0) > 0 and "\nYou have $" .. me:GetAttribute("Purse") or "") .. "</font>" or ""
	hall.Visible = hall.Text ~= ""
	for _, id in { "full", "home", "taken", "porch", "booth", "dark" } do -- the wall of endings
		local got, g = table.find(string.split(me:GetAttribute("Endings") or "", ","), id) ~= nil, map.Lobby[id].Gui
		g.Title.Text, g.Hint.Text = got and Story.Endings[id].title or "?", got and "Found" or Story.Endings[id].hint
		g.Title.TextColor3, map.Lobby[id].Color = got and REDPEN or PENDIM, got and hex("efe0bd") or hex("a4957a")
	end
	for _, role in Config.Roles do
		local id, c = role.id, map.Lobby[role.id].Sign.Gui
		local owner = me:GetAttribute("Role") == id and me
		c.Title.Text, c.Perk.Text = id, role.perk .. "."
		c.Owner.Text = owner == me and "That's you" or "Free to pick"
		c.Owner.TextColor3 = owner == me and REDPEN or PENDIM
	end
	map.Kitchen.ListStation.GuestList.HoldDuration = perk("Caller") and 0.4 or 1.5
	map.Utility.FuseStation.Fuse.HoldDuration = perk("Fixer") and 2 or 4
	for _, w in map.Windows:GetChildren() do if w:FindFirstChild("Lock") then w.Lock.HoldDuration = perk("Fixer") and 1 or 2 end end
	for _, c in Config.Chores do
		for i in c.steps do map.Chores[c.id .. i].Chore.HoldDuration = (#c.steps == 1 and 5 or i == 1 and 1 or 3) / (perk("Fixer") and 2 or 1) end
	end
	votes.Visible = s.Phase == "Night" and s.Visitor == true and #Players:GetPlayers() > 1
	local mine = me:GetAttribute("Vote")
	tint(voteIn, mine == "in" and AMBER or BONE)
	tint(voteOut, mine == "out" and AMBER or BONE)
	voteText.Text = (s.VotesIn or 0) + (s.VotesOut or 0) > 0 and (s.VotesIn or 0) .. " say let in, " .. (s.VotesOut or 0) .. " say refuse" or "What do you think?"
	marks()
	if extras then extras.refresh() end
end
State.AttributeChanged:Connect(refresh)
start.Activated:Connect(function() entered = true show(nil) blink(0.8) refresh()
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if r then task.delay(0.1, function() workspace.CurrentCamera.CFrame = CFrame.lookAlong(workspace.CurrentCamera.CFrame.Position, Vector3.new(0, 0, -1)) end) end
	if (me:GetAttribute("Endings") or "") == "" and (State:GetAttribute("Level") or 1) == 1 then -- somebody new
		task.delay(1.2, function() if open == nil and State:GetAttribute("Phase") == "Lobby" then extras.how.start(true) end end)
	end
end)
local function watch(p) p.AttributeChanged:Connect(refresh) refresh() end
for _, p in Players:GetPlayers() do watch(p) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function() task.defer(refresh) end)
me:GetAttributeChangedSignal("Hidden"):Connect(function() -- pulled out by something: the hiding view goes too, or no button would ever show again
	if not me:GetAttribute("Hidden") and open == "hide" then show(nil) end
end)
me.CharacterAdded:Connect(function() task.wait(0.2) local o = open open = "" show(o) end)

-- SCENES: each shot is from, look at, to, look at
local V3 = Vector3.new
local SHOTS = {
	street = { V3(46, 9, -70), V3(-20, 5, -92), V3(20, 7, -72), V3(-14, 4, -96) },
	porch = { V3(-7, 5, -66), V3(0, 7, -22), V3(-2, 5, -44), V3(0, 7, -22) },
	candles = { V3(2.5, 6.5, 8), V3(-4.4, 5, 1), V3(0.5, 5.8, 4), V3(-4.4, 5, 1) },
	radio = { V3(-14.5, 6.4, -11), V3(-7.7, 4.6, -17), V3(-11.4, 5.6, -14), V3(-7.7, 4.4, -17) },
	church = { V3(-40, 5, -42), V3(-84, 16, -52), V3(-52, 7, -44), V3(-84, 14, -52) },
	graves = { V3(-44, 3, -38), V3(-64, 3, -42), V3(-52, 5, -36), V3(-66, 2, -44) },
	neighbour = { V3(-30, 6, -78), V3(-55, 10, -118), V3(-40, 7, -82), V3(-55, 11, -118) },
	hall = { V3(0, 7, -16), V3(0, 7, 20), V3(0, 7, -4), V3(0, 8.5, 20) },
	bedroom = { V3(-9, 7, 6), V3(-20, 4, 18), V3(-13, 5.5, 12), V3(-18, 4, 20) },
	window = { V3(-17, 6, -46), V3(-17, 7, -22), V3(-17, 6.5, -34), V3(-17, 7.5, -22) },
	entry = { V3(0, 6, -6), V3(0, 5.5, -22), V3(0, 5.6, -10), V3(0, 5.6, -24) },
	path = { V3(2, 7, -25), V3(0, 4, -45), V3(1, 6.6, -29), V3(0, 4, -50) },
	booth = { V3(14, 6.5, -58), V3(14, 4.6, -78), V3(13.6, 5.2, -69), V3(14.2, 4.6, -78) },
	welcome = { V3(1.5, 6.2, -2.5), V3(0, 5.4, -22), V3(0.9, 5.9, -8.6), V3(0, 5.5, -20) },
	refused = { V3(0, 6.1, -22.9), V3(0, 5.4, -30), V3(0, 6.1, -23.4), V3(0, 4.9, -36) },
	morning = { V3(-14, 6, -50), V3(0, 8, -22), V3(-34, 26, -76), V3(4, 10, -10) },
}
for name, s in Endings.SHOTS do SHOTS[name] = s end
local shot, sceneId, onSkip = nil, 0, nil
local acting -- the ending being played out behind the words, if there is one
local lastScenes
local function curtain() if acting then local id = acting acting = nil lastScenes.stop(id) end end
local function scene(title, names, lines, seconds, canSkip, after, id_)
	curtain()
	acting = id_
	sceneId += 1
	Voice.ready("story", lines)
	local id = sceneId
	skip.Visible, onSkip = canSkip, after
	show("scene")
	task.spawn(function()
		for i, n in names do
			if id ~= sceneId then return end
			local s = SHOTS[n]
			shot = { from = CFrame.lookAt(s[1], s[2]), to = CFrame.lookAt(s[3], s[4]), start = os.clock(), time = seconds + 0.6 }
			blink(0.6)
			if id_ then lastScenes.start(id_, i) end
			sceneTitle.Text = i == 1 and title or ""
			sceneTitle.TextTransparency = 0
			local rim_ = sceneTitle:FindFirstChildWhichIsA("UIStroke")
			if rim_ then rim_.Transparency = 0.45 end
			if id_ and i == 1 then -- the title of an ending makes way for whatever is standing behind it
				task.delay(3, function()
					if id ~= sceneId then return end
					TweenService:Create(sceneTitle, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
					if rim_ then TweenService:Create(rim_, TweenInfo.new(0.7), { Transparency = 1 }):Play() end
				end)
			end
			sceneText.Text = lines[i] or ""
			local said = Voice.say("story", lines[i], { late = 2 })
			task.wait(seconds)
			for _ = 1, 40 do if said.playing and id == sceneId then task.wait(0.1) end end -- let the sentence finish
		end
		if id == sceneId then
			sceneId += 1
			if open == "scene" then show(nil) end
			blink(0.6)
			curtain()
			after()
		end
	end)
end
local function stopScene(after) sceneId += 1 curtain() Voice.hush("story") if open == "scene" then show(nil) end if after then after() end end
local function seen() Act:FireServer("seen") end
skip.Activated:Connect(function() if onSkip then stopScene(onSkip) end end)

local captionId = 0
caption.BackgroundColor3 = Color3.fromRGB(14, 12, 12)
pad(caption, 12, 5, 12, 5)
local handle = {}
State:GetAttributeChangedSignal("Phase"):Connect(function() -- the night never starts behind the story, and the story never starts behind an ending
	local phase = State:GetAttribute("Phase")
	if open == "scene" and (phase == "Night" or acting and phase ~= "Results") then stopScene() end
end)
-- What happens on the doorstep after the answer, for whoever is close enough to see it
local clearHall = false
function handle.doorstep(choice, seconds)
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if open ~= nil or me:GetAttribute("Hidden") or not r or not me:GetAttribute("Ghost") and (r.Position - map.Door.DoorStation.Position).Magnitude > (choice == "in" and 15 or 11) then return end
	clearHall = choice == "in"
	scene("", { choice == "in" and "welcome" or "refused" }, {}, seconds, false, function() clearHall = false end)
end
function handle.story(n, night)
	local c = Story[n]
	scene("Night " .. night .. ": " .. c.title, c.shots, c.lines, 7.5, true, seen)
end
-- The radio talks by itself. It stops for a knock.
function handle.radio(facts, again, odd)
	local set = map.LivingRoom.RadioStation
	Voice.ready("radio", facts)
	task.wait(1.5)
	local function free() return State:GetAttribute("Phase") == "Night" and not State:GetAttribute("Visitor") and not State:GetAttribute("Hunt") and not State:GetAttribute("Event") end
	play("Click")
	handle.caption(odd and "The radio crackles." or again and "The radio repeats the news." or "The radio turns itself on.")
	task.wait(1.8)
	for _, words in facts do
		if not free() then return end
		handle.caption("Radio: " .. words)
		local s = Voice.say("radio", words, { slot = "page", at = set, late = 5 })
		local from = os.clock()
		while os.clock() - from < 12 and (s.playing or os.clock() - from < 3.4) do task.wait(0.1) end
		task.wait(0.5)
	end
end
function handle.entry()
	if me:GetAttribute("Ghost") then return end
	task.delay(0.5, swing)
	if not softer and open ~= "hide" then scene("", { "entry" }, {}, 2.6, false, function() end) end
end
function handle.caption(str)
	captionId += 1
	local id = captionId
	while open == "scene" and id == captionId do task.wait(0.1) end -- never over the story
	if id ~= captionId then return end
	caption.Text, caption.Visible, caption.MaxVisibleGraphemes = str, true, 0
	TweenService:Create(caption, TweenInfo.new(#str / 45, Enum.EasingStyle.Linear), { MaxVisibleGraphemes = #str }):Play()
	task.delay(math.max(5, #str / 11), function() if id == captionId then caption.Visible = false end end)
end
function handle.sound(name) play(name) end
function handle.stopsound(name) tracks[name]:Stop() end
local function say(str)
	said.Text, said.MaxVisibleGraphemes = str, 0
	TweenService:Create(said, TweenInfo.new(#str / 40, Enum.EasingStyle.Linear), { MaxVisibleGraphemes = #str }):Play()
end
-- Things in quotes are said out loud by whoever is at the door
local function aloud(str, who)
	said:SetAttribute("Who", who or said:GetAttribute("Who"))
	if str:sub(1, 1) ~= '"' then return end
	Voice.say(said:GetAttribute("Who"), str, { mix = "peep", slot = "visitor", began = function(long) Motion.talk(long) end })
end
function handle.answer(str)
	say(str)
	Motion.talk(math.clamp(#str / 22, 1.2, 4))
	aloud(str)
end
function handle.ready(who, lines) Voice.ready(who, lines) end
function handle.voice(who, words, at, mix)
	local head = at and at:FindFirstChild("Head")
	if at and not head then return end
	local outside = at and at.Name ~= "Monster"
	Voice.say(who, words, { at = head, mix = mix or outside and not Config.Growl[who] and "door" or nil, slot = outside and "visitor" or nil, began = function(long) Motion.talk(long, at) end })
end
function handle.depart(seconds)
	show(nil)
	play("VanDoor")
	task.delay(0.5, play, "Engine")
	extras.rattle(seconds)
	task.delay(seconds - 1.4, function() TweenService:Create(black, TweenInfo.new(1.3), { BackgroundTransparency = 0 }):Play() end)
	pcall(function() -- what's on screen while the next server loads
		local g = make("ScreenGui", { Name = "Drive", IgnoreGuiInset = true, DisplayOrder = 100 })
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, g)
		text(f, "On the way", 30, TYPE, DIM, { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		game:GetService("TeleportService"):SetTeleportGui(g)
	end)
end
function handle.stay() tracks.Engine:Stop() blink(1) end
function handle.phone(str, left, who)
	if who then Voice.say(who, str, { mix = "phone", slot = "page" }) end
	phoneSays.Text = str .. "\n" .. left .. (left == 1 and " call" or " calls") .. " left tonight"
end
function handle.close() if open == "door" or open == "list" or open == "phone" then show(nil) end end
function handle.caught(kind, worn)
	show(nil)
	if softer then play("Sting") blink(1.6) else task.spawn(extras.jump, kind, 0.1, nil, worn) end
end
extras = require(script.Parent:WaitForChild("Extras"))({
	me = me, map = map, camera = camera, folder = folder, Config = Config, State = State, Act = Act, hud = hud, torch = torch, tracks = tracks, FIRST = FIRST,
	make = make, text = text, choice = choice, shadow = shadow, clear = clear, list = list, pad = pad, corner = corner, sheetOf = sheetOf, keyed = keyed, tint = tint,
	TYPE = TYPE, HAND = HAND, BONE = BONE, DIM = DIM, AMBER = AMBER, BLOOD = BLOOD, PEN = PEN, PENDIM = PENDIM, REDPEN = REDPEN, PAPER = PAPER, VIGNETTE = VIGNETTE,
	fx = fx, Looks = folder:WaitForChild("Looks"), show = show, leave = leave, play = play, action = action, Voice = Voice,
	open = function() return open end,
	softer = function() return softer end,
	caption = function(str) handle.caption(str) end,
	focus = function(name) if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = FIRST[name] end end,
	panel = function(name)
		local p = panel(name)
		make("TextButton", { Modal = true, Text = "", BackgroundTransparency = 1, Size = UDim2.new() }, p)
		return p
	end,
})
lastScenes = Endings.new({ map = map, Looks = folder:WaitForChild("Looks"), State = State, play = play, stop = function(name) tracks[name]:Stop() end, door = door, talk = Motion.talk })
require(script.Parent:WaitForChild("Latch"))({ map = map, me = me, Config = Config, Hands = Hands })
guide = require(script.Parent:WaitForChild("Guide"))({ map = map, State = State, me = me, Config = Config, open = function() return open end })
guide.changed = function() refresh() end
for _, k in { "scare", "shop", "quiz", "cups", "judged" } do handle[k] = extras[k] end
labels()
function handle.clues(clues)
	for _, c in notes:GetChildren() do if c:IsA("TextLabel") then c:Destroy() end end
	notes:SetAttribute("Any", #clues > 0)
	notes.Visible = #clues > 0 and (open == nil or open == "door" or open == "cameras" or open == "hide")
	for _, c in clues do text(notes, c, #clues > 5 and 14 or 16, HAND, PEN, { LineHeight = 0.95 }) end
end
function handle.open(name, data, people, who)
	if name == "door" then
		asks = people or ASKS
		say(data)
		show("door")
		aloud(data, who)
		blink(0.4)
		Act:FireServer("look")
	elseif name == "cameras" then show("cameras") setFeed("Porch")
	elseif name == "list" then
		for _, half in { rowsLeft, rowsRight } do for _, c in half:GetChildren() do if not c:IsA("UIListLayout") then c:Destroy() end end end
		for _, r in data do
			local t = text(rowsLeft, r.time .. "  " .. r.text, 15, TYPE, r.now and REDPEN or PEN, { Size = UDim2.new(1, 0, 0, 29), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false })
			if r.now then -- ringed in red pen
				local ring = make("Frame", { Size = UDim2.new(0, math.min(t.TextBounds.X / scale.Scale + 22, 350), 1, 0), Position = UDim2.fromOffset(-11, -1), BackgroundTransparency = 1, Rotation = -0.8 }, t)
				corner(ring)
				make("UIStroke", { Color = REDPEN, Thickness = 2, Transparency = 0.15 }, ring)
			end
		end
		for _, q in people do
			order += 1
			local card = clear(rowsRight, { Size = UDim2.new(1, 0, 0, 53), LayoutOrder = order })
			photo(card, q.id)
			text(card, q.name, 15, TYPE, PEN, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 0, 16) })
			text(card, q.text, 15, HAND, PEN, { Position = UDim2.fromOffset(50, 18), Size = UDim2.new(1, -50, 0, 34), LineHeight = 0.95 })
		end
		show("list")
	elseif name == "paper" then
		sheetTitle.Text, sheetText.Text = data, people
		local radio = data:find("Radio") ~= nil -- a voice in the dark, not a page
		sheet.ImageTransparency, sheet.BackgroundTransparency, sheet.Rotation = radio and 1 or 0, radio and 0.2 or 1, radio and 0 or 0.8
		sheetTitle.TextColor3, sheetText.TextColor3 = radio and AMBER or REDPEN, radio and BONE or PEN
		sheetTitle.FontFace, sheetText.FontFace, sheetText.TextSize = radio and TYPE or HAND, radio and TYPE or HAND, radio and 17 or 23
		tint(sheetClose, radio and DIM or PENDIM)
		hots[sheetClose] = radio and AMBER or REDPEN
		sheet.UIPadding.PaddingLeft = UDim.new(0, radio and 28 or 78)
		sheet:SetAttribute("Radio", radio)
		show("paper")
		Voice.say(radio and "radio" or "edith", (people:gsub("\n\nAsk visitors.*", "")), { slot = "page", mix = not radio and "room" or nil })
	elseif name == "phone" then
		handle.phone("If they answer, that isn't them on your porch. No answer proves nothing.", data)
		show("phone")
	elseif name == "hide" then
		hideView = data
		show("hide")
	end
end
function handle.results(r)
	again.Text = r.ending and "Start again" or r.won and "Next night" or "Try again"
	local won, log, finale = r.won, r.log, r.ending and Story.Endings[r.ending]
	if (r.morning or finale or not won) and not r.shown then
		r.shown = true
		local function after() if State:GetAttribute("Phase") == "Results" then handle.results(r) end end
		local id = r.ending or not won and "dark"
		if id then return scene(Story.Endings[id].title, lastScenes.shots(id), Story.Endings[id].lines, 7.5, true, after, id) end
		return scene("6 AM", { "morning" }, { r.morning }, 8, true, after)
	end
	for _, c in rRows:GetChildren() do if c:IsA("TextLabel") then c:Destroy() end end
	rTitle.Text = finale and finale.title or won and "Morning. You made it." or "The house went dark."
	local right, all = 0, 0
	for _, r in log do if r.visit then all += 1 right += r.good and 1 or 0 end end
	rSub.Text = "You read " .. right .. " of " .. all .. " visitors right, did " .. r.chores .. " of " .. r.jobs .. " jobs and finished with $" .. (r.money or 0) .. "." .. (finale and " There are 6 endings. You've found " .. #string.split(me:GetAttribute("Endings") or "", ",") .. "." or won and " The next night is harder." or " Try this night again.")
	for _, r in log do
		text(rRows, r.time .. "  " .. r.name .. (r.good and '  <font color="#ffb95e">Right' .. (r.pay and " $" .. r.pay or "") .. "</font>" or '  <font color="#d8433f">Wrong</font>'), 18, TYPE, BONE, { RichText = true })
		text(rRows, r.text .. "\n", 14, TYPE, DIM)
	end
	show("results")
end
Tell.OnClientEvent:Connect(function(what, ...) if handle[what] then handle[what](...) end end)

-- EVERY FRAME --------------------------------------------------------------
local hallCleared = false
RunService:BindToRenderStep("DoorGame", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = os.clock()
	if open == "scene" and shot then
		local a = math.clamp((now - shot.start) / shot.time, 0, 1)
		camera.CFrame, camera.FieldOfView = shot.from:Lerp(shot.to, a * a * (3 - 2 * a)), 58
	elseif open == "lobby" or open == "results" then -- a slow drift past the house
		local a = math.sin(now * 0.07)
		camera.CFrame, camera.FieldOfView = CFrame.lookAt(V3(-13 + a * 5, 5.5, -53), V3(-9 + a, 7.5, -22)), 52
	elseif open == "door" then
		camera.CFrame, camera.FieldOfView = map.Door.PeepCam.CFrame, 62
		local p = holding and math.min((now - holding) / 1, 1) or 0
		fill.Size = UDim2.new(p, 0, 0, 3)
		if p >= 1 then holding = nil Act:FireServer("in") end
	elseif open == "cameras" then
		local on = State:GetAttribute("Power")
		camera.CFrame, camera.FieldOfView = map.Security["Cam" .. feed].CFrame * CFrame.new(0, 0, -1), 72
		static.BackgroundTransparency = on and 1 or 0
		if not softer then noise.Position = UDim2.fromScale(-0.4 * (now * 7 % 1), -0.4 * (now * 0.13 % 1)) end
		noise.ImageTransparency = on and (softer and 0.95 or 0.88 + math.noise(now * 3) * 0.06) or 0.8
		local need = perk("Watcher") and 4 or 8
		if not on then camInfo.Text, feedSince = "No power. Reset it at the fuse box.", now
		elseif feed == "Porch" and State:GetAttribute("Visitor") then
			local t = now - feedSince
			if t < need then camInfo.Text = "Watching for movement"
			else
				camInfo.Text = "Noted"
				if not feedSent then feedSent = true Act:FireServer("still") end
			end
		elseif feed == "Street" and State:GetAttribute("Visitor") then
			camInfo.Text = "Noted who's parked here"
			if not feedSent and now - feedSince > 1 then feedSent = true Act:FireServer("street") end
		else camInfo.Text, feedSince, feedSent = "Nobody here", now, false end
	elseif open == "cups" then camera.CFrame, camera.FieldOfView = extras.cupsView, 50
	elseif open == "hide" and hideView then
		camera.CFrame, camera.FieldOfView = extras.hideView(hideView), 72
	end
	if danger.Visible then danger.ImageTransparency = 0.35 + math.abs(math.sin(now * 3.4)) * 0.35 end
	for i, f in flames do if f.Visible then f.Size = UDim2.fromOffset(8 + math.noise(now * 5, i * 9) * 2, 14 + math.noise(now * 6, i * 5) * 4) end end
	do -- what's in your hands
		local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local free = (open == nil or open == "phone") and State:GetAttribute("Phase") ~= "Story" and not me:GetAttribute("Ghost") and not me:GetAttribute("Hidden") and r
		Hands.update(dt, free and (open == "phone" and "phone" or torch.Enabled and (me:GetAttribute("Lantern") and "lantern" or "flashlight")) or nil, free and open == nil and me:GetAttribute("Carry") or nil, r and (r.AssemblyLinearVelocity * V3(1, 0, 1)).Magnitude or 0)
		torchPart.CFrame = camera.CFrame.Rotation + (Hands.front() or camera.CFrame * CFrame.new(0.3, -0.2, -1.6)).Position
	end
	if clearHall or hallCleared then -- nobody stands between the camera and the door
		hallCleared = clearHall
		for _, p in Players:GetPlayers() do
			for _, d in p.Character and not p:GetAttribute("Hidden") and (clearHall or p ~= me) and p.Character:GetDescendants() or {} do
				if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = clearHall and 1 or 0 end
			end
		end
	end
	for _, m in Collection:GetTagged("Rig") do
		local twin = m:GetAttribute("Twin")
		if twin then -- the Long Guest looks different through the camera
			local seen = (open == "cameras") == (twin == "far")
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then d.LocalTransparencyModifier = seen and 0 or 1
				elseif d:IsA("SurfaceGui") or d:IsA("Light") then d.Enabled = seen end
			end
		end
	end
end)

refresh()
