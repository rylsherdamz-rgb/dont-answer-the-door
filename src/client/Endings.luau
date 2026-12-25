-- The last scenes. Every ending is acted out, shot by shot, on each player's own screen, by copies of the players, Edith and the neighbours.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Collection = game:GetService("CollectionService")
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles

local Endings = {}
Endings.SHOTS = { -- from, look at, to, look at
	e_in = { V3(1.6, 6.3, -1), V3(0, 5.4, -20), V3(1.3, 6, -6), V3(0, 5.4, -20) },
	e_clock = { V3(3.2, 6.4, 5), V3(-0.4, 6.6, 19), V3(1.6, 6.5, 10), V3(-0.2, 7.4, 19) },
	e_meet = { V3(4.9, 6.4, -3), V3(-0.6, 5, -8.5), V3(4.7, 6, -4.6), V3(-0.8, 5.2, -8.5) },
	e_porch = { V3(-15, 6.5, -46), V3(0, 5, -27), V3(-10, 5.5, -45), V3(0, 5, -30) },
	e_leave = { V3(7, 5.4, -58), V3(0, 5, -28), V3(9, 4.8, -66), V3(0, 4, -46) },
	e_wait = { V3(-8.5, 5.6, -36), V3(0, 4.8, -28), V3(-6.5, 5.4, -35), V3(0, 4.8, -29) },
	e_lane = { V3(3.4, 7.2, -26), V3(0, 3, -46), V3(3.6, 8, -26), V3(3, 3, -74) },
	e_step = { V3(4.4, 4.4, -37.5), V3(0, 1.8, -31), V3(3.2, 4.6, -37.5), V3(0, 3.4, -28) },
	e_smile = { V3(0, 5.4, -40), V3(0, 5.2, -29), V3(0, 5.5, -34.2), V3(0, 5.4, -29) },
	e_booth = { V3(9, 6.2, -63), V3(14, 4.8, -78), V3(11, 5.4, -69), V3(14.2, 4.8, -78) },
	e_gone = { V3(6, 6, -66), V3(14, 4.6, -78), V3(4, 6.5, -68), V3(30, 4, -84) },
	e_dark = { V3(3.4, 6.6, 8), V3(-4.4, 5.2, 1), V3(1.4, 5.9, 5), V3(-4.4, 5.4, 1) },
	e_run = { V3(1.2, 6, -19.6), V3(0, 4.8, 6), V3(0.8, 5.2, -20.4), V3(0, 4.8, 0) },
	e_hall = { V3(1.2, 6.2, 12), V3(0, 5.2, -8), V3(0.6, 5.8, 15.5), V3(0, 5.6, 0) },
	e_after = { V3(6, 5.4, -52), V3(0, 5.2, -28), V3(5, 5.2, -45), V3(0, 5.2, -29) },
}

local LETTER = { "vale1pie", "pip1parcel", "reed1clipboard", "sam1toolbox", "nell1flowers", "moss1candle" }

-- ui: map, Looks, State, play, stop, door, talk
function Endings.new(ui)
	local map, Looks = ui.map, ui.Looks
	local ground = RaycastParams.new()
	ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
	local cast, moves, hidden, running, step = {}, {}, {}, {}, nil
	local clock, dawn = 0, nil
	local out = { on = false }

	local function floorAt(p) -- what they stand on
		local hit = workspace:Raycast(V3(p.X, p.Y + 0.5, p.Z), V3(0, -9, 0), ground)
		return hit and hit.Position.Y or p.Y - 3
	end
	local function stand(source, name, at, face)
		if not source then return nil end
		local m = source:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") then d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = d.Name == "HumanoidRootPart", false, false, false, 0
			end
		end
		local girth, root = m:FindFirstChild("Girth"), m:FindFirstChild("HumanoidRootPart")
		if girth then girth:Destroy() end
		if not root then m:Destroy() return nil end
		m.Name, m.PrimaryPart = name, root
		local h = m:FindFirstChildOfClass("Humanoid")
		if h then h.DisplayDistanceType, h.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, false end
		m:PivotTo(CFrame.lookAt(at, V3(face.X, at.Y, face.Z)))
		m.Parent = workspace
		Collection:AddTag(m, "Rig")
		table.insert(cast, m)
		return m
	end
	local function look(name, at, face, as) return stand(Looks:FindFirstChild(name), as or "Actor", at, face) end
	local function players(spots, face) -- copies of everyone who is playing
		local list = {}
		for i, p in Players:GetPlayers() do
			local c = p.Character
			if not c or not spots[i] then continue end
			c.Archivable = true
			local m = stand(c, "Player", spots[i], face)
			if m then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency == 0.75 then d.Transparency = 0 end -- nobody is a ghost any more
					if d:IsA("Tool") then d:Destroy() end
				end
				m:SetAttribute("High", (c.HumanoidRootPart.Position.Y - floorAt(c.HumanoidRootPart.Position)))
				local h = c:FindFirstChildOfClass("Humanoid")
				if h then m:SetAttribute("High", h.HipHeight + c.HumanoidRootPart.Size.Y / 2) end
				table.insert(list, m)
			end
		end
		return list
	end
	local function high(m) return m:GetAttribute("High") or 3 end
	local function settle(m) local p = m:GetPivot() m:PivotTo(CF(p.X, floorAt(p.Position) + high(m), p.Z) * p.Rotation) end
	local function walk(m, points, speed, after) -- from one place to the next, turning as they go
		if m then moves[m] = { points = points, speed = speed, at = 1, after = after } end
	end
	local function turn(m, to, rate) if m then moves[m] = { face = to, rate = rate or 5 } end end
	local function remove(m)
		if not m then return end
		moves[m] = nil
		local i = table.find(cast, m)
		if i then table.remove(cast, i) end
		m:Destroy()
	end
	local function wipe() for _, m in table.clone(cast) do remove(m) end end
	local function candles(n)
		for i = 1, 3 do
			local f = map.Hall:FindFirstChild("Flame" .. i)
			if f then f.Transparency = i <= n and 0 or 1 f.PointLight.Enabled = i <= n end
		end
	end
	local function lamps(on)
		for _, l in Collection:GetTagged("HouseLight") do l.Enabled = on end
		for _, b in Collection:GetTagged("HouseBulb") do b.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic end
	end
	local function flicker(then_)
		for _, lag in { 0.09, 0.07, 0.18 } do lamps(false) task.wait(lag) lamps(true) task.wait(0.06) end
		lamps(false)
		then_()
		task.wait(0.15)
		lamps(true)
	end
	local function sun(from, to, seconds) clock = from dawn = { from, to, os.clock(), seconds } end
	local function become(m, name) -- the face it was wearing comes off
		local at = m:GetPivot()
		remove(m)
		local t = look(name, at.Position, at.Position + at.LookVector, "Monster")
		if t then t:SetAttribute("Stare", true) end
		return t
	end
	local GATE, DOOR = V3(0, 3, -62), V3(0, 4, -27)
	local function edithIn() -- up to the door, and in
		sun(0, 0, 1)
		lamps(true)
		local e = look("edith", V3(0, 4, -31), V3(0, 4, 0))
		task.wait(0.5)
		ui.door(true)
		task.wait(0.8)
		walk(e, { V3(0, 4, -13) }, 7)
		return e
	end
	local function goodbye(waves) -- the players leave the house, and nothing comes after them
		wipe()
		lamps(true)
		sun(6.1, 7.2, 8)
		if waves then
			local e = look("edith", V3(2.8, 4, -28.6), V3(2.8, 4, -60))
			if e then task.delay(2.6, function() if e.Parent then ui.talk(3, e) end end) end
		end
		ui.door(true)
		local team = players({ V3(-0.9, 4, -17), V3(1.1, 4, -14.6), V3(-0.9, 4, -12), V3(1.1, 4, -9.6) }, V3(0, 4, -40))
		for i, m in team do
			local side = i % 2 == 0 and 1.2 or -1.2
			walk(m, { V3(side * 0.7, 4, -24), V3(side, 4, -33), V3(side, 3, -58), V3(side * 6, 3, -82) }, 6.4)
		end
	end

	local acts = {}
	acts.home = { shots = { "e_in", "e_meet", "e_gone", "e_leave" }, play = {
		function() edithIn() end,
		function()
			wipe()
			ui.door(false)
			local e = look("edith", V3(0, 4, -13), V3(0, 4, 0))
			local team = players({ V3(-1.6, 4, -3.4), V3(1.4, 4, -2.8), V3(-2.4, 4, -0.6), V3(0.6, 4, 0) }, V3(0, 4, -12))
			walk(e, { V3(0, 4, -8.6) }, 4, function() ui.talk(4, e) end)
			for _, m in team do settle(m) end
		end,
		function() -- the thing with her face hangs up and goes
			wipe()
			local e = look("caller", V3(14.5, 3.1, -78.2), V3(13.1, 3.1, -77.1))
			if not e then return end
			e:SetAttribute("Still", true)
			task.wait(2.2)
			local at = e:GetPivot()
			remove(e)
			ui.play("Click")
			e = look("edith", at.Position, V3(6, 3, -70))
			task.wait(1)
			walk(e, { V3(13, 3, -74.2), V3(24, 3, -83), V3(62, 3, -88) }, 7)
		end,
		function() goodbye(true) end,
	} }
	acts.full = { shots = { "e_in", "e_clock", "e_meet", "e_leave" }, play = {
		acts.home.play[1],
		function()
			wipe()
			local e = look("edith", V3(2, 4, 4), V3(0, 4, 19))
			walk(e, { V3(1.4, 4, 14.6) }, 4.5, function() turn(e, V3(-0.1, 4, 19)) end)
		end,
		function()
			acts.home.play[2]()
		end,
		function()
			goodbye(true)
			for i, who in LETTER do -- the whole lane has come
				local side = i % 2 == 0 and 1 or -1
				local m = look(who, V3(side * (4.2 + (i // 3) * 0.9), 4, -30 - ((i - 1) // 2) * 5.4), V3(0, 4, -26))
				if m then settle(m) task.delay(2.4 + i * 0.5, function() if m.Parent then ui.talk(2.2, m) end end) end
			end
		end,
	} }
	acts.taken = { shots = { "e_in", "e_hall", "e_booth" }, play = {
		function()
			local e = edithIn()
			task.wait(3.4)
			flicker(function() ui.play("Sting") become(e, "mimic") end)
			ui.door(false)
			ui.play("Slam")
		end,
		function() -- it walks down the hall, and each candle goes out as it passes
			wipe()
			candles(3)
			lamps(false)
			local m = look("mimic", V3(0, 4, -13), V3(0, 4, 10), "Monster")
			local team = players({ V3(-1.4, 4, -4), V3(1.4, 4, -3), V3(-1.6, 4, -0.5), V3(1.6, 4, 0.5) }, V3(0, 4, 30))
			for i, p in team do walk(p, { V3((i % 2 == 0 and 1 or -1) * 2.6, 4, 9), V3((i % 2 == 0 and 1 or -1) * 9, 4, 11) }, 13) end
			walk(m, { V3(0, 4, 9.4) }, 3.1)
			for i = 1, 3 do task.wait(1.7) candles(3 - i) ui.play("Whisper") end
			if m and m.Parent then m:SetAttribute("Stare", true) end
			task.wait(0.8)
			ui.play("Screech")
		end,
		function() -- somebody new is on the phone
			wipe()
			candles(0)
			local team = players({ V3(14.5, 3.1, -78.2) }, V3(13.1, 3.1, -77.1))
			local you = team[1]
			if not you then return end
			settle(you)
			you:SetAttribute("Still", true)
			ui.play("Ring")
			task.wait(3.4)
			turn(you, V3(10, 3, -68), 2)
		end,
	} }
	acts.porch = { shots = { "e_wait", "e_lane", "e_step", "e_leave" }, play = {
		function()
			lamps(true)
			ui.door(false)
			look("edith", V3(0, 4, -29.5), V3(0, 4, 0))
			sun(0, 6.2, 8)
		end,
		function()
			wipe()
			sun(6.2, 6.4, 8)
			local e = look("edith", V3(0, 4, -31), V3(0, 4, 0))
			task.wait(0.9)
			walk(e, { V3(0, 3, -58), V3(8, 3, -80), V3(50, 3, -86) }, 6)
		end,
		function()
			wipe()
			sun(6.4, 6.8, 8)
			for i = -1, 1 do -- three candles on the step
				local p = Instance.new("Part")
				p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Anchored, p.CanCollide = Enum.PartType.Cylinder, V3(1.1, 0.42, 0.42), CF(i * 0.9, 1.55, -32) * ANG(0, 0, math.pi / 2), Color3.fromRGB(236, 224, 196), Enum.Material.SmoothPlastic, true, false
				p.Name, p.Parent = "StepCandle", workspace
				table.insert(cast, p)
			end
			task.wait(1.6)
			ui.door(true)
			task.wait(0.7)
			local team = players({ V3(-0.8, 4, -18), V3(1, 4, -16.4), V3(-1, 4, -14), V3(1, 4, -12) }, V3(0, 4, -40))
			for i, m in team do walk(m, { V3(({ -0.8, 1.4, -2.4, 2.8 })[i], 4, ({ -28.4, -27.6, -26.4, -25.8 })[i]) }, 6) end
		end,
		function() goodbye(false) end,
	} }
	acts.booth = { shots = { "e_smile", "e_booth", "e_porch", "e_leave" }, play = {
		function()
			lamps(true)
			ui.door(false)
			sun(0, 0, 1)
			local e = look("edith", V3(0, 4, -29.5), V3(0, 4, -60))
			if not e then return end
			e:SetAttribute("Still", true)
			task.wait(4)
			flicker(function() ui.play("Sting") e = become(e, "smiler") end)
			task.wait(1.1)
			flicker(function() remove(e) end)
		end,
		function()
			wipe()
			ui.play("Ring")
			task.wait(4)
			ui.play("Ring")
		end,
		function() -- she walks home
			wipe()
			ui.stop("Ring")
			sun(5.9, 6.7, 8)
			ui.door(true)
			local e = look("edith", V3(0, 3, -60), V3(0, 3, -20))
			walk(e, { V3(0, 3, -40), V3(0, 4, -33.4) }, 5.4, function() ui.talk(3, e) end)
			local team = players({ V3(-1.2, 4, -20), V3(1.2, 4, -18.4), V3(-1.2, 4, -16), V3(1.2, 4, -14) }, V3(0, 4, -40))
			for i, m in team do walk(m, { V3(({ -1.2, 1.4, -3, 3.2 })[i], 4, ({ -28.6, -28, -27, -26.4 })[i]) }, 5) end
		end,
		function() goodbye(true) end,
	} }
	acts.dark = { shots = { "e_dark", "e_run", "e_after", "e_booth" }, play = {
		function()
			wipe()
			sun(0, 0, 1)
			lamps(true)
			ui.door(false)
			for i = 1, 3 do candles(4 - i) task.wait(1.5) end
			candles(0)
			ui.play("Whisper")
			flicker(function() end)
			lamps(false)
		end,
		function() -- they nearly make it
			wipe()
			candles(0)
			lamps(true)
			local team = players({ V3(-1.6, 4, 9), V3(1.6, 4, 10.4), V3(-1, 4, 13), V3(1.4, 4, 14.4) }, V3(0, 4, -20))
			for i, m in team do walk(m, { V3((i % 2 == 0 and 1.3 or -1.3), 4, -15.5 + i * 1.3) }, 9.5) end
			ui.play("Heartbeat")
			task.wait(0.9)
			local m = look("mimic", V3(0, 4, 17), V3(0, 4, -20), "Monster")
			walk(m, { V3(0, 4, -8) }, 7.6)
			local c = look("crawler", V3(-3.4, 4, 17), V3(0, 4, -20), "Monster")
			walk(c, { V3(-3, 4, -5) }, 7.2)
			task.wait(2.3)
			for _, lag in { 0.3, 0.12, 0.4, 0.1, 0.25 } do lamps(false) task.wait(0.12) lamps(true) task.wait(lag) end
			ui.play("Screech")
			lamps(false)
			ui.play("Slam")
			ui.stop("Heartbeat")
			wipe()
		end,
		function() -- by morning they are on the porch, looking at the lane, and none of them blinks
			wipe()
			sun(0, 5.4, 9)
			ui.door(true)
			local team = players({ V3(-1.7, 4, -29), V3(1.7, 4, -29), V3(-4.4, 4, -28), V3(4.4, 4, -28) }, V3(0, 4, -70))
			for _, m in team do settle(m) m:SetAttribute("Still", true) end
			look("smiler", V3(0, 4, -19.5), V3(0, 4, -70), "Monster")
		end,
		function()
			wipe()
			ui.door(false)
			sun(0, 0, 1)
			local e = look("caller", V3(14.5, 3.1, -78.2), V3(13.1, 3.1, -77.1))
			if e then e:SetAttribute("Still", true) end
			ui.play("Ring")
			task.wait(3.6)
			ui.stop("Ring")
			ui.play("Click")
			if e and e.Parent then ui.talk(5, e) end
		end,
	} }

	function out.shots(id) return acts[id] and acts[id].shots end
	local function frame(dt)
		if dawn then clock = dawn[1] + (dawn[2] - dawn[1]) * math.clamp((os.clock() - dawn[3]) / dawn[4], 0, 1) end
		Lighting.ClockTime = clock
		for _, p in Players:GetPlayers() do -- the real ones stay out of the picture
			for _, d in p.Character and p.Character:GetDescendants() or {} do
				if d:IsA("BasePart") or d:IsA("Decal") then if hidden[d] == nil then hidden[d] = true end d.LocalTransparencyModifier = 1 end
			end
		end
		for _, name in { "Edith", "Guest", "You", "Visitor", "Wanderer", "Leaving" } do -- and so does whoever the server has put there
			for _, m in workspace:GetChildren() do
				if m.Name == name then for _, d in m:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then hidden[d] = true d.LocalTransparencyModifier = 1 elseif d:IsA("SurfaceGui") and d.Enabled then hidden[d] = "gui" d.Enabled = false end end end
			end
		end
		for m, go in moves do
			if not m.Parent then moves[m] = nil continue end
			local at = m:GetPivot()
			local to = go.face or go.points[go.at]
			local flat = (to - at.Position) * V3(1, 0, 1)
			local far = flat.Magnitude
			local rot = far > 0.05 and at.Rotation:Lerp(CFrame.lookAt(Vector3.zero, flat), math.min(1, dt * (go.rate or 7))) or at.Rotation
			local p = at.Position
			if go.points then
				p += flat.Unit * (far > 0.01 and math.min(far, go.speed * dt) or 0)
				if far <= go.speed * dt + 0.02 then
					go.at += 1
					if not go.points[go.at] then moves[m] = nil if go.after then task.spawn(go.after) end end
				end
			end
			local y = floorAt(p) + high(m)
			p = V3(p.X, at.Y + (y - at.Y) * math.min(1, dt * 10), p.Z)
			if p == p then m:PivotTo(CF(p) * rot) end
		end
	end
	function out.start(id, i) -- one shot; what the last one left standing stays, unless this one clears it
		if not acts[id] then return end
		if not out.on then
			out.on = true
			clock = Lighting.ClockTime
			step = RunService.PreRender:Connect(frame)
		end
		for _, t in running do pcall(task.cancel, t) end
		table.clear(running)
		local f = acts[id].play[i]
		if f then table.insert(running, task.spawn(function()
			local ok, why = pcall(f)
			if not ok then warn("Last scene: " .. tostring(why)) end
		end)) end
	end
	function out.stop(id) -- everything back to how the server has it
		if not out.on then return end
		out.on = false
		for _, t in running do pcall(task.cancel, t) end
		table.clear(running)
		wipe()
		if step then step:Disconnect() step = nil end
		for d, was in hidden do if d.Parent then if was == "gui" then d.Enabled = true else d.LocalTransparencyModifier = 0 end end end
		table.clear(hidden)
		dawn = nil
		ui.stop("Ring") ui.stop("Heartbeat")
		ui.door(false)
		candles(ui.State:GetAttribute("Candles") or 0)
		lamps(ui.State:GetAttribute("Power") == true)
		Lighting.ClockTime = (id == "taken" or id == "dark") and 0 or 7.3
	end
	return out
end
return Endings
