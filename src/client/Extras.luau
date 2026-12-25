-- Scares, the shop and the two games in the hall. Client.luau hands over its helpers and calls what comes back.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Market = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")
local V3, ANG = Vector3.new, CFrame.Angles

return function(ui)
	local me, map, camera, Config, State, Act = ui.me, ui.map, ui.camera, ui.Config, ui.State, ui.Act
	local make, text, choice, shadow, clear, list, pad, corner = ui.make, ui.text, ui.choice, ui.shadow, ui.clear, ui.list, ui.pad, ui.corner
	local TYPE, HAND, BONE, DIM, AMBER, BLOOD, PEN, PENDIM, REDPEN = ui.TYPE, ui.HAND, ui.BONE, ui.DIM, ui.AMBER, ui.BLOOD, ui.PEN, ui.PENDIM, ui.REDPEN
	local Looks = ui.folder:WaitForChild("Looks")
	local rng = Random.new()
	task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(Looks:GetChildren()) end) -- so nobody shows up as bare clay the first time
	local out = {}
	local CENTER = Enum.TextXAlignment.Center
	local function tween(x, t, props, style, dir)
		local w = TweenService:Create(x, TweenInfo.new(t, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut), props)
		w:Play()
		return w
	end

	-- SCARES -----------------------------------------------------------------
	local gui = make("ScreenGui", { Name = "Scares", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 6 }, me.PlayerGui)
	local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
	local lens = make("ViewportFrame", { Size = UDim2.fromScale(1.12, 1.12), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0,
		Ambient = Color3.fromRGB(58, 48, 48), LightColor = Color3.fromRGB(255, 226, 190), LightDirection = V3(0.2, 1, 0.75), Visible = false, ZIndex = 2 }, gui) -- lit from below
	local lensCam = make("Camera", { FieldOfView = 50 }, lens)
	lens.CurrentCamera = lensCam
	local edge = make("ImageLabel", { Image = ui.VIGNETTE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, gui)
	do -- a few pixels in the corner that keep every character's textures loaded, so nobody shows up as bare clay
		local warm = make("ViewportFrame", { Size = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, ZIndex = 0 }, gui)
		local cam = make("Camera", { CFrame = CFrame.lookAt(V3(0, 5, -14), V3(0, 3, 0)) }, warm)
		warm.CurrentCamera = cam
		for _, m in Looks:GetChildren() do m:Clone().Parent = warm end
		ui.folder:WaitForChild("Cast"):WaitForChild("crone"):Clone().Parent = warm
	end
	local busy, lastFace = false, -999
	local step
	local faces = {}
	local function face(kind)
		local m = faces[kind]
		if not m then
			local source = Looks:FindFirstChild(kind) or Looks:WaitForChild("mimic")
			m = source:Clone()
			faces[kind] = m
		end
		m.Parent = lens
		return m
	end
	-- The woman in the dark: a head, a body and two arms that move on their own
	local Acts = require(script.Parent:WaitForChild("Faces")).new(lens, lensCam, Looks, rng)
	local crone = ui.folder:WaitForChild("Cast"):WaitForChild("crone"):Clone()
	local bones = {}
	for _, p in crone:GetDescendants() do if p:IsA("BasePart") then bones[p.Name] = { part = p, rest = p.CFrame, size = p.Size } end end
	-- Black eyes that follow you, and hair down over the ears: { size, place on the head, color, glows }
	local EYES = {
		{ V3(0.46, 0.44, 0.3), V3(-0.28, 0.74, -0.62), Color3.new() }, { V3(0.46, 0.44, 0.3), V3(0.28, 0.74, -0.62), Color3.new() },
		{ V3(0.055, 0.055, 0.05), V3(-0.26, 0.74, -0.78), Color3.fromRGB(255, 250, 235), true }, { V3(0.055, 0.055, 0.05), V3(0.26, 0.74, -0.78), Color3.fromRGB(255, 250, 235), true },
		{ V3(0.2, 1.7, 0.6), V3(-0.68, 0.25, -0.1), Color3.fromRGB(10, 9, 11) }, { V3(0.2, 1.7, 0.6), V3(0.68, 0.25, -0.1), Color3.fromRGB(10, 9, 11) },
	}
	local function dress(parent)
		local made = {}
		for i, e in EYES do
			local p = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = e[1], Color = e[3], Material = e[4] and Enum.Material.Neon or i > 4 and Enum.Material.Fabric or Enum.Material.SmoothPlastic }, parent)
			make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
			made[i] = p
		end
		return made
	end
	local function follow(made, at, stretch)
		for i, p in made do p.CFrame = at * CFrame.new(EYES[i][2] * V3(1, stretch, 1)) end
	end
	local eyes = dress(crone)
	ui.tracks.Jump.Volume, ui.tracks.Screech.Volume, ui.tracks.Screech.PlaybackSpeed, ui.tracks.Whisper.Volume = 0.85, 0.8, 1.55, 0.7
	local function shoulder(name, side, lift, reach) -- swings an arm from the shoulder
		local b = bones[name]
		local at = CFrame.new(b.rest.Position + V3(-side * b.size.X * 0.4, b.size.Y * 0.1, b.size.Z * 0.45))
		b.part.CFrame = CFrame.new(0, 0, -reach) * at * ANG(lift, side * lift * 0.5, 0) * at:Inverse() * b.rest
	end
	-- After a fright the picture keeps trembling and the edges stay dark
	local function shaken()
		local start = os.clock()
		edge.ImageTransparency, edge.Visible = 0, true
		tween(edge, 3.5, { ImageTransparency = 1 })
		local still = GuiService.ReducedMotionEnabled
		RunService:BindToRenderStep("Shaken", Enum.RenderPriority.Camera.Value + 2, function()
			local t = os.clock() - start
			if t > 3 then RunService:UnbindFromRenderStep("Shaken") if not busy then edge.Visible, edge.ImageTransparency = false, 0 end return end
			local k = still and 0 or (1 - t / 3) * 0.022
			if camera.CameraType == Enum.CameraType.Custom then camera.CFrame *= ANG(math.noise(t * 9, 1) * k, math.noise(t * 9, 4) * k, math.noise(t * 7, 8) * k) end
		end)
	end
	-- The room goes dark and quiet. Then she is there.
	local function jump(kind, wait_, dusk, who) -- "dusk" is how long the dark takes to fall; "who" is the neighbour a Mimic was dressed as
		if busy then return end
		busy = true
		lastFace = os.clock()
		local quiet = ui.tracks.Ambience.Volume
		tween(ui.tracks.Ambience, 0.4, { Volume = 0 })
		if not wait_ then
			ui.play("Whisper")
			for _, to in { 0.3, 0.8, 0.15, 0.6 } do tween(dark, 0.22, { BackgroundTransparency = to }).Completed:Wait() end
		end
		tween(dark, dusk or 0.4, { BackgroundTransparency = 0 }).Completed:Wait()
		local trick = wait_ and 0 or rng:NextInteger(1, 3)
		if trick == 1 then -- the light comes back, and nothing is there
			task.wait(0.9)
			ui.tracks.Whisper:Stop()
			tween(dark, 0.5, { BackgroundTransparency = 1 }).Completed:Wait()
			task.wait(rng:NextNumber(1.2, 2.6))
			dark.BackgroundTransparency = 0
			task.wait(0.12)
		elseif trick == 2 and kind ~= "crawler" and Looks:FindFirstChild(kind) then -- a face, far off and perfectly still
			local m = face(kind)
			local head = m.Head.Position
			local soft_ = lens.LightColor
			lens.LightColor, lens.Ambient = Color3.fromRGB(96, 92, 100), Color3.fromRGB(16, 15, 18)
			lensCam.CFrame = CFrame.lookAt(head + V3(0, 0, -9), head)
			task.wait(0.8)
			lens.ZIndex, lens.Visible = 2, true
			for i = 1, 40 do lensCam.CFrame = CFrame.lookAt(head + V3(0, 0, -9 + i * 0.03), head) * ANG(0, 0, math.max(0, i - 22) * 0.02) RunService.RenderStepped:Wait() end
			lens.Visible = false
			m.Parent, lens.LightColor = nil, soft_
			task.wait(rng:NextNumber(0.25, 0.7))
		end
		local warmth, from_ = lens.LightColor, lens.LightDirection
		lens.Ambient, lens.LightColor, lens.LightDirection = Color3.fromRGB(70, 74, 86), Color3.fromRGB(150, 160, 178), V3(0.35, -0.5, 1)
		if Acts.has(kind) then -- each monster comes for you in its own way
			local lasts, frame, cue = Acts.start(kind, who)
			local calm = GuiService.ReducedMotionEnabled and 0.15 or 1
			frame(0, calm)
			lens.ZIndex, lens.Visible = 0, true -- drawn behind the black first, so it's ready the instant it's seen
			task.wait(wait_ or rng:NextNumber(0.2, 0.9))
			ui.tracks.Whisper:Stop()
			lens.ZIndex = 2
			edge.ImageTransparency, edge.Visible = 0, true
			if cue.late then ui.play("Creak") end
			local start, heard, next_ = os.clock(), false, 1
			step = RunService.RenderStepped:Connect(function()
				local t = os.clock() - start
				if cue.cuts and cue.cuts[next_] and t >= cue.cuts[next_] then next_ += 1 ui.play("Sting") end
				if not heard and t >= cue.hit then heard = true ui.play("Jump") ui.play("Screech") if not cue.cuts then ui.play("Sting") end end
				frame(math.min(t, lasts), calm)
			end)
			task.wait(lasts)
			step:Disconnect()
			Acts.stop()
		else
		crone.Parent = lens
		local head = bones.head
		local eye = head.rest.Position + V3(0, head.size.Y * 0.12, 0)
		lensCam.CFrame = CFrame.lookAt(eye + V3(0, -0.4, -8), eye)
		lens.ZIndex, lens.Visible = 0, true -- drawn behind the black first, so it's ready the instant it's seen
		task.wait(wait_ or rng:NextNumber(0.2, 0.9))
		ui.tracks.Whisper:Stop()
		lens.ZIndex = 2
		local start, twitch, snap = os.clock(), 0, CFrame.new()
		edge.ImageTransparency, edge.Visible = 0, true
		ui.play("Jump") ui.play("Screech") ui.play("Sting")
		local calm = GuiService.ReducedMotionEnabled and 0.15 or 1
		step = RunService.RenderStepped:Connect(function()
			local t = os.clock() - start
			local rush = 1 - (1 - math.min(t / 0.14, 1)) ^ 3 -- on you almost at once
			local bite = math.clamp((t - 0.78) / 0.3, 0, 1) ^ 2 -- then again, mouth first
			if t > twitch then -- her head moves in jerks, never smoothly
				twitch = t + rng:NextNumber(0.045, 0.1)
				snap = ANG(rng:NextNumber(-0.16, 0.12) * calm, rng:NextNumber(-0.24, 0.24) * calm, rng:NextNumber(-0.42, 0.42) * calm)
			end
			local stretch = 1 + math.min(t / 0.5, 1) * 0.16 + bite * 0.3
			head.part.Size = head.size * V3(1 - bite * 0.05, stretch, 1)
			head.part.CFrame = head.rest * CFrame.new(0, -head.size.Y * (stretch - 1) * 0.35, 0) * snap
			follow(eyes, head.part.CFrame, stretch)
			local claw = math.sin(t * 21) * 0.2 * calm
			shoulder("left arm", -1, 0.35 + claw, rush * 0.9 + bite)
			shoulder("right arm", 1, 0.35 - claw, rush * 0.9 + bite)
			local far = 8 - rush * 4.7 - math.min(t, 0.78) * 0.7 - bite * 1.35
			local shake = math.max(0.03, 0.16 - t * 0.12) * calm
			local aim = eye - V3(0, bite * head.size.Y * 0.28, 0)
			lensCam.FieldOfView = 50 + bite * 32
			lensCam.CFrame = CFrame.lookAt(aim + V3(math.noise(t * 26, 1) * shake, 0.05 + math.noise(t * 26, 5) * shake, -far), aim) * ANG(0, 0, math.noise(t * 9, 3) * 0.2 * calm)
		end)
		task.wait(1.12)
		step:Disconnect()
		end
		lens.Visible, edge.Visible, lensCam.FieldOfView = false, false, 50
		crone.Parent = nil
		lens.LightColor, lens.LightDirection = warmth, from_
		task.wait(0.7) -- black, with the scream still ringing
		tween(ui.tracks.Ambience, 3, { Volume = quiet })
		tween(dark, 1.3, { BackgroundTransparency = 1 })
		busy = false
		shaken()
	end
	-- The lights sag and something raps on the glass
	local function dim()
		if busy then return end
		busy = true
		ui.play("Creak")
		if not ui.softer() then ui.play("Whisper") end
		for _, to in { 0.25, 0.7, 0.12 } do tween(dark, 0.35, { BackgroundTransparency = to }).Completed:Wait() end
		local r, best, dist = me.Character and me.Character:FindFirstChild("HumanoidRootPart"), nil, 999
		for _, w in map.Windows:GetChildren() do
			local d = w:FindFirstChild("Bang") and r and (w.Position - r.Position).Magnitude
			if d and d < dist then best, dist = w, d end
		end
		if best then best.Bang.TimePosition = 0 best.Bang:Play() task.delay(1.1, function() if State:GetAttribute("Window") == nil then best.Bang:Stop() end end) end
		task.wait(0.8)
		tween(dark, 1.6, { BackgroundTransparency = 1 }).Completed:Wait()
		busy = false
	end
	-- Someone is standing in the room. The lights dip, and nobody is.
	local function figure()
		local c = me.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if busy or not r then return end
		local params = RaycastParams.new()
		params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { c }
		local eye, spot = r.Position + V3(0, 1.5, 0), nil
		for _, turn in { 0, 18, -18, 34, -34 } do
			local dir = ((camera.CFrame * ANG(0, math.rad(turn), 0)).LookVector * V3(1, 0, 1)).Unit
			local hit = workspace:Spherecast(eye, 1.6, dir * 20, params)
			local free = hit and hit.Distance - 1.5 or 18
			if free > 8 then
				local at = eye + dir * math.min(free, 16)
				local floor = workspace:Raycast(at, V3(0, -8, 0), params)
				if floor and math.abs(floor.Position.Y - (r.Position.Y - 3)) < 0.8 then spot = floor.Position break end
			end
		end
		if not spot then return dim() end
		busy = true
		tween(dark, 0.4, { BackgroundTransparency = 0 }).Completed:Wait()
		local m = Looks[({ "mimic", "smiler", "long" })[rng:NextInteger(1, 3)]]:Clone()
		m:PivotTo(CFrame.lookAt(spot + V3(0, 3, 0), V3(r.Position.X, spot.Y + 3, r.Position.Z)))
		m.Parent = workspace
		task.wait(0.5)
		tween(dark, 0.12, { BackgroundTransparency = 0.45 })
		ui.play("Sting")
		task.wait(rng:NextNumber(0.9, 1.6)) -- she only stands there
		ui.play("Screech") ui.play("Jump")
		local from, start = m:GetPivot(), os.clock()
		while os.clock() - start < 0.42 and r.Parent do -- and then she runs
			local a = ((os.clock() - start) / 0.42) ^ 1.6
			local to = Vector3.new(r.Position.X, from.Y, r.Position.Z)
			local at = from.Position:Lerp(to, a * 0.86)
			if (to - at).Magnitude > 0.5 then m:PivotTo(CFrame.lookAt(at, to) * ANG(-0.25 * a, 0, math.sin(a * 40) * 0.12)) end
			RunService.RenderStepped:Wait()
		end
		dark.BackgroundTransparency = 0
		m:Destroy()
		task.wait(0.9)
		tween(dark, 1.4, { BackgroundTransparency = 1 })
		busy = false
		shaken()
	end
	-- Whatever goes wrong inside a scare, nobody is left in the dark
	local function guard(f)
		return function(...)
			local ok, why = pcall(f, ...)
			if ok then return end
			warn("Scare failed: " .. tostring(why))
			lens.Visible, edge.Visible, dark.BackgroundTransparency, crone.Parent, busy = false, false, 1, nil, false
			Acts.stop()
			if step then step:Disconnect() end
			ui.tracks.Ambience.Volume = 0.35
		end
	end
	-- A voice at your back, in an empty room
	local function behind()
		local at = make("Part", { Name = "Behind", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V3(1, 1, 1), CFrame = camera.CFrame * CFrame.new(rng:NextInteger(0, 1) * 2 - 1, 0, 3) }, workspace)
		local list_ = Config.Behind
		local s = ui.Voice.say("mimic", list_[rng:NextInteger(1, #list_)], { at = at, late = 3 })
		local start = os.clock()
		while s.playing and os.clock() - start < 9 do at.CFrame = camera.CFrame * CFrame.new(1.2, 0, 3) RunService.RenderStepped:Wait() end -- wherever you turn, it's behind you
		task.delay(3, game.Destroy, at)
	end
	-- While something is in the house: the lights fail around it and the floor shakes as it gets close
	do
		local lamps = {}
		for _, l in map:GetDescendants() do if l:IsA("Light") and l.Parent:IsA("BasePart") then table.insert(lamps, { l, l.Brightness, l.Parent.Position }) end end
		local was = false
		RunService:BindToRenderStep("Dread", Enum.RenderPriority.Camera.Value + 3, function()
			local m = State:GetAttribute("Hunt") and workspace:FindFirstChild("Monster")
			if not m then
				if was then was = false for _, l in lamps do l[1].Brightness = l[2] end end
				return
			end
			was = true
			local at, now = m:GetPivot().Position, os.clock()
			for i, l in lamps do
				local near = 1 - math.clamp(((l[3] - at).Magnitude - 7) / 15, 0, 1)
				l[1].Brightness = near <= 0 and l[2] or l[2] * (1 - near * (0.72 + 0.28 * math.clamp(math.noise(now * 11, i) * 3, -1, 1)))
			end
			if not ui.softer() and not GuiService.ReducedMotionEnabled then
				local k = (1 - math.clamp((camera.CFrame.Position - at).Magnitude / 26, 0, 1)) ^ 2 * 0.022
				camera.CFrame *= ANG(math.noise(now * 8, 1) * k, math.noise(now * 8, 5) * k, math.noise(now * 6, 9) * k)
			end
		end)
	end
	jump, dim, figure, behind = guard(jump), guard(dim), guard(figure), guard(behind)
	out.jump = jump
	local lastAny
	local function anyFace() -- never the same one twice running
		local pool = {}
		for _, k in { "smiler", "mimic", "long", "crawler", "edith" } do if k ~= lastAny then table.insert(pool, k) end end
		lastAny = pool[rng:NextInteger(1, #pool)]
		return lastAny
	end
	function out.scare(kind, from, who, note, worn) -- "from" is whoever sent it, "worn" the neighbour it was dressed as
		task.spawn(function()
			if kind == "wrong" then -- got one wrong: no warning
				local gave = os.clock() + 4
				while busy and os.clock() < gave do task.wait() end
				if ui.softer() then dim() else jump(who == "human" and "edith" or who or anyFace(), 0.12, 0.1, worn) end
				if note then ui.caption(note) end
				return
			end
			local gave = os.clock() + 30
			while (busy or ui.open() == "scene" or ui.open() == "lobby" or ui.open() == "results") and os.clock() < gave do task.wait(0.3) end
			if ui.softer() then dim() -- "Softer scares" never fills the screen
			elseif kind == "face" then jump(anyFace())
			elseif kind == "figure" then figure()
			elseif kind == "behind" then behind()
			else dim() end
			if from then ui.caption(from == me.DisplayName and "You did that to yourself." or from .. " sent you that.") end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(Config.ScareGap[1], Config.ScareGap[2]))
			local calm = State:GetAttribute("Phase") == "Night" and not State:GetAttribute("Hunt") and not State:GetAttribute("Window") and not State:GetAttribute("Event") and not me:GetAttribute("Ghost") and not me:GetAttribute("Hidden")
			if calm and ui.open() == nil then
				local roll = rng:NextNumber()
				out.scare(roll < 0.35 and os.clock() - lastFace > Config.FaceGap and "face" or roll < 0.62 and "figure" or roll < 0.85 and "behind" or "dim")
			end
		end
	end)

	-- RANDOM EVENTS ----------------------------------------------------------
	-- What to do and how long there is, at the top of the screen whatever else is open
	do
		local box = make("Frame", { Name = "Event", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(470, 96), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 20 }, ui.hud.Parent)
		make("UISizeConstraint", { MaxSize = Vector2.new(470, 96) }, box)
		local function line(size, y, h, font, color) return ui.shadow(text(box, "", size, font, color, { Position = UDim2.new(0, 12, 0, y), Size = UDim2.new(1, -24, 0, h), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = CENTER, ZIndex = 21 })) end
		local title, what = line(26, 6, 30, TYPE, ui.BLOOD), line(16, 38, 42, TYPE, ui.BONE)
		local track = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = AMBER, BorderSizePixel = 0, ZIndex = 21 }, box)
		local ends, whole = 0, 1
		RunService.Heartbeat:Connect(function()
			local kind = State:GetAttribute("Event")
			box.Visible = kind ~= nil and State:GetAttribute("Phase") == "Night"
			if not box.Visible then ends = 0 return end
			local at, now = State:GetAttribute("EventEnds") or 0, workspace:GetServerTimeNow()
			if math.abs(at - ends) > 0.05 then ends, whole = at, math.max(at - now, 0.1) end
			track.Size = UDim2.new(math.clamp((ends - now) / whole, 0, 1), 0, 0, 3)
			title.Text = State:GetAttribute("EventTitle") or ""
			local str = State:GetAttribute("EventLine") or ""
			if me:GetAttribute("Ghost") then str = "You're a ghost. It can't hurt you now."
			elseif kind == "lights" then
				local left = State:GetAttribute("Lit") or ""
				if left ~= "" then str = "Still lit: " .. left .. (ui.torch.Enabled and ". Your flashlight is on too." or ".")
				elseif ui.torch.Enabled then str = "Your flashlight is still on."
				else str = "Every light is off. Keep it that way." end
			elseif kind == "hide" and me:GetAttribute("Hidden") then str = "You're hidden. Don't come out yet." end
			what.Text = str
		end)
	end

	for _, d in map:WaitForChild("Hall"):GetChildren() do -- old photographs in the hall
		local source = d:GetAttribute("Who") and Looks:WaitForChild(d:GetAttribute("Who"), 10)
		if source then
			local g = make("SurfaceGui", { Name = "Photo", Adornee = d, Face = Enum.NormalId.Left, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 120, LightInfluence = 1, ResetOnSpawn = false }, me.PlayerGui)
			local who = source:Clone()
			local head = who:FindFirstChild("Head", true)
			local cam = make("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt((head.CFrame * CFrame.new(0.9, 0.1, -5)).Position, head.Position - V3(0, 0.8, 0)) })
			local v = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(92, 78, 58), ImageColor3 = Color3.fromRGB(196, 164, 122), Ambient = Color3.fromRGB(110, 104, 98), LightColor = Color3.fromRGB(255, 240, 214), LightDirection = V3(0.6, -0.8, 1), CurrentCamera = cam }, g)
			cam.Parent, who.Parent = v, v
			make("ImageLabel", { Image = ui.VIGNETTE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, g)
			text(g, d:GetAttribute("Label"), 26, HAND, BONE, { Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = CENTER, ZIndex = 3 })
		end
	end
	do -- hiding: what you see from inside, and nobody's arms sticking out of the furniture
		local Players, Input = game:GetService("Players"), game:GetService("UserInputService")
		local CLOTH, COAT, SHEET = Color3.fromRGB(112, 34, 38), { Color3.fromRGB(44, 40, 46), Color3.fromRGB(58, 44, 34) }, Color3.fromRGB(120, 112, 98)
		local set, seat, pieces, lean = nil, nil, {}, Vector2.zero
		local function cloth(at, size, color)
			local from = workspace.Map.Hiding:FindFirstChild("HideDrape")
			if not from then return end
			local c = from:Clone()
			for _, tag in c:GetTags() do c:RemoveTag(tag) end
			c.Name, c.Size, c.Color, c.CanCollide, c.CanQuery, c.CastShadow, c.Anchored = "Cloth", size, color, false, false, false, true
			c.CFrame, c.Parent = seat.WorldCFrame * at, set
			table.insert(pieces, { c, at, size.Y / 2, rng:NextNumber(0, 6) })
		end
		local function clear()
			if set then set:Destroy() end
			set, seat, pieces, lean = nil, nil, {}, Vector2.zero
		end
		local function build(to)
			clear()
			seat, set = to, Instance.new("Folder")
			set.Name, set.Parent = "Inside", workspace
			local glow = Instance.new("Part") -- just enough light to see the folds
			glow.Anchored, glow.CanCollide, glow.CanQuery, glow.Transparency, glow.Size, glow.CFrame = true, false, false, 1, V3(0.1, 0.1, 0.1), seat.WorldCFrame * CFrame.new(0, 0.2, 0.3)
			glow.Parent = set
			local l = Instance.new("PointLight")
			l.Brightness, l.Range, l.Color, l.Shadows, l.Parent = 0.5, 4, Color3.fromRGB(255, 206, 160), false, glow
			local place, side = to.Parent.Name, to.Name == "Seat1" and -1 or 1
			if place == "Curtains" then
				cloth(CFrame.new(-1.65, -0.3, -1.1) * ANG(0, 0.2, 0), V3(2.6, 5, 0.5), CLOTH)
				cloth(CFrame.new(1.65, -0.3, -1.1) * ANG(0, -0.2, 0), V3(2.6, 5, 0.5), CLOTH)
			elseif place == "Wardrobe" then
				cloth(CFrame.new(side * 0.95, -0.7, -0.9) * ANG(0, side * 1.1, 0), V3(1.3, 3.4, 0.5), COAT[1])
				cloth(CFrame.new(side * -1.5, -0.7, -0.9) * ANG(0, side * -0.7, 0), V3(1.3, 3.4, 0.5), COAT[2])
			elseif place == "UnderBed" then
				cloth(CFrame.new(0, 0.72, -1), V3(5, 0.7, 0.2), SHEET)
			elseif place == "UnderConsole" then
				cloth(CFrame.new(0, 0.78, -1), V3(5, 0.8, 0.2), CLOTH)
			end
		end
		function out.hideView(to)
			if seat ~= to then build(to) end
			local view, t = workspace.CurrentCamera.ViewportSize, os.clock()
			local want = Vector2.zero
			if Input.MouseEnabled then -- lean a little to look around
				local m = Input:GetMouseLocation()
				want = Vector2.new(math.clamp(m.X / view.X * 2 - 1, -1, 1), math.clamp(m.Y / view.Y * 2 - 1, -1, 1))
			end
			lean = lean:Lerp(want, 0.06)
			for _, p in pieces do p[1].CFrame = to.WorldCFrame * p[2] * CFrame.new(0, p[3], 0) * ANG(math.sin(t * 1.4 + p[4]) * 0.03, 0, math.sin(t * 0.9 + p[4]) * 0.012) * CFrame.new(0, -p[3], 0) end
			return to.WorldCFrame * CFrame.new(lean.X * 0.18, math.sin(t * 1.7) * 0.025, 0) * ANG(0, -lean.X * 0.26, 0) * ANG(-lean.Y * 0.12, 0, 0)
		end
		local Hiding = require(script.Parent:WaitForChild("Hiding"))
		local unseen = {} -- nobody's name or light gives them away, and behind a closed door there's no body to see either
		local function show(p)
			local hidden, c = p:GetAttribute("Hidden") ~= nil, p.Character
			if p == me and not hidden then clear() end
			if hidden and not unseen[p] and c then
				local shut = p == me or Hiding.closed(p) -- anywhere open, the others see you curled up in there
				local was = {}
				local function veil(d)
					if was[d] ~= nil then return end
					if d:IsA("BasePart") or d:IsA("Decal") then if not shut then return end was[d] = d.LocalTransparencyModifier d.LocalTransparencyModifier = 1
					elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") or d:IsA("Highlight") then was[d] = d.Enabled d.Enabled = false
					elseif d:IsA("Humanoid") then was[d] = d.DisplayDistanceType d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
				end
				for _, d in c:GetDescendants() do veil(d) end
				unseen[p] = { was = was, more = c.DescendantAdded:Connect(veil) }
			elseif not hidden and unseen[p] then
				local u = unseen[p]
				unseen[p] = nil
				u.more:Disconnect()
				for d, x in u.was do
					if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = x
					elseif d:IsA("Humanoid") then d.DisplayDistanceType = x
					else d.Enabled = x end
				end
			end
		end
		local function mind(p) p:GetAttributeChangedSignal("Hidden"):Connect(function() show(p) end) show(p) end
		for _, p in Players:GetPlayers() do mind(p) end
		Players.PlayerAdded:Connect(mind)
		Players.PlayerRemoving:Connect(function(p)
			if unseen[p] then unseen[p].more:Disconnect() end
			unseen[p] = nil
		end)
	end
	do -- while something is in the house, the button only ever means "hide" (or the fuse box)
		local reach = {}
		local function only()
			local on = State:GetAttribute("Hunt") == true or State:GetAttribute("Event") == "hide"
			for _, p in game:GetService("CollectionService"):GetTagged("Station") do
				if p.Name ~= "Hide" and p.Name ~= "Fuse" then
					reach[p] = reach[p] or p.MaxActivationDistance
					p.MaxActivationDistance = on and 0 or reach[p]
				end
			end
		end
		State:GetAttributeChangedSignal("Hunt"):Connect(only)
		State:GetAttributeChangedSignal("Event"):Connect(only)
	end
	do -- lamps swing on their rods and drapes stir, more when something is close
		local Tags = game:GetService("CollectionService")
		local hung = {}
		local function hang(parts, top, kind)
			local h = { parts = parts, top = top, off = {}, kind = kind, phase = rng:NextNumber(0, 6) }
			for i, p in parts do h.off[i] = top:ToObjectSpace(p.CFrame) end
			table.insert(hung, h)
		end
		for _, m in Tags:GetTagged("Swing") do
			local parts, high = {}, -math.huge
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, p) high = math.max(high, p.Position.Y) end end
			if #parts > 0 then hang(parts, CFrame.new(m:GetBoundingBox().X, high, m:GetBoundingBox().Z), "lamp") end
		end
		local hide, thin
		for _, p in Tags:GetTagged("Drape") do
			hang({ p }, p.CFrame * CFrame.new(0, p.Size.Y / 2, 0), p.Name)
			if p.Name == "HideDrape" then hide, thin = p, p.Size end
		end
		local power, behind, look = 0, false, 0
		RunService.Heartbeat:Connect(function(dt)
			local t = os.clock()
			if t > look then -- is anybody behind the living room curtain?
				look, behind = t + 0.3, false
				for _, p in game:GetService("Players"):GetPlayers() do if (p:GetAttribute("Hidden") or ""):find("Curtains", 1, true) then behind = true end end
				if hide then hide.Size = thin * V3(1, 1, behind and 1.7 or 1) end
			end
			power += ((State:GetAttribute("Hunt") and 1 or State:GetAttribute("Event") and 0.6 or 0) - power) * math.min(dt, 1)
			local parts, at = {}, {}
			for _, h in hung do
				local a, b
				if h.kind == "lamp" then
					local wide = 0.012 + 0.13 * power
					a, b = math.sin(t * 2.1 + h.phase) * wide, math.cos(t * 1.7 + h.phase) * wide * 0.6
				else
					local wide = h.kind == "HideDrape" and behind and 0.035 or 0.012 + 0.02 * power
					a, b = math.sin(t * (h.kind == "HideDrape" and behind and 1.9 or 0.8) + h.phase) * wide, 0
				end
				local cf = h.top * CFrame.Angles(a, 0, b)
				for i, p in h.parts do table.insert(parts, p) table.insert(at, cf * h.off[i]) end
			end
			workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
		end)
	end
	do -- crickets outside, all night, unless something has made them stop
		local crickets = ui.tracks.Crickets
		crickets.Looping, crickets.Volume = true, 0
		crickets:Play()
		local function chirp()
			local on = State:GetAttribute("Phase") == "Night" and not State:GetAttribute("Hush")
			tween(crickets, on and 4 or 0.8, { Volume = on and 0.22 or 0 })
		end
		State:GetAttributeChangedSignal("Phase"):Connect(chirp)
		State:GetAttributeChangedSignal("Hush"):Connect(chirp)
		chirp()
	end

	-- SHOP -------------------------------------------------------------------
	local shop = ui.panel("shop")
	local paper = ui.sheetOf(shop, ui.PAPER, UDim2.fromOffset(660, 376), 0.4)
	paper.AnchorPoint, paper.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	pad(paper, 28, 16, 24, 8)
	text(paper, "Useful things", 26, TYPE, PEN, { Size = UDim2.fromOffset(300, 30) })
	local purse = text(paper, "", 18, TYPE, PEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 6), Size = UDim2.fromOffset(280, 24), TextXAlignment = Enum.TextXAlignment.Right })
	local rows = clear(paper, { Size = UDim2.new(1, 0, 0, 262), Position = UDim2.fromOffset(0, 42) })
	list(rows, 0)
	local ROBUX = utf8.char(0xE002)
	local buttons = {}
	local function row(thing, buy, second)
		local r = clear(rows, { Size = UDim2.new(1, 0, 0, 52) })
		text(r, thing.name, 18, TYPE, PEN, { Size = UDim2.new(1, -220, 0, 20), Position = UDim2.fromOffset(0, 4) })
		text(r, thing.text, 17, HAND, PENDIM, { Size = UDim2.new(1, -220, 0, 20), Position = UDim2.fromOffset(0, 25) })
		make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = PENDIM, BackgroundTransparency = 0.7, BorderSizePixel = 0 }, r)
		local function button(x) return choice(r, "", UDim2.fromOffset(104, 46), 18, PEN, REDPEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 3), TextXAlignment = CENTER }) end
		local a, b = button(-108), button(0)
		a.Activated:Connect(second)
		b.Activated:Connect(buy)
		return a, b
	end
	for _, thing in Config.Shop do
		local cash, robux = row(thing, function()
			if (me:GetAttribute("Have_" .. thing.id) or 0) > 0 then Act:FireServer("use", thing.id)
			elseif thing.product ~= 0 then Market:PromptProductPurchase(me, thing.product) end
		end, function() Act:FireServer("buy", thing.id) end)
		buttons[thing.id] = { thing = thing, cash = cash, robux = robux }
		ui.FIRST.shop = ui.FIRST.shop or cash
	end
	local lanternRow = Config.Lantern.pass ~= 0
	local _, lantern = row(Config.Lantern, function()
		if not me:GetAttribute("Lantern") and Config.Lantern.pass ~= 0 then Market:PromptGamePassPurchase(me, Config.Lantern.pass) end
	end, function() end)
	lantern.Parent.Visible = lanternRow -- nothing is shown that can't be bought yet
	local prices = {}
	local function refreshShop()
		local own = State:GetAttribute("Phase") == "Lobby"
		local money = own and (me:GetAttribute("Purse") or 0) or State:GetAttribute("Money") or 0
		purse.Text = (own and "You have $" or "The house has $") .. money
		for id, b in buttons do
			local have = me:GetAttribute("Have_" .. id) or 0
			b.cash.Text = "$" .. b.thing.cash
			b.cash.TextTransparency = money >= b.thing.cash and 0 or 0.5
			b.robux.Text = have > 0 and "Use (" .. have .. ")" or prices[id] and ROBUX .. " " .. prices[id] or ""
			b.robux.Visible = b.robux.Text ~= ""
		end
		lantern.Text = me:GetAttribute("Lantern") and "Yours" or prices.lantern and ROBUX .. " " .. prices.lantern or "Soon"
	end
	task.spawn(function() -- prices come from Roblox, so they always match what the player is asked to pay
		local function price(id, kind)
			local ok, info = pcall(function() return Market:GetProductInfoAsync(id, kind) end)
			return ok and info.IsForSale and info.PriceInRobux or nil
		end
		for _, t in Config.Shop do if t.product ~= 0 then prices[t.id] = price(t.product, Enum.InfoType.Product) end end
		if Config.Lantern.pass ~= 0 then prices.lantern = price(Config.Lantern.pass, Enum.InfoType.GamePass) end
		refreshShop()
	end)
	State:GetAttributeChangedSignal("Money"):Connect(refreshShop)
	local word = text(paper, "", 17, HAND, REDPEN, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -12), Size = UDim2.new(1, -170, 0, 22), TextXAlignment = Enum.TextXAlignment.Right })
	local shopClose = choice(paper, "", UDim2.fromOffset(160, 44), 18, PENDIM, REDPEN, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) })
	shopClose.Activated:Connect(ui.leave)
	function out.shop(str) word.Text = str refreshShop() if ui.open() ~= "shop" then ui.caption(str) end end
	local shopButton = choice(ui.hud, "", UDim2.fromOffset(120, 40), 16, DIM, AMBER, { AnchorPoint = Vector2.new(1, 1), TextXAlignment = CENTER })
	corner(shopButton)
	local function openShop()
		local phase = State:GetAttribute("Phase")
		if ui.open() == "shop" then return ui.leave() end
		if ui.open() ~= nil or State:GetAttribute("Hunt") or phase ~= "Lobby" and phase ~= "Night" then return end
		word.Text = ""
		refreshShop()
		ui.show("shop")
	end
	ui.action("Shop", Enum.KeyCode.B, Enum.KeyCode.DPadUp, shopButton, openShop)

	out.how = require(script.Parent:WaitForChild("Tutorial"))(ui)
	local howButton = choice(ui.hud, "", UDim2.fromOffset(100, 40), 16, DIM, AMBER, { AnchorPoint = Vector2.new(1, 1), TextXAlignment = CENTER })
	corner(howButton)
	ui.action("Help", Enum.KeyCode.H, Enum.KeyCode.DPadDown, howButton, function()
		local phase = State:GetAttribute("Phase")
		if ui.open() == "how" then return ui.leave() end
		if ui.open() == nil and (phase == "Lobby" or phase == "Night") then out.how.start(true) end
	end)

	-- GAMES IN THE HALL --------------------------------------------------------
	local function score(d) return (d.row > 0 and d.row .. " in a row" or "") .. (d.got and d.got > 0 and "   +$" .. d.got or d.got and d.right and "   That's all the money for tonight" or "") end
	local round = 0

	-- Who was that?
	local quiz = ui.panel("quiz")
	make("Frame", { Size = UDim2.new(1, 900, 1, 400), Position = UDim2.fromOffset(-450, -200), BackgroundColor3 = Color3.fromRGB(8, 5, 5), BorderSizePixel = 0, ZIndex = -1 }, quiz)
	local ring = clear(quiz, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(250, 250) })
	local eye = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(24, 26, 34), Ambient = Color3.fromRGB(120, 112, 108), LightColor = Color3.fromRGB(255, 224, 180), LightDirection = V3(0.3, -0.6, 1) }, ring)
	corner(eye)
	make("UIStroke", { Color = Color3.fromRGB(138, 106, 68), Thickness = 4 }, eye)
	local eyeCam = make("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(V3(0, 4.6, -9), V3(0, 4.05, 0)) }, eye)
	eye.CurrentCamera = eyeCam
	local cover = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 5, 5), BorderSizePixel = 0, ZIndex = 3 }, ring)
	corner(cover)
	local mark = shadow(text(ring, "", 30, TYPE, AMBER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextXAlignment = CENTER, ZIndex = 4 }))
	local question = text(quiz, "", 21, TYPE, BONE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 274), TextXAlignment = CENTER })
	local bar = clear(quiz, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 302), Size = UDim2.new(1, -20, 0, 48) })
	list(bar, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)
	local quizLeave = choice(quiz, "", UDim2.fromOffset(130, 44), 16, DIM, AMBER, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -8) })
	quizLeave.Activated:Connect(ui.leave)
	local picks = {}
	local mode = "deal" -- "deal": the first button asks for another round
	for i = 1, 4 do
		picks[i] = choice(bar, "", UDim2.fromOffset(170, 46), 18, BONE, AMBER, { TextXAlignment = CENTER, Visible = false })
		picks[i].Activated:Connect(function() if mode == "pick" then mode = "wait" Act:FireServer("pick", i) elseif mode == "deal" then mode = "wait" Act:FireServer("quiz") end end)
	end
	ui.FIRST.quiz = picks[1]
	local function stand(name)
		for _, m in eye:GetChildren() do if m:IsA("Model") then m:Destroy() end end
		local m = Looks:WaitForChild(name):Clone()
		m:PivotTo(CFrame.new(0, 3, 0))
		m.Parent = eye
	end
	function out.quiz(d)
		round += 1
		local mine = round
		ui.show("quiz")
		mode = "wait"
		mark.Text, question.Text, cover.BackgroundTransparency = "", "Look closely.", 0
		for _, b in picks do b.Visible = false end
		stand(d.shown[1])
		task.spawn(function()
			local function on() return mine == round and ui.open() == "quiz" end
			for i, name in d.shown do
				if i == 2 then stand(name) question.Text = "And again." end
				task.wait(0.7)
				if not on() then return end
				tween(cover, 0.18, { BackgroundTransparency = 1 })
				task.wait(d.time)
				tween(cover, 0.15, { BackgroundTransparency = 0 }).Completed:Wait()
				if not on() then return end
			end
			question.Text = d.ask
			for i, b in picks do
				b.Visible, b.Text = d.options[i] ~= nil, d.options[i] or ""
				b.Size = UDim2.fromOffset(#d.options > 2 and 158 or 230, 46)
				ui.tint(b, BONE)
			end
			mode = "pick"
			ui.focus("quiz")
		end)
	end

	-- Find the key
	local cups = ui.panel("cups")
	local cupsAsk = shadow(text(cups, "", 24, TYPE, BONE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), TextXAlignment = CENTER }))
	local cupsBar = clear(cups, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -44), Size = UDim2.new(1, 0, 0, 50) })
	list(cupsBar, 26, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)
	local cupPicks = {}
	for i, n in { "Left", "Middle", "Right" } do
		cupPicks[i] = shadow(choice(cupsBar, n, UDim2.fromOffset(120, 48), 22, BONE, AMBER, { TextXAlignment = CENTER, Visible = false }))
		cupPicks[i].Activated:Connect(function() if mode == "pick" then mode = "wait" Act:FireServer("pick", i) elseif mode == "deal" then mode = "wait" Act:FireServer("cups") end end)
	end
	ui.FIRST.cups = cupPicks[2]
	local cupsLeave = shadow(choice(cups, "", UDim2.fromOffset(130, 44), 16, DIM, AMBER, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -8) }))
	cupsLeave.Activated:Connect(ui.leave)
	local key, places, order = map.Lobby:WaitForChild("TableKey"), {}, {}
	for i = 1, 3 do order[i] = map.Lobby:WaitForChild("Cup" .. i) places[i] = order[i]:GetPivot() end
	local home = table.clone(order)
	local function keyAt(slot)
		for _, p in key:GetChildren() do p.Transparency = slot and 0 or 1 end
		if slot then key:PivotTo(places[slot]) end
	end
	local function glide(seconds, fn)
		local start = os.clock()
		repeat
			local a = math.min((os.clock() - start) / seconds, 1)
			fn(a * a * (3 - 2 * a))
			RunService.RenderStepped:Wait()
		until a >= 1
	end
	local function lift(slot, down) local c = order[slot] glide(0.28, function(a) c:PivotTo(places[slot] * CFrame.new(0, (down and 1 - a or a) * 1.3, (down and 1 - a or a) * 0.5)) end) end
	out.cupsView = CFrame.lookAt(V3(10, 8, 605.4), V3(10, 4.5, 611.6))
	function out.cups(d)
		round += 1
		local mine = round
		ui.show("cups")
		mode = "wait"
		for i, c in home do order[i] = c c:PivotTo(places[i]) end
		for _, b in cupPicks do b.Visible = false end
		cupsAsk.Text = "Here's the key."
		keyAt(d.from)
		task.spawn(function()
			local function on() return mine == round and ui.open() == "cups" end
			task.wait(0.4)
			lift(d.from)
			task.wait(0.8)
			lift(d.from, true)
			keyAt(nil)
			cupsAsk.Text = "Follow it."
			for _, s in d.swaps do
				if not on() then return end
				local a, b = order[s[1]], order[s[2]]
				glide(d.time, function(t)
					local arc = math.sin(t * math.pi) * 0.9
					a:PivotTo(places[s[1]]:Lerp(places[s[2]], t) * CFrame.new(0, 0, arc))
					b:PivotTo(places[s[2]]:Lerp(places[s[1]], t) * CFrame.new(0, 0, -arc))
				end)
				order[s[1]], order[s[2]] = b, a
				task.wait(0.05)
			end
			if not on() then return end
			cupsAsk.Text = "Which cup?"
			for i, n in { "Left", "Middle", "Right" } do cupPicks[i].Visible, cupPicks[i].Text = true, n end
			mode = "pick"
			ui.focus("cups")
		end)
	end
	function out.judged(d)
		if not d.right then out.scare("wrong") end
		if ui.open() == "quiz" then
			mark.Text, mark.TextColor3 = d.right and "Right" or "Wrong", d.right and AMBER or BLOOD
			question.Text = d.right and score(d) or "It was: " .. picks[d.answer].Text
			for i, b in picks do b.Visible = i == 1 end
			picks[1].Text = "Another"
		elseif ui.open() == "cups" then
			keyAt(d.answer)
			lift(d.answer)
			cupsAsk.Text = d.right and "Right. " .. score(d) or "It was here."
			for i, b in cupPicks do b.Visible = i == 2 end
			cupPicks[2].Text = "Another"
		end
		mode = "deal"
	end

	-- PLAYING TOGETHER -----------------------------------------------------------
	local Players, Social = game:GetService("Players"), game:GetService("SocialService")
	local here, together = map.Lobby:WaitForChild("WhosHere"):WaitForChild("Gui"), map.Lobby:WaitForChild("Together"):WaitForChild("Gui")
	map.Lobby:WaitForChild("InviteStation"):WaitForChild("Invite").Triggered:Connect(function()
		local ok, can = pcall(function() return Social:CanSendGameInviteAsync(me) end)
		if ok and can then
			local o = Instance.new("ExperienceInviteOptions")
			o.PromptMessage = "Ask a friend to mind the house with you"
			ok = pcall(function() Social:PromptGameInvite(me, o) end)
		end
		if not (ok and can) then ui.caption("You can't send invites from here. Friends can join you from your profile.") end
	end)
	local function record(game_, label)
		local n = State:GetAttribute("Best" .. game_)
		return label .. ": " .. (n and State:GetAttribute("Best" .. game_ .. "Who") .. ", " .. n or "nobody yet")
	end
	task.spawn(function()
		while true do
			local people = Players:GetPlayers()
			table.sort(people, function(a, b) if (a == me) ~= (b == me) then return a == me end return a.UserId < b.UserId end)
			for i = 1, 4 do
				local row, p = here["Seat" .. i], people[i]
				row.Face.Image = p and p.UserId > 0 and "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150" or ""
				row.Face.BackgroundTransparency = p and 0 or 0.6
				row.Name_.Text = p and (p == me and "You" or p.DisplayName) or "A free place"
				row.Name_.TextColor3 = p and PEN or PENDIM
				row.Doing.Text = not p and "Invite someone" or (p:GetAttribute("Role") or "No job yet") .. (p:GetAttribute("Van") and ", in van " .. p:GetAttribute("Van") or not p.Character and ", on the way" or "")
				row.Doing.TextColor3 = p and p:GetAttribute("Van") and REDPEN or PENDIM
			end
			here.Title.Text = "Here now: " .. #people
			for k, size in Config.Vans do -- the lit signs over the vans
				local names, sign, within = {}, map.Depot["VanSign" .. k].Gui, map.Depot["VanInside" .. k].Gui
				for _, p in people do if p:GetAttribute("Van") == k then table.insert(names, p == me and "You" or p.DisplayName) end end
				local left, gone = State:GetAttribute("Van" .. k .. "T"), State:GetAttribute("Van" .. k .. "Go")
				sign.Count.Text = #names .. " of " .. size
				sign.Hint.Text = gone and "Leaving" or left and "Leaves in " .. left or size > 4 and "For big groups" or "Walk in to join"
				sign.Hint.TextColor3 = (gone or left) and Color3.fromRGB(226, 88, 72) or Color3.fromRGB(196, 176, 150)
				within.Title.Text = "Number 14: " .. #names .. " of " .. size
				within.Names.Text = table.concat(names, #names > 4 and ", " or "\n")
				within.Time.Text = gone and "Hold on" or left and "Leaving in " .. left or ""
				map.Depot["Go" .. k].Go.Enabled = me:GetAttribute("Van") == k and not gone
			end
			together.Best.Text = record("quiz", "Who was that") .. "\n" .. record("cups", "Find the key")
			task.wait(0.25)
		end
	end)

	function out.rattle(seconds) -- the road under the van
		if GuiService.ReducedMotionEnabled then return end
		local start = os.clock()
		RunService:BindToRenderStep("Rattle", Enum.RenderPriority.Camera.Value + 3, function()
			local t = os.clock() - start
			if t > seconds then RunService:UnbindFromRenderStep("Rattle") return end
			local k = 0.006 * math.min(1, t)
			camera.CFrame *= ANG(math.noise(t * 14, 2) * k, 0, math.noise(t * 11, 6) * k)
		end)
	end
	function out.labels(touch)
		local keyed = ui.keyed
		keyed(shopButton, "Shop", "B", "Up")
		shopButton.BackgroundTransparency, shopButton.BackgroundColor3 = touch and 0.45 or 1, Color3.new()
		shopButton.Size, shopButton.Position = touch and UDim2.fromOffset(62, 62) or UDim2.fromOffset(100, 40), touch and UDim2.new(1, -92, 0.72, 0) or UDim2.new(1, -142, 1, -6)
		keyed(shopClose, "Put it back", "Q", "B", "6a5346")
		keyed(quizLeave, "Leave", "Q", "B")
		keyed(cupsLeave, "Leave", "Q", "B")
		shopButton.Visible = ui.open() == nil
		keyed(howButton, "Help", "H", "Down")
		howButton.BackgroundTransparency, howButton.BackgroundColor3 = touch and 0.45 or 1, Color3.new()
		howButton.Size, howButton.Position = touch and UDim2.fromOffset(62, 62) or UDim2.fromOffset(90, 40), touch and UDim2.new(1, -164, 0.72, 0) or UDim2.new(1, -246, 1, -6)
		howButton.Visible = ui.open() == nil
		out.how.labels()
	end
	function out.refresh()
		refreshShop()
		if State:GetAttribute("Phase") ~= "Lobby" and (ui.open() == "quiz" or ui.open() == "cups") then ui.show(nil) end
		if me:GetAttribute("Lantern") then ui.torch.Range, ui.torch.Angle, ui.torch.Brightness = 78, 98, 4 end
	end
	return out
end
