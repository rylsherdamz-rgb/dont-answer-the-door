-- Moves every visitor and monster on this player's screen: Roblox's own walks and idles, with the arms, head and crawling added on top.
local RunService = game:GetService("RunService")
local Collection = game:GetService("CollectionService")
local CF, ANG, rad = CFrame.new, CFrame.Angles, math.rad
local Motion = {}
local WALLS = RaycastParams.new()
WALLS.FilterType, WALLS.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace:WaitForChild("Map") }

-- Animation ids, all from Roblox's avatar packs, and the ground speed each walk was made for
local PERSON = { idle = 10921259953, walk = 10921269718, pace = 9 }
local OLD = { idle = 10921101664, walk = 10921111375, pace = 8 }
local CLIPS = {
	vale = OLD, edith = OLD,
	mimic = { idle = 10921344533, walk = 616163682, pace = 13 }, -- the Zombie run
	smiler = { idle = 10921330408, walk = 10921336997, pace = 16 }, -- the Werewolf run
	crawler = { idle = 10921344533, walk = 10921355261, pace = 9 }, -- only when it stands up at a window
	long = { idle = 10921344533, walk = 10921355261, pace = 9 },
}
local talking, speaker = 0, nil -- "speaker" is the one whose mouth moves; nil means whoever is at the door
function Motion.talk(seconds, who) talking, speaker = os.clock() + seconds, who end
local function speaks(m) return os.clock() < talking and (speaker == m or speaker == nil and m.Name == "Visitor") end
-- Footsteps for the thing in the house, low and heavy
local function thud(m, s)
	if not s.step_ then
		s.step_ = Instance.new("Sound")
		s.step_.SoundId, s.step_.PlaybackSpeed, s.step_.Volume = "rbxasset://sounds/action_jump_land.mp3", 0.55, 1.4
		s.step_.RollOffMinDistance, s.step_.RollOffMaxDistance, s.step_.Parent = 9, 75, s.root
	end
	s.step_.PlaybackSpeed = 0.5 + math.random() * 0.12
	s.step_:Play()
end

local rigs = {}
local function add(m)
	if rigs[m] or not m:IsDescendantOf(workspace) then return end
	local root, human = m:WaitForChild("HumanoidRootPart", 5), m:WaitForChild("Humanoid", 5)
	if not root or not human or rigs[m] then return end
	local s = { root = root, at = m:GetPivot().Position, speed = 0, step = 0, seed = math.random() * 50, look = 0, nod = 0, wantLook = 0, wantNod = 0, turnAt = 0, talk = 0, joints = {} }
	for _, j in m:GetDescendants() do if j:IsA("AnimationConstraint") then s.joints[j.Name] = j end end
	s.jaw = {} -- the pieces that move when it opens its mouth, and which way they go
	for _, p in m:GetChildren() do
		local way = ({ LowTooth = CF(0, -0.26, 0.03), Slit = CF(), FangL = CF(-0.13, 0, 0), FangR = CF(0.13, 0, 0) })[p.Name]
		local w = way and p:FindFirstChildWhichIsA("Weld")
		if w then table.insert(s.jaw, { weld = w, rest = w.C0, way = way, mesh = p:FindFirstChildOfClass("SpecialMesh") }) end
	end
	do
		local clips, animator = CLIPS[m:GetAttribute("Look")] or PERSON, human:FindFirstChildOfClass("Animator") or Instance.new("Animator", human)
		local function load(id)
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. id
			local t = animator:LoadAnimation(a)
			t.Looped = true
			return t
		end
		s.idle, s.walk, s.pace = load(clips.idle), load(clips.walk), clips.pace
		s.idle.Priority, s.walk.Priority = Enum.AnimationPriority.Idle, Enum.AnimationPriority.Movement
		s.idle:Play(0)
		s.idle.TimePosition = math.random() * 2
	end
	rigs[m] = s
	m.Destroying:Once(function() rigs[m] = nil end)
end
for _, m in Collection:GetTagged("Rig") do task.spawn(add, m) end
Collection:GetInstanceAddedSignal("Rig"):Connect(add)

local function length(m, side, limb, last) return m[side .. "Upper" .. limb].Size.Y * 0.86, m[side .. "Lower" .. limb].Size.Y * 0.86 + m[side .. last].Size.Y * 0.5 end
-- On all fours, belly down, knees and elbows up like a spider
local function crawl(m, s, now)
	local j = s.joints
	local up, low = length(m, "Left", "Leg", "Foot")
	local arm, fore = length(m, "Left", "Arm", "Hand")
	local go = math.clamp(s.speed / 4, 0, 1)
	local h = math.min(2.5, (arm + fore) * 0.86) + math.sin(s.step * 2) * 0.09 * go
	local feet = m:GetAttribute("Feet") or 3
	j.Root.Transform = CF(0, h - feet, 0) * ANG(rad(-88) + math.sin(s.step * 2) * 0.05 * go, math.sin(s.step) * 0.1 * go, math.sin(s.step) * 0.16 * go)
	j.Waist.Transform = ANG(rad(-6), 0, -math.sin(s.step) * 0.14 * go)
	local bend = math.acos(math.clamp(h / (up + low), 0.2, 1))
	local crook = math.acos(math.clamp(h / (arm + fore), 0.2, 1))
	for _, side in { "Left", "Right" } do
		local out = side == "Left" and -1 or 1
		local swing = math.sin(s.step + (side == "Left" and 0 or math.pi))
		local lift = math.max(0, math.cos(s.step + (side == "Left" and 0 or math.pi))) * go
		j[side .. "Hip"].Transform = ANG(0, 0, out * 0.6) * ANG(rad(90) + bend + swing * 0.4 * go + lift * 0.25, 0, 0)
		j[side .. "Knee"].Transform = ANG(-bend * 2 - lift * 0.5, 0, 0)
		j[side .. "Ankle"].Transform = ANG(bend, 0, 0)
		j[side .. "Shoulder"].Transform = ANG(0, 0, out * 0.62) * ANG(rad(90) - crook - swing * 0.45 * go + lift * 0.2, 0, 0)
		j[side .. "Elbow"].Transform = ANG(crook * 2 + lift * 0.45, 0, 0)
		j[side .. "Wrist"].Transform = ANG(rad(70), 0, 0)
	end
	if now > s.turnAt then s.turnAt, s.nod, s.look = now + 0.05 + math.random() * 0.35, (math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.9 end -- jerks, never smooth
	j.Neck.Transform = ANG(rad(78) + s.nod, 0, s.look)
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for m, s in rigs do
		if not m:IsDescendantOf(workspace) then continue end
		local j = s.joints
		local at = m:GetPivot().Position
		local gone = ((at - s.at) * Vector3.new(1, 0, 1)).Magnitude
		s.at = at
		if gone < 3 then s.speed += (gone / math.max(dt, 0.001) - s.speed) * math.min(1, dt * 8) end
		local stride = math.floor(s.step / math.pi)
		s.step += math.min(s.speed, 20) * dt * 0.95 * (m.Name == "Monster" and not m:GetAttribute("Crawl") and 0.62 or 1)
		if m.Name == "Monster" and s.speed > 2 and math.floor(s.step / math.pi) ~= stride then thud(m, s) end
		if #s.jaw > 0 then
			local want = speaks(m) and 0.35 + math.abs(math.noise(now * 7, s.seed)) * 1.3 or m:GetAttribute("Stare") and 1 or 0
			s.open = (s.open or 0) + (want - (s.open or 0)) * math.min(1, dt * 16)
			for _, t in s.jaw do
				if t.mesh then t.mesh.Scale = Vector3.new(1 + s.open * 0.95, 1, 1) else t.weld.C0 = CF(t.way.Position * s.open) * t.rest end
			end
		end
		if m:GetAttribute("Crawl") and m.Name ~= "Climber" then
			if s.idle.IsPlaying then s.idle:Stop(0) end
			crawl(m, s, now)
			continue
		end
		if m.Name == "Climber" then -- pressed to the window, both hands clawing at the glass
			if s.idle.IsPlaying then s.idle:Stop(0) end
			if now > s.turnAt then s.turnAt, s.nod, s.look = now + 0.06 + math.random() * 0.6, (math.random() - 0.5) * 0.3, (math.random() - 0.5) * 0.9 end
			for _, x in j do x.Transform = CF() end
			j.Neck.Transform = ANG(s.nod, s.look * 0.5, s.look * 0.6)
			for _, side in { "Left", "Right" } do
				local claw = math.sin(now * 9 + (side == "Left" and 0 or 2.4)) * 0.2
				j[side .. "Shoulder"].Transform, j[side .. "Elbow"].Transform = ANG(rad(24) + claw, 0, 0), ANG(rad(144) - claw, 0, 0)
			end
			continue
		end
		if not s.idle.IsPlaying then s.idle:Play(0.2) end -- it has just stood up
		local moving = s.speed > 0.6
		if moving ~= s.walk.IsPlaying then if moving then s.walk:Play(0.25) else s.walk:Stop(0.35) end end
		if moving then s.walk:AdjustSpeed(math.clamp(s.speed / s.pace, 0.3, 1.8)) end
		local still = m:GetAttribute("Still") -- the Smiler and Edith never fidget
		if still then s.idle:AdjustSpeed(0) end
		for _, x in j do
			local pose = x:GetAttribute("Pose")
			if pose then x.Transform = pose * ANG(math.sin(now * 1.9 + s.seed) * 0.015, 0, 0) end
		end
		if m.Name == "Monster" then -- the head is never quite steady
			if now > s.turnAt then s.turnAt, s.nod, s.look = now + 0.06 + math.random() * 0.5, (math.random() - 0.5) * 0.35, (math.random() - 0.5) * 0.9 end
			if m:GetAttribute("Stare") then -- its head goes right over on one side
				s.tilt = (s.tilt or 0) + ((m:GetAttribute("Look") == "long" and 0.7 or 1.05) - (s.tilt or 0)) * math.min(1, dt * 5)
				j.Neck.Transform = ANG(-0.1, 0, s.tilt)
				for _, side in { "Left", "Right" } do j[side .. "Shoulder"].Transform *= ANG(0.15, 0, (side == "Left" and -1 or 1) * 0.35) end
				continue
			end
			s.tilt = 0
			j.Neck.Transform *= ANG(s.nod, s.look * 0.6, s.look * 0.5)
			-- reaching for you, but the arms fold in close to a wall and never go through it
			local arm = m.LeftUpperArm.Size.Y + m.LeftLowerArm.Size.Y + m.LeftHand.Size.Y
			local hit = workspace:Spherecast(m.UpperTorso.Position, 0.8, s.root.CFrame.LookVector * (arm + 0.5), WALLS)
			local want = hit and math.clamp((hit.Distance - 1) / arm, 0, 1) or 1
			s.room = (s.room or 1) + (want - (s.room or 1)) * math.min(1, dt * (want < (s.room or 1) and 14 or 4))
			if moving or s.room < 0.95 then
				local fold = 1 - s.room
				for _, side in { "Left", "Right" } do
					local out = side == "Left" and -1 or 1
					j[side .. "Shoulder"].Transform = ANG(rad(62 - 74 * fold) + math.sin(s.step + out) * 0.3 * s.room, 0, out * 0.12 * s.room)
					j[side .. "Elbow"].Transform = ANG(rad(26 + 122 * fold) + math.sin(s.step * 1.3 + out) * 0.2 * s.room, 0, 0)
				end
			end
			continue
		end
		if still then continue end
		-- People look about while they wait, and nod and gesture while they talk
		if now > s.turnAt then
			local away = math.random() < 0.55
			s.turnAt = now + 1.2 + math.random() * 2.6
			s.wantLook, s.wantNod = away and (math.random() - 0.5) * 1.1 or 0, away and (math.random() - 0.6) * 0.25 or 0
		end
		local ease, calm = math.min(1, dt * 5), moving and 0 or 1
		s.talk += ((speaks(m) and 1 or 0) - s.talk) * ease
		s.look += (s.wantLook * calm * (1 - s.talk) - s.look) * ease
		s.nod += (s.wantNod * calm * (1 - s.talk) - s.nod) * ease
		j.Neck.Transform *= ANG(s.nod + math.sin(now * 8.5) * 0.06 * s.talk, s.look, math.sin(now * 3.1) * 0.05 * s.talk)
		if s.talk > 0.02 and not j.LeftShoulder:GetAttribute("Pose") then
			local lift = s.talk * (0.5 + math.sin(now * 3.3) * 0.14)
			j.LeftShoulder.Transform *= ANG(lift, 0, -0.12 * s.talk)
			j.LeftElbow.Transform *= ANG(lift * 1.7 + math.sin(now * 5.3) * 0.2 * s.talk, 0, 0)
		end
	end
end)

return Motion
