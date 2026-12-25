-- How to play, in pictures: each page is the real room, with a red ring round the thing it is about.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local V3 = Vector3.new

-- from, look at: where the picture is taken. ring: what it is about, and how big (studs across).
local PAGES = {
	{ "Get in a van", "Walk to a van in the depot and step inside. Up to four people ride together. It leaves on its own, or press Leave now.", V3(-4, 9, 7946), V3(-12, 4.6, 7915), depot = true, ring = { V3(-11.4, 5, 7922), 9 } },
	{ "Somebody knocks", "Go to the front door and look through the peephole first. Never open it before you know who it is.", V3(1.5, 6, -9), V3(0, 5, -22), ring = { V3(0, 6.1, -21.6), 1.8 } },
	{ "Ask them questions", "Ask who they are, their story and what they carry. Look at the face too. Every liar gets one thing wrong.", V3(0, 6, -22.9), V3(0, 5, -30), who = V3(0, 4, -28.4), ring = { V3(0, 5.6, -28.4), 2.4 } },
	{ "The guest list", "It hangs in the kitchen. It says who is expected, at what time, what they look like and what they bring.", V3(10, 6, -13), V3(9.8, 6.2, -20), ring = { V3(9.65, 6.6, -20.4), 3 } },
	{ "The telephone", "Ring the visitor's own house. If they pick up, the thing on your porch is not them. No answer proves nothing. You only get a few calls a night.", V3(12.6, 6.5, -15.2), V3(7, 5.7, -17), ring = { V3(6.9, 5.9, -17), 3 } },
	{ "The radio", "It turns itself on. Listen for news about the neighbours and for hints. Use it again to hear the news once more.", V3(-11, 6.4, -11), V3(-8, 4.6, -16), ring = { V3(-7.9, 4.6, -16.4), 2.6 } },
	{ "The cameras", "The desk in the living room. Watch the porch to see how they stand, and the street to see who is parked there.", V3(-20.5, 6.6, -12), V3(-25, 4.6, -16), ring = { V3(-25.4, 5, -16), 3.6 } },
	{ "Let in or turn away", "Friends help you in the night. Let in a monster and you have a few seconds to run. Something you turn away may try a window.", V3(0, 6.4, 6), V3(0, 5.4, -22), ring = { V3(0, 5, -21.6), 6 } },
	{ "Lock the windows", "When glass rattles, run to that window and hold to lock it. If you are too late, it climbs in.", V3(17.6, 6.4, -12), V3(17.6, 6.8, -21), ring = { V3(17.9, 7.5, -21), 6.2 } },
	{ "Good hiding places", "Wardrobes, the curtain, under the bed and under the hall table. Two people fit in each. Stay in until it has gone.", V3(-13.6, 6.6, 12), V3(-9, 4.6, 3), ring = { V3(-9, 4.6, 3), 6.4 } },
	{ "Bad hiding places", "Under the kitchen table, behind the sofa and behind the boxes you can be seen. If it walks in, it drags you out.", V3(10.6, 6.4, -15.6), V3(17, 2.8, -10), ring = { V3(17, 2.4, -10), 5.6 } },
	{ "The fuse box", "When the lights die, find it in the utility room and hold to reset the power. The cameras need power too.", V3(20, 6.4, 11), V3(26, 5.5, 15), ring = { V3(25.9, 6, 14.8), 3.2 } },
	{ "Housework", "Your jobs are listed on the left and lit up in the house. Do them between knocks. They pay, and Edith would notice.", V3(19, 7, -6), V3(25, 4.4, -11), ring = { V3(25, 4.6, -11), 3.2 } },
	{ "Edith's diary", "She wrote down how each monster works. Read it in the bedroom before the next one comes.", V3(-14.6, 6.4, 14.6), V3(-18, 3.6, 19), ring = { V3(-18, 3.8, 19), 1.8 } },
	{ "Keep one candle lit", "Three candles in the hall are your lives. A mistake blows one out. Keep one burning until 6 AM.", V3(0, 6.2, 5), V3(-4.6, 4.6, 1), ring = { V3(-4.7, 5.1, 1), 4.8 } },
}

return function(ui)
	local me, State, camera = ui.me, ui.State, ui.camera
	local make, text, choice, clear = ui.make, ui.text, ui.choice, ui.clear
	local CENTER = Enum.TextXAlignment.Center
	local out, at, list, since, cast = {}, 1, {}, 0, nil
	local BIG = 26

	local panel = ui.panel("how")
	local strip = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -24, 0, 142), BackgroundColor3 = Color3.fromRGB(12, 8, 7), BackgroundTransparency = 0.12, BorderSizePixel = 0 }, panel)
	make("UISizeConstraint", { MaxSize = Vector2.new(660, 142) }, strip)
	local title = text(strip, "", BIG, ui.TYPE, ui.AMBER, { Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -110, 0, 30), AutomaticSize = Enum.AutomaticSize.None })
	local count = text(strip, "", 15, ui.TYPE, ui.DIM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 16), Size = UDim2.fromOffset(80, 20), TextXAlignment = Enum.TextXAlignment.Right })
	local body = text(strip, "", 17, ui.TYPE, ui.BONE, { Position = UDim2.fromOffset(20, 42), Size = UDim2.new(1, -40, 0, 52), AutomaticSize = Enum.AutomaticSize.None })
	local close = choice(strip, "", UDim2.fromOffset(150, 40), 17, ui.DIM, ui.AMBER, { Position = UDim2.new(0, 20, 1, -44) })
	local nextB = choice(strip, "", UDim2.fromOffset(130, 40), 19, ui.AMBER, ui.BONE, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 1, -44), TextXAlignment = Enum.TextXAlignment.Right })
	local back = choice(strip, "", UDim2.fromOffset(110, 40), 17, ui.DIM, ui.AMBER, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -160, 1, -44), TextXAlignment = Enum.TextXAlignment.Right })
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Rotation = -8, Visible = false }, ui.fx)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	make("UIStroke", { Color = Color3.fromRGB(214, 48, 38), Thickness = 4, Transparency = 0.05 }, ring)
	ui.FIRST.how = nextB

	local lamp = make("Part", { Name = "PageLamp", Size = V3(0.1, 0.1, 0.1), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }) -- held over the photographer's shoulder
	make("PointLight", { Range = 18, Brightness = 0.7, Color = Color3.fromRGB(255, 226, 190) }, lamp)
	local function tidy() if cast then cast:Destroy() cast = nil end end
	local function neighbour(spot)
		local source = ui.Looks:FindFirstChild("vale1pie") or ui.Looks:FindFirstChildWhichIsA("Model")
		if not source then return end
		cast = source:Clone()
		for _, d in cast:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") then d:Destroy()
			elseif d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = d.Name == "HumanoidRootPart", false, false, false end
		end
		local h = cast:FindFirstChildOfClass("Humanoid")
		if h then h.DisplayDistanceType, h.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, false end
		cast:PivotTo(CFrame.lookAt(spot, V3(spot.X, spot.Y, 0)))
		cast.Name, cast.Parent = "Actor", workspace
		game:GetService("CollectionService"):AddTag(cast, "Rig")
	end
	local function turn(i)
		at, since = math.clamp(i, 1, #list), os.clock()
		local p = list[at]
		title.Text, body.Text, count.Text = p[1], p[2], at .. " of " .. #list
		back.Visible = at > 1
		out.labels()
		tidy()
		if p.who and not State:GetAttribute("Visitor") then neighbour(p.who) end
	end
	function out.labels()
		ui.keyed(close, "Close", "Q", "B")
		ui.keyed(back, "Back", "&lt;", "Left")
		ui.keyed(nextB, at < #list and "Next" or "Done", "&gt;", "Right")
	end
	local function step(by)
		if ui.open() ~= "how" then return end
		if at + by > #list then return ui.leave() end
		ui.play("Click")
		turn(at + by)
	end
	nextB.Activated:Connect(function() step(1) end)
	back.Activated:Connect(function() step(-1) end)
	close.Activated:Connect(ui.leave)
	-- Above the context that stops you walking while a page is open, which swallows the arrow keys
	local keys = make("InputContext", { Name = "Pages", Priority = 3100, Sink = true, Enabled = false }, State.Parent)
	for by, codes in { [1] = { "Right", "D", "DPadRight" }, [-1] = { "Left", "A", "DPadLeft" } } do
		local a = make("InputAction", { Name = by == 1 and "Next" or "Back", Type = Enum.InputActionType.Bool }, keys)
		for _, code in codes do make("InputBinding", { KeyCode = Enum.KeyCode[code] }, a) end
		a.Pressed:Connect(function() step(by) end)
	end

	-- Opens at the page about whatever is within reach, so the same key explains the thing in front of you
	function out.start(entered)
		if State:GetAttribute("Hunt") or State:GetAttribute("Event") then return end
		list = {}
		for _, p in PAGES do if not p.depot or entered and State:GetAttribute("Phase") == "Lobby" then table.insert(list, p) end end
		local first, root = 1, entered and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local reach = 8
		for i, p in list do
			local d = root and p.ring and not p.who and (p.ring[1] - root.Position).Magnitude or 99
			if d < reach then first, reach = i, d end
		end
		keys.Enabled = true
		ui.show("how")
		turn(first)
	end
	RunService:BindToRenderStep("DoorHow", Enum.RenderPriority.Camera.Value + 2, function()
		if ui.open() ~= "how" then
			ring.Visible, keys.Enabled, lamp.Parent = false, false, nil
			tidy()
			return
		end
		local p, now = list[at], os.clock()
		if not p then return end
		local a = 1 - (1 - math.min((now - since) / 5, 1)) ^ 3 -- the picture leans in a little
		camera.FieldOfView = 62
		camera.CFrame = CFrame.lookAt(p[3]:Lerp(p[4], a * 0.1), p[4]) * CFrame.Angles(math.rad(-7), 0, 0) -- what it is about sits above the words
		lamp.CFrame, lamp.Parent = camera.CFrame * CFrame.new(1.5, 1, 1), workspace
		ring.Visible = p.ring ~= nil
		if p.ring then
			local v = camera:WorldToViewportPoint(p.ring[1])
			local size = p.ring[2] * camera.ViewportSize.Y / (2 * v.Z * math.tan(math.rad(31)))
			local drawn = math.clamp((now - since - 0.25) / 0.3, 0, 1)
			local s = size * (1.5 - 0.5 * drawn) * (1 + math.sin(now * 3) * 0.02)
			ring.Visible = v.Z > 0 and drawn > 0
			ring.Position, ring.Size = UDim2.fromOffset(v.X, v.Y), UDim2.fromOffset(s * 1.12, s)
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(tidy)
	return out
end
