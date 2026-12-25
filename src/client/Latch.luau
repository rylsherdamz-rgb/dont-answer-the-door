-- The windows that can be locked. Each has a lower half that slides and a brass latch in the middle.
-- Something outside works it up a little at a time; whoever holds the button pushes it down and turns the latch.
-- The server says what is going on through attributes on the window, so everybody sees the same thing.
local RunService = game:GetService("RunService")
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, rgb = Enum.Material, Color3.fromRGB
local TRIM, BRASS = rgb(222, 212, 190), rgb(176, 134, 62)
local across = ANG(0, math.pi / 2, 0)
local OPEN = math.rad(78) -- how far round the latch stands when it is undone

return function(ui) -- { map, me, Config, Hands }
	local shelf = Instance.new("Folder")
	shelf.Name, shelf.Parent = "Latches", workspace

	local function part(size, color, material, shape)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Anchored = size, color, material, true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		if shape then p.Shape = Enum.PartType.Cylinder end
		p.TopSurface, p.BottomSurface, p.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, shelf
		return p
	end
	local function noise(spot, id, volume, speed)
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.PlaybackSpeed, s.RollOffMaxDistance, s.Parent = id, volume, speed, 70, spot
		return s
	end

	local function make(w)
		local out, glass = w:WaitForChild("Outside").WorldCFrame, nil
		for _, g in ui.map:WaitForChild("Shell"):GetChildren() do
			if g.Name == "Glass" and ((g.Position - out.Position) * V3(1, 0, 1)).Magnitude < 5 then glass = g end
		end
		if not glass then return end
		local at = CF(glass.Position) * out.Rotation -- ahead (-Z) is into the room
		local wide, high = math.max(glass.Size.X, glass.Size.Z), glass.Size.Y / 2
		local sash, turning = {}, {}
		local function slide(size, cf, ...) sash[part(size, ...)] = cf end
		slide(V3(wide, 0.34, 0.24), CF(0, 0, -0.3), TRIM, M.SmoothPlastic)
		slide(V3(wide, 0.4, 0.24), CF(0, 0.35 - high, -0.3), TRIM, M.SmoothPlastic)
		for _, s in { -1, 1 } do
			slide(V3(0.32, high, 0.24), CF(s * (wide / 2 - 0.16), 0.15 - high / 2, -0.3), TRIM, M.SmoothPlastic)
			slide(V3(0.7, 0.12, 0.2), CF(s * wide / 4, 0.36 - high, -0.5), BRASS, M.Metal) -- to lift it by
		end
		slide(V3(0.2, high, 0.2), CF(0, 0.15 - high / 2, -0.3), TRIM, M.SmoothPlastic)
		slide(V3(0.1, 0.62, 0.62), CF(-0.3, 0.02, -0.46) * across, BRASS, M.Metal, true) -- what the latch turns on
		local catch = {}
		for _, c in { { V3(0.16, 0.5, 0.3), CF(0.52, 0.02, -0.5) }, { V3(0.16, 0.16, 0.46), CF(0.52, -0.2, -0.56) }, { V3(0.16, 0.3, 0.1), CF(0.52, -0.09, -0.75) } } do
			local p = part(c[1], BRASS:Lerp(Color3.new(), 0.25), M.Metal)
			p.CFrame = at * c[2]
			table.insert(catch, p)
		end
		turning[part(V3(1.05, 0.17, 0.12), BRASS, M.Metal)] = CF(0.45, 0, 0)
		turning[part(V3(0.2, 0.3, 0.3), BRASS, M.Metal, true)] = across
		turning[part(V3(0.3, 0.26, 0.26), rgb(40, 34, 32), M.SmoothPlastic, true)] = CF(1, 0, -0.1) * across

		local lift, turn, shake, last, held = 0, OPEN, 0, nil, false
		local creak, click, thud = noise(w, ui.Config.Sounds.Creak, 0.7, 1.5), noise(w, ui.Config.Sounds.Click, 1.6, 0.7), noise(w, ui.Config.Sounds.Slam, 0.9, 1.3)
		local still = false
		return function(dt)
			local state, since, by = w:GetAttribute("State"), w:GetAttribute("Since") or 0, w:GetAttribute("Holder")
			local now = workspace:GetServerTimeNow()
			if state == last and state == nil and still then return end -- nothing is happening here
			if state ~= last then
				if state == "locked" then
					click:Play()
					thud:Play()
					shake = 1
				elseif last == "locked" and state == nil then creak:Play() -- it is an old latch and never holds for long
				elseif state == "in" then shake = 1.6 end
				last = state
			end
			local wantLift, wantTurn, quick = 0, OPEN, 7
			if state == "rattle" then
				local a = math.clamp((now - since) / ui.Config.WindowTime, 0, 1)
				local beat = (now - since) % 1.2 / 1.2 -- a heave with every blow on the glass
				wantLift = 0.12 + a * math.min(1.3, high - 0.7) + math.max(0, 1 - beat * 3) * 0.28
				shake = math.max(shake, (1 - beat) * 0.5)
				if by then
					local p = math.clamp((now - (w:GetAttribute("Held") or now)) / (w:GetAttribute("HoldTime") or 2), 0, 1)
					if not held then creak:Play() end
					wantLift *= math.clamp(1 - p / 0.45, 0, 1) -- first down, then across
					local t = math.clamp((p - 0.45) / 0.5, 0, 1)
					wantTurn, quick = OPEN * (1 - t * t * 0.86), 16
				end
			elseif state == "locked" then wantTurn, quick = 0, 30
			elseif state == "in" then wantLift, quick = high - 0.25, 20 end
			held = by ~= nil
			local k = 1 - math.exp(-dt * quick)
			lift += (wantLift - lift) * k
			turn += (wantTurn - turn) * k
			shake = math.max(0, shake - dt * 2.6)
			still = state == nil and math.abs(lift) < 0.004 and math.abs(turn - OPEN) < 0.004 and shake == 0
			if still then lift, turn = 0, OPEN end
			local t = os.clock()
			local frame = at * CF(math.sin(t * 61) * 0.035 * shake, lift + math.sin(t * 47) * 0.03 * shake, 0) * ANG(0, 0, math.sin(t * 53) * 0.008 * shake)
			for p, cf in sash do p.CFrame = frame * cf end
			local pin = frame * CF(-0.3, 0.02, -0.6) * ANG(0, 0, turn)
			for p, cf in turning do p.CFrame = pin * cf end
			if by == ui.me.UserId and state == "rattle" or state == "locked" and ui.Hands.reaching == w and now - since < 0.45 then
				local p = state == "locked" and 1 or math.clamp((now - (w:GetAttribute("Held") or now)) / (w:GetAttribute("HoldTime") or 2), 0, 1)
				local press, knob = (frame * CF(1.6, 0, -0.5)).Position, (pin * CF(1.1, 0, -0.25)).Position - V3(0, 0.12, 0)
				ui.Hands.reach(w, press:Lerp(knob, math.clamp((p - 0.36) / 0.12, 0, 1)))
			elseif ui.Hands.reaching == w then ui.Hands.reach(nil) end
		end
	end

	local all = {}
	for _, w in ui.map:WaitForChild("Windows"):GetChildren() do
		if w:FindFirstChild("Lock") then table.insert(all, make(w)) end
	end
	RunService:BindToRenderStep("Latches", Enum.RenderPriority.Camera.Value + 2, function(dt)
		for _, step in all do step(dt) end
	end)
end
