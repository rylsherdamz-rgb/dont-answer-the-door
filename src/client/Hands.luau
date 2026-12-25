-- What you hold. Yours are drawn in front of the camera; everyone else's are fixed to their character's hands.
local Players = game:GetService("Players")
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB
local up, across = ANG(0, 0, math.pi / 2), ANG(0, math.pi / 2, 0) -- a cylinder standing up; one pointing ahead

-- Each thing is built around the grip, with -Z pointing ahead. add(size, cframe, color, material, shape, glow)
local THINGS = {
	flashlight = function(add)
		add(V3(1.15, 0.26, 0.26), CF(0, 0, -0.1) * across, rgb(30, 32, 36), M.Metal, "Cylinder")
		for i = 0, 2 do add(V3(0.05, 0.28, 0.28), CF(0, 0, 0.18 - i * 0.12) * across, rgb(58, 60, 66), M.Metal, "Cylinder") end
		add(V3(0.34, 0.42, 0.42), CF(0, 0, -0.76) * across, rgb(44, 46, 52), M.Metal, "Cylinder")
		add(V3(0.06, 0.46, 0.46), CF(0, 0, -0.92) * across, rgb(150, 152, 158), M.Metal, "Cylinder")
		add(V3(0.04, 0.36, 0.36), CF(0, 0, -0.945) * across, rgb(255, 244, 214), M.Neon, "Cylinder", true)
		add(V3(0.09, 0.05, 0.16), CF(0, 0.15, -0.36), rgb(176, 58, 46), M.SmoothPlastic)
	end,
	lantern = function(add)
		add(V3(0.5, 0.06, 0.06), CF(0, 0, 0), rgb(128, 96, 52), M.Metal)
		for _, x in { -0.25, 0.25 } do add(V3(0.05, 0.5, 0.05), CF(x, -0.24, 0), rgb(128, 96, 52), M.Metal) end
		add(V3(0.1, 0.6, 0.6), CF(0, -0.48, 0) * up, rgb(98, 72, 40), M.Metal, "Cylinder")
		add(V3(0.5, 0.4, 0.4), CF(0, -0.76, 0) * up, rgb(255, 214, 140), M.Neon, "Cylinder", true)
		for i = 0, 3 do add(V3(0.04, 0.54, 0.04), ANG(0, i * math.pi / 2 + 0.78, 0) * CF(0.28, -0.76, 0), rgb(98, 72, 40), M.Metal) end
		add(V3(0.14, 0.64, 0.64), CF(0, -1.08, 0) * up, rgb(98, 72, 40), M.Metal, "Cylinder")
	end,
	phone = function(add) -- the handset from the kitchen wall
		add(V3(0.2, 1.1, 0.2), CF(0, 0, 0), rgb(146, 38, 34), M.SmoothPlastic)
		for _, y in { -0.52, 0.52 } do
			add(V3(0.26, 0.42, 0.42), CF(0, y, 0.12) * across, rgb(146, 38, 34), M.SmoothPlastic, "Cylinder")
			add(V3(0.04, 0.32, 0.32), CF(0, y, 0.26) * across, rgb(40, 14, 14), M.SmoothPlastic, "Cylinder")
		end
		for i = 0, 6 do add(V3(0.05, 0.16, 0.16), CF(0.02 * i, -0.78 - i * 0.08, 0.1 + (i % 2) * 0.05) * up, rgb(30, 30, 32), M.SmoothPlastic, "Cylinder") end
	end,
	dishes = function(add) -- a stack from the table
		for i = 0, 3 do
			add(V3(0.05, 1.05, 1.05), CF(0, 0.08 + i * 0.09, -0.34) * up, rgb(196, 188, 172), M.SmoothPlastic, "Cylinder")
			add(V3(0.055, 0.7, 0.7), CF(0, 0.085 + i * 0.09, -0.34) * up, rgb(150, 172, 178), M.SmoothPlastic, "Cylinder")
		end
		add(V3(0.32, 0.3, 0.3), CF(0.1, 0.54, -0.34) * up, rgb(168, 92, 80), M.SmoothPlastic, "Cylinder")
	end,
	table = function(add)
		add(V3(0.06, 1.1, 1.1), CF(0, 0.08, -0.34) * up, rgb(200, 192, 176), M.SmoothPlastic, "Cylinder")
		add(V3(0.065, 0.76, 0.76), CF(0, 0.085, -0.34) * up, rgb(168, 72, 66), M.SmoothPlastic, "Cylinder")
		add(V3(0.07, 0.66, 0.66), CF(0, 0.088, -0.34) * up, rgb(200, 192, 176), M.SmoothPlastic, "Cylinder")
		add(V3(0.05, 0.03, 0.62), CF(-0.12, 0.14, -0.34) * ANG(0, 0.12, 0), rgb(186, 188, 192), M.Metal)
		add(V3(0.05, 0.03, 0.62), CF(0.1, 0.14, -0.34) * ANG(0, -0.12, 0), rgb(186, 188, 192), M.Metal)
	end,
	laundry = function(add)
		add(V3(1.3, 0.6, 0.9), CF(0.35, 0.1, -0.4), rgb(150, 112, 70), M.Wood)
		add(V3(1.42, 0.1, 1.02), CF(0.35, 0.42, -0.4), rgb(120, 86, 52), M.Wood)
		add(V3(1.1, 0.34, 0.7), CF(0.3, 0.5, -0.4) * ANG(0, 0.1, 0.06), rgb(190, 184, 172), M.Fabric)
		add(V3(0.7, 0.24, 0.6), CF(0.5, 0.68, -0.44) * ANG(0, -0.3, -0.08), rgb(126, 146, 160), M.Fabric)
	end,
	plant = function(add) -- the watering can
		add(V3(0.7, 0.66, 0.66), CF(0, -0.42, -0.25) * up, rgb(92, 126, 112), M.Metal, "Cylinder")
		add(V3(0.08, 0.08, 0.62), CF(0, 0, -0.18), rgb(70, 98, 88), M.Metal)
		for _, z in { -0.48, 0.1 } do add(V3(0.08, 0.2, 0.08), CF(0, -0.06, z), rgb(70, 98, 88), M.Metal) end
		add(V3(0.74, 0.13, 0.13), CF(0, -0.38, -0.8) * ANG(0.62, 0, 0) * across, rgb(92, 126, 112), M.Metal, "Cylinder")
		add(V3(0.08, 0.32, 0.32), CF(0, -0.16, -1.12) * ANG(0.62, 0, 0) * across, rgb(70, 98, 88), M.Metal, "Cylinder")
	end,
	cat = function(add) -- a tin of cat food
		add(V3(0.44, 0.52, 0.52), CF(0, 0.12, -0.24) * up, rgb(178, 74, 58), M.SmoothPlastic, "Cylinder")
		add(V3(0.18, 0.53, 0.53), CF(0, 0.12, -0.24) * up, rgb(238, 226, 200), M.SmoothPlastic, "Cylinder")
		for _, y in { -0.11, 0.35 } do add(V3(0.04, 0.54, 0.54), CF(0, y, -0.24) * up, rgb(170, 172, 176), M.Metal, "Cylinder") end
	end,
	bin = function(add) -- a tied rubbish bag, hanging from the fist
		add(V3(0.2, 0.34, 0.2), CF(0, -0.02, 0), rgb(34, 36, 38), M.Fabric)
		add(V3(0.5, 0.5, 0.5), CF(0, -0.32, 0), rgb(34, 36, 38), M.SmoothPlastic, "Ball")
		add(V3(1.05, 1.05, 1.05), CF(0, -0.8, 0), rgb(40, 42, 44), M.SmoothPlastic, "Ball")
	end,
	mop = function(add)
		add(V3(3.4, 0.12, 0.12), CF(0, 0.3, 0) * up, rgb(150, 112, 70), M.Wood, "Cylinder")
		add(V3(0.14, 0.3, 0.3), CF(0, 1.95, 0) * up, rgb(120, 122, 124), M.Metal, "Cylinder")
		for i = 0, 7 do add(V3(0.13, 0.62, 0.13), CF(0, 2.05, 0) * ANG(0, i * math.pi / 4, 0) * CF(0.2, 0.12, 0) * ANG(0, 0, -0.5), rgb(196, 190, 174), M.Fabric) end
	end,
	post = function(add) -- a handful of envelopes
		for i = 0, 2 do add(V3(0.62, 0.03, 0.94), CF(0.03 * i, 0.03 + i * 0.04, -0.34) * ANG(0, i * 0.16 - 0.16, 0), rgb(214 - i * 14, 202 - i * 14, 174 - i * 10), M.SmoothPlastic) end
		add(V3(0.13, 0.03, 0.15), CF(0.26, 0.135, -0.62) * ANG(0, 0.16, 0), rgb(150, 44, 44), M.SmoothPlastic)
	end,
	tea = function(add)
		add(V3(0.05, 0.86, 0.86), CF(0, 0.03, -0.3) * up, rgb(222, 214, 196), M.SmoothPlastic, "Cylinder")
		add(V3(0.4, 0.5, 0.5), CF(0, 0.25, -0.3) * up, rgb(222, 214, 196), M.SmoothPlastic, "Cylinder")
		add(V3(0.02, 0.42, 0.42), CF(0, 0.45, -0.3) * up, rgb(104, 58, 30), M.SmoothPlastic, "Cylinder")
		add(V3(0.2, 0.24, 0.07), CF(0.3, 0.26, -0.3), rgb(222, 214, 196), M.SmoothPlastic)
	end,
}

THINGS.latch = function() end -- an empty hand, reaching for a window

local function piece(size, cf, color, material, shape, parent)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material, p.CFrame = size, color, material or M.SmoothPlastic, cf
	if shape then p.Shape = Enum.PartType[shape] end
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = false, false, false, false, true
	p.Parent = parent
	return p
end
local function build(kind)
	local m = Instance.new("Model")
	m.Name = kind
	THINGS[kind](function(size, cf, color, material, shape, glow) piece(size, cf, color, material, shape, m):SetAttribute("Glow", glow) end)
	m.WorldPivot = CF()
	return m
end
local Hands = {}
local camera = workspace.CurrentCamera
local view = Instance.new("Folder")
view.Name, view.Parent = "Hands", workspace
local slots = {} -- "right" and "left": what is in each hand, and how far it has been raised
local look, bob = CF(), 0
local shown = {}

local FLAT = { dishes = true, table = true, laundry = true, cat = true, post = true, tea = true } -- carried on an open palm
local function raise(side, kind) -- a hand, a sleeve and the thing in it
	local m = build(kind)
	local flip = side == "left" and -1 or 1
	local tone, cloth = rgb(84, 54, 36), rgb(58, 66, 60) -- worn leather gloves
	local palm = kind == "phone" and CF(0.04, 0, 0.1) or FLAT[kind] and CF(0, -0.12, 0) or CF(0, -0.05, 0.02)
	piece(V3(0.44, 0.44, 0.44), palm, tone, M.Leather, "Ball", m)
	if kind == "latch" then -- open, fingers up
		for i = 0, 3 do
			local x, long = -0.21 + i * 0.14, 0.4 + (i == 1 and 0.05 or i == 2 and 0.08 or i == 0 and -0.06 or 0)
			piece(V3(long, 0.14, 0.14), palm * CF(x, 0.3, -0.04) * ANG(-0.25, 0, (1.5 - i) * 0.07) * up, tone, M.Leather, "Cylinder", m)
			piece(V3(0.2, 0.13, 0.13), palm * CF(x * 1.12, 0.36 + long / 2, -0.16) * ANG(-0.9, 0, 0) * up, tone, M.Leather, "Cylinder", m)
		end
		piece(V3(0.36, 0.15, 0.15), palm * CF(0.3, 0.08, -0.06) * ANG(0, 0, 0.7), tone, M.Leather, "Cylinder", m)
	elseif FLAT[kind] then -- flat on the palm, thumb over the rim
		piece(V3(0.34, 0.14, 0.5), palm * CF(0, 0.02, -0.26), tone, M.Leather, nil, m)
		piece(V3(0.3, 0.12, 0.12), palm * CF(0.18 * flip, 0.18, -0.12) * ANG(0, 0.9 * flip, 0), tone, M.Leather, "Cylinder", m)
	else -- fingers wrapped round it
		for i = 0, 3 do piece(V3(0.32, 0.17, 0.17), CF(-0.02 * flip, kind == "phone" and 0.18 - i * 0.12 or -0.02, kind == "phone" and -0.1 or 0.16 - i * 0.12) * (kind == "phone" and CF() or ANG(0, 0, 0.35 * flip)), tone, M.Leather, "Cylinder", m) end
		piece(V3(0.3, 0.13, 0.13), CF(-0.14 * flip, 0.12, 0.02) * across, tone, M.Leather, "Cylinder", m)
	end
	local wrist = palm.Position
	local elbow = wrist + (kind == "latch" and V3(-0.75, -0.9, 1) or V3(0.42 * flip, -0.85, 1.25))
	local arm = CFrame.lookAt(wrist, elbow)
	piece(V3(0.5, 0.27, 0.27), arm * CF(0, 0, -0.2) * across, tone, M.Leather, "Cylinder", m)
	piece(V3(1.5, 0.42, 0.42), arm * CF(0, 0, -1.05) * across, cloth, M.Fabric, "Cylinder", m).Name = "Sleeve"
	piece(V3(0.12, 0.48, 0.48), arm * CF(0, 0, -0.34) * across, cloth:Lerp(Color3.new(), 0.25), M.Fabric, "Cylinder", m)
	m.WorldPivot = CF()
	for _, p in m:GetChildren() do p.Anchored = true end
	m:ScaleTo(0.66)
	local fill = Instance.new("PointLight") -- just enough to see your own hand by
	fill.Range, fill.Brightness, fill.Color, fill.Shadows, fill.Parent = 3, 0.1, rgb(255, 226, 190), false, m:GetChildren()[1]
	m.Parent = view
	return m
end
local HOLD = { -- where each thing sits in front of the camera
	flashlight = CF(0.72, -0.62, -1.3) * ANG(0.07, 0.07, 0), lantern = CF(0.78, -0.32, -1.6), phone = CF(1.02, -0.3, -1.3) * ANG(0.1, 0.55, -0.25),
	dishes = CF(-0.72, -0.72, -1.4) * ANG(0.2, 0, 0), table = CF(-0.72, -0.72, -1.4) * ANG(0.35, 0, 0), laundry = CF(-0.75, -0.78, -1.45) * ANG(0.15, 0, 0), plant = CF(-0.8, -0.42, -1.45) * ANG(0, -0.25, 0), cat = CF(-0.7, -0.58, -1.35),
	bin = CF(-0.85, -0.2, -1.5), mop = CF(-0.8, -0.5, -1.4) * ANG(-0.25, 0, 0.12), post = CF(-0.66, -0.6, -1.3) * ANG(0.35, 0.1, 0), tea = CF(-0.7, -0.62, -1.35),
}
local function slot(side, kind, dt)
	local s = slots[side]
	if s and s.kind ~= kind then -- lower the old thing before raising the new one
		s.up = math.max(s.up - dt * 5, 0)
		if s.up <= 0 then s.model:Destroy() slots[side], s = nil, nil end
	elseif s then s.up = math.min(s.up + dt * 4, 1) end
	if not s and kind and THINGS[kind] then
		s = { kind = kind, up = 0, model = raise(side, kind) }
		slots[side] = s
	end
	return s
end
local WALLS = RaycastParams.new()
WALLS.FilterType, WALLS.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace:WaitForChild("Map") }
local pull = 0 -- drawn back towards you when there is a wall in front, so nothing you hold goes into it
-- Every frame: put your own things in front of the camera
function Hands.update(dt, right, left, speed)
	local cf = camera.CFrame
	look = look:Lerp(cf.Rotation, 1 - math.exp(-dt * 14)) -- hands trail a little behind the eyes
	bob += dt * math.min(speed, 24) * 0.62
	local walk = math.clamp(speed / 14, 0, 1.3)
	local lag = cf.Rotation:ToObjectSpace(look)
	local rx, ry = lag:ToOrientation()
	local wall = workspace:Raycast(cf.Position, cf.LookVector * 2.7, WALLS)
	pull += ((wall and math.clamp(2.7 - wall.Distance, 0, 1.2) or 0) - pull) * (1 - math.exp(-dt * 16))
	if Hands.reaching then left = nil end -- that hand is busy
	for side, kind in { right = right or false, left = left or false } do
		local s = slot(side, kind or nil, dt)
		if s then
			local down = (1 - s.up) ^ 2
			local t = os.clock()
			local sway = CF(math.sin(bob) * 0.035 * walk, -math.abs(math.cos(bob)) * 0.045 * walk + math.sin(t * 1.4) * 0.008 - down * 1.5, 0)
			s.model:PivotTo(cf * ANG(math.clamp(rx, -0.25, 0.25) * 0.6, math.clamp(ry, -0.25, 0.25) * 0.6, 0) * sway * CF(0, -pull * 0.25, pull) * HOLD[s.kind] * ANG(-down * 0.7, 0, 0))
		end
	end
end
local arm -- your left arm, stretched out to a window
function Hands.reach(window, point) -- in front of the eyes but in line with the point, so that it seems to touch it
	Hands.reaching = window
	if not window then
		if arm then arm.model:Destroy() arm = nil end
		return
	end
	arm = arm or { model = raise("left", "latch"), at = camera.CFrame * CF(-0.9, -1.6, -1.2) }
	local cf, to = camera.CFrame, point - camera.CFrame.Position
	local want = cf.Position + to.Unit * math.min(to.Magnitude, 2.5)
	arm.at = cf.Rotation + arm.at.Position:Lerp(want, 0.35)
	arm.model:PivotTo(arm.at)
	local sleeve, shoulder = arm.model.Sleeve, cf * V3(-1.5, -1.75, -0.5)
	local from = arm.at.Position + (shoulder - arm.at.Position).Unit * 0.3
	sleeve.Size = V3((shoulder - from).Magnitude, 0.24, 0.24)
	sleeve.CFrame = CFrame.lookAt(from:Lerp(shoulder, 0.5), shoulder) * across
end
function Hands.front() -- where the light leaves the torch
	local s = slots.right
	return s and s.kind == "flashlight" and s.model:GetPivot() * CF(0, 0, -0.7) or nil
end

-- What the others are holding
local function dressPlayer(p)
	local c = p.Character
	local want = { RightHand = p:GetAttribute("Torch") and (p:GetAttribute("Lantern") and "lantern" or "flashlight") or nil, LeftHand = p:GetAttribute("Carry") }
	if p:GetAttribute("Ghost") or p:GetAttribute("Hidden") then want = {} end
	shown[p] = shown[p] or {}
	for _, hand in { "RightHand", "LeftHand" } do
		local now = shown[p][hand]
		local limb = c and (c:FindFirstChild(hand) or c:FindFirstChild(hand == "RightHand" and "Right Arm" or "Left Arm"))
		if now and (now.kind ~= want[hand] or now.limb ~= limb) then now.model:Destroy() shown[p][hand] = nil now = nil end
		if not now and limb and want[hand] and THINGS[want[hand]] then
			local m = build(want[hand])
			local at = limb.CFrame * CF(0, -limb.Size.Y / 2 + 0.1, 0) * (hand == "RightHand" and CF() or CF())
			m:PivotTo(CFrame.lookAlong(at.Position, c:GetPivot().LookVector))
			for _, part in m:GetChildren() do
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = limb, part, part
				if part:GetAttribute("Glow") then
					local l = Instance.new("SpotLight")
					l.Range, l.Angle, l.Brightness, l.Color = 40, 65, 2.5, rgb(255, 240, 214)
					l.Face = want[hand] == "lantern" and Enum.NormalId.Front or Enum.NormalId.Right
					l.Parent = part
				end
			end
			m.Parent = view
			shown[p][hand] = { kind = want[hand], limb = limb, model = m }
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, p in Players:GetPlayers() do if p ~= Players.LocalPlayer then dressPlayer(p) end end
	end
end)
Players.PlayerRemoving:Connect(function(p)
	for _, s in shown[p] or {} do s.model:Destroy() end
	shown[p] = nil
end)
return Hands
