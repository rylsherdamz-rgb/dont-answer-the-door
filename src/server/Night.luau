-- Runs the whole game on the server: lobby, knocks, choices, hunts and morning.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Collection = game:GetService("CollectionService")
local Pathfinding = game:GetService("PathfindingService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local shared_ = RS:WaitForChild("DoorGame")
local Config = require(shared_:WaitForChild("Config"))
local Story = require(shared_:WaitForChild("Story"))
local Rigs = require(script.Parent:WaitForChild("Rigs"))
local map = workspace:WaitForChild("Map")
local D, H = map.Door, map.Hall
local rides = { pip = map.Street.Van, reed = map.Street.PoliceCar } -- parked outside only while their owner visits
local function park(who) for k, car in rides do car.Parent = k == who and map.Street or nil end end
park(nil)

local function new(class, name)
	local x = Instance.new(class)
	x.Name, x.Parent = name, shared_
	return x
end
local Act, Tell = new("RemoteEvent", "Act"), new("RemoteEvent", "Tell")
local State = new("Folder", "State")
local cast = new("Folder", "Cast") -- the woman who jumps out
game:GetService("ServerStorage"):WaitForChild("DoorPeople"):WaitForChild("crone"):Clone().Parent = cast
-- Finished characters for each player's own screen: the hall game, and the faces that jump out
do
	local looks = new("Folder", "Looks")
	local function keep(name, ...)
		local m = Rigs.build(...)
		Collection:RemoveTag(m, "Rig")
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true end end
		m.Name, m.Parent = name, looks
	end
	for _, look in { "mimic", "smiler", "long", "crawler", "edith" } do keep(look, look) end
	keep("caller", "edith", nil, "phone")
	for who, person in Config.People do
		for w = 1, 2 do for _, item in person.items do keep(who .. w .. item, who, item, nil, w) end end
	end
end
local rng = Random.new()

local visit -- the visitor at the door; its secrets never leave the server
local plan, log, clues = {}, {}, {}
local shield, safeUntil, clockNow, level = false, 0, 0, 1
local files, streak = {}, 0 -- tonight's number and outfit for each person
local eventing = false -- a random event is going on
local hunting = false
local speedUntil = 0
local inNight = false -- this server is running the house, not the depot
local run = 0 -- goes up whenever a night starts or ends, so old timers stop
local kept = { chores = 0, all = 0, wrong = 0 } -- how the house was looked after, over all the nights won
local guests, force = {}, {} -- neighbours in the last scene; choices forced by a test
local breach, attacking, callsLeft, calling = false, false, 0, false
local intruder -- something that has just got in, and is already standing in the house
local hint -- the last odd thing said on the radio

local function set(k, v) State:SetAttribute(k, v) end
local function get(k) return State:GetAttribute(k) end
local function caption(text, who) if who then Tell:FireClient(who, "caption", text) else Tell:FireAllClients("caption", text) end end
local function sound(name) Tell:FireAllClients("sound", name) end
local function voice(who, words, at, mix) Tell:FireAllClients("voice", who, words, at, mix) end -- "at" is a model in the world
local function any(t) return t[math.random(#t)] end
local function timeText(m)
	local h = math.floor(m / 60)
	return string.format("%d:%02d", h == 0 and 12 or h, math.floor(m % 60))
end
local function setClock(m)
	clockNow = m
	local t = timeText(m)
	set("Clock", t .. " AM")
	H.ClockFace.SurfaceGui.Time.Text = t
end
local function rootOf(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function ready(p) return p.Presence == Enum.PlayerPresence.Connected and rootOf(p) ~= nil end
local function near(p, part, dist)
	local r = rootOf(p)
	return r and (r.Position - part.Position).Magnitude < (dist or 13)
end
local function living(p) return not p:GetAttribute("Ghost") end

local function clue(text)
	if table.find(clues, text) then return end
	table.insert(clues, text)
	Tell:FireAllClients("clues", clues)
end
local function clearClues()
	table.clear(clues)
	Tell:FireAllClients("clues", clues)
end

local function setCandles(n)
	set("Candles", n)
	for i = 1, 3 do
		local f = H["Flame" .. i]
		f.Transparency = i <= n and 0 or 1
		f.PointLight.Enabled = i <= n
	end
end
-- Each room has its own switch. A lamp is on when the power is, its room is, and nothing has put the lights out.
local LIT_ROOMS = { "Hall", "Living room", "Kitchen", "Bedroom", "Utility room" }
local lit, darkened, lamps = {}, false, {}
for _, tag in { "HouseLight", "HouseBulb" } do
	for _, d in Collection:GetTagged(tag) do
		local at = (d:IsA("Light") and d.Parent or d).Position
		lamps[d] = at.Z < -22 and "Porch" or math.abs(at.X) < 6 and "Hall" or at.X < 0 and (at.Z < 0 and "Living room" or "Bedroom") or at.Z < 0 and "Kitchen" or "Utility room"
	end
end
local function relight()
	local left = {}
	for d, room in lamps do
		local on = get("Power") == true and not darkened and lit[room]
		if d:IsA("Light") then d.Enabled = on else d.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic end
	end
	for _, room in LIT_ROOMS do
		if lit[room] then table.insert(left, room) end
		map.Switches[room].Switch.ActionText = lit[room] and "Switch off" or "Switch on"
	end
	set("Lit", table.concat(left, ", "))
end
local function allLit()
	darkened = false
	for _, room in LIT_ROOMS do lit[room] = true end
	lit.Porch = true
	relight()
end
local function setPower(on)
	set("Power", on)
	relight()
	map.Utility.FuseStation.Fuse.Enabled = not on
end
for _, room in LIT_ROOMS do
	lit[room] = true
	local s = map.Switches[room].Switch
	s.Triggered:Connect(function(p)
		if p:GetAttribute("Ghost") then return end
		Tell:FireAllClients("sound", "Click")
		lit[room] = not lit[room]
		relight()
		s.Enabled = false -- so the words on the prompt change with it
		task.delay(0.3, function() s.Enabled = true end)
	end)
end
lit.Porch = true
-- LOOSE THINGS -------------------------------------------------------------
local homes, shoved = {}, {}
for _, p in Collection:GetTagged("Loose") do homes[p] = p.CFrame end
local function tidy() -- everything goes back where it belongs
	for p, at in homes do
		if p.Parent then p.AssemblyLinearVelocity, p.AssemblyAngularVelocity, p.CFrame = Vector3.zero, Vector3.zero, at end
	end
end
local function shove(from, reach) -- throws aside whatever is in its way
	for p in homes do
		local away = p.Position - from
		if p.Parent and away.Magnitude < reach and os.clock() > (shoved[p] or 0) then
			shoved[p] = os.clock() + 1.5
			local flat = away * Vector3.new(1, 0, 1)
			flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.xAxis
			p:ApplyImpulse((flat * math.random(12, 22) + Vector3.new(0, math.random(8, 14), 0)) * p.AssemblyMass)
			p:ApplyAngularImpulse(Vector3.new(math.random(-4, 4), math.random(-4, 4), math.random(-4, 4)) * p.AssemblyMass)
		end
	end
end
task.spawn(function() -- now and then the ball rolls, with nobody near it
	local ball = map.Bedroom:FindFirstChild("Ball")
	while ball do
		task.wait(rng:NextNumber(45, 110))
		if not ball.Parent then return end
		if ball.Position.Y < -20 then tidy() end
		if get("Phase") == "Night" then ball:ApplyImpulse(Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * ball.AssemblyMass * 9) end
	end
end)

-- The thing that took Edith Marlow stands in the phone booth all night, wearing her face. It is only ever still.
local edith
local function placeEdith(where)
	if edith then edith:Destroy() edith = nil end
	if not where then return end
	edith = Rigs.build("edith", nil, where == "booth" and "phone" or nil)
	edith.Name = "Edith"
	edith:SetAttribute("Still", true)
	if where == "booth" then edith:PivotTo(CFrame.lookAt(Vector3.new(14.5, 3.1, -78.2), Vector3.new(13.1, 3.1, -77.1)))
	elseif where == "home" then edith:PivotTo(CFrame.new(-0.6, 4, -29.8)) -- on the porch, looking out at the lane
	elseif where == "hall" then edith:PivotTo(CFrame.lookAt(Vector3.new(0, 4, 13), Vector3.new(0, 4, -20)))
	elseif where == "path" then edith:PivotTo(D.VisitorSpot.CFrame * CFrame.new(0, 3, 16) * CFrame.Angles(0, math.pi, 0))
	else edith:PivotTo(D.VisitorSpot.CFrame * CFrame.new(0, 3, 0)) end
	edith.Parent = workspace
end
local function clearGuests()
	for _, m in guests do m:Destroy() end
	table.clear(guests)
end
-- Everyone waits in the depot, then wakes up in the house
local function send(p, i)
	local lobby = get("Phase") == "Lobby"
	local r = rootOf(p)
	if not r then return end
	r.Anchored = false
	i = (i or 1) - 1
	if lobby then p.Character:PivotTo(CFrame.new((i % 8 - 3.5) * 4, 4, map.Lobby.LobbyFloor.Position.Z - 31 - i // 8 * 4))
	else p.Character:PivotTo(CFrame.new((i % 4 - 1.5) * 3, 4, 7 - i // 4 * 3)) end
end
local function sendAll() for i, p in Players:GetPlayers() do send(p, i) end end
task.spawn(function() -- nobody is ever left behind in the wrong place
	local strayed = {}
	while true do
		task.wait(1)
		local lobby = get("Phase") == "Lobby"
		for i, p in Players:GetPlayers() do
			local r = get("Phase") and rootOf(p)
			local wrong = r and (r.Position.Y < -20 or (r.Position.Z > 400) ~= lobby)
			strayed[p] = wrong and (strayed[p] or 0) + 1 or nil
			if (strayed[p] or 0) >= 3 then strayed[p] = nil send(p, i) end
		end
	end
end)

-- Badges and the endings a player has found. Both are skipped quietly while the game isn't published.
local BadgeService = game:GetService("BadgeService")
local function badge(p, name)
	local id = Config.Badges[name]
	if not id or id == 0 then return end
	task.spawn(function()
		local ok, err = pcall(function() if not BadgeService:UserHasBadgeAsync(p.UserId, id) then BadgeService:AwardBadgeAsync(p.UserId, id) end end)
		if not ok then warn("Badge", name, err) end
	end)
end
local gotStore, store = pcall(function() return game:GetService("DataStoreService"):GetDataStore("Endings") end)
local function mergeEndings(a, b)
	local out = {}
	for _, s in { a or "", b or "" } do for _, id in string.split(s, ",") do if Story.Endings[id] and not table.find(out, id) then table.insert(out, id) end end end
	return table.concat(out, ",")
end
local function loadEndings(p)
	if not gotStore or game.PlaceId == 0 then return end
	local ok, have = pcall(function() return store:GetAsync("p" .. p.UserId) end)
	if ok and type(have) == "string" and p.Parent then p:SetAttribute("Endings", mergeEndings(have, p:GetAttribute("Endings"))) end
end
local function saveEndings(p)
	if not gotStore or game.PlaceId == 0 then return end
	local mine, id = p:GetAttribute("Endings"), p.UserId
	task.spawn(function()
		local ok, err = pcall(function() store:UpdateAsync("p" .. id, function(old) return mergeEndings(old, mine), { id } end) end)
		if not ok then warn("Couldn't save endings:", err) end
	end)
end
-- The shop. Things bought with Robux are kept as spares until they're used, and saved, so none are lost.
local Market = game:GetService("MarketplaceService")
local gotShop, shopStore = pcall(function() return game:GetService("DataStoreService"):GetDataStore("Shop") end)
local spares = {} -- what players hold, only when saving isn't available in Studio
local function showSpares(p, held) for _, thing in Config.Shop do p:SetAttribute("Have_" .. thing.id, held and held[thing.id] or 0) end end
local function changeSpares(userId, change) -- change(record) returns true to keep what it did
	local kept
	local function apply(old)
		old = type(old) == "table" and old or {}
		old.held, old.done = old.held or {}, old.done or {}
		kept = change(old)
		return kept and old or nil, { userId }
	end
	local ok, now
	if gotShop and game.PlaceId ~= 0 then ok, now = pcall(function() return shopStore:UpdateAsync("p" .. userId, apply) end) end
	if not ok and RunService:IsStudio() then -- tests can't save, so remember it for this session only
		now = apply(spares[userId])
		spares[userId], ok = now or spares[userId], true
	end
	local p = Players:GetPlayerByUserId(userId)
	if ok and kept and p then showSpares(p, now.held) end
	return ok == true, kept
end
local function loadShop(p)
	showSpares(p, nil)
	if gotShop and game.PlaceId ~= 0 then
		local ok, have = pcall(function() return shopStore:GetAsync("p" .. p.UserId) end)
		if ok and type(have) == "table" and p.Parent then showSpares(p, have.held) end
	end
	if Config.Lantern.pass ~= 0 then
		local ok, owns = pcall(function() return Market:UserOwnsGamePassAsync(p.UserId, Config.Lantern.pass) end)
		if ok and owns then p:SetAttribute("Lantern", true) end
	end
end
Market.PromptGamePassPurchaseFinished:Connect(function(p, pass, bought)
	if bought and pass == Config.Lantern.pass and pass ~= 0 then p:SetAttribute("Lantern", true) end
end)
local function grant(receipt)
	local thing
	for _, t in Config.Shop do if t.product ~= 0 and t.product == receipt.ProductId then thing = t end end
	if not thing then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local id = tostring(receipt.PurchaseId)
	local ok = changeSpares(receipt.PlayerId, function(r)
		if table.find(r.done, id) then return true end -- already given
		r.held[thing.id] = (r.held[thing.id] or 0) + 1
		table.insert(r.done, id)
		while #r.done > 200 do table.remove(r.done, 1) end
		return true
	end)
	return ok and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
end
Market.ProcessReceipt = grant

local function setPeep(on) D.DoorStation.Peep.Enabled = on end

local function freeze(p, cf)
	local r = rootOf(p)
	if not r then return end
	r.Anchored = cf ~= nil
	if cf then p.Character:PivotTo(cf) end
end
local function leaveHiding(p)
	local spot = p:GetAttribute("Hidden")
	if not spot then return end
	p:SetAttribute("Hidden", nil)
	local back = p:GetAttribute("HideFrom")
	freeze(p, back)
	freeze(p, nil)
end
local function setGhost(p, on)
	leaveHiding(p)
	p:SetAttribute("Ghost", on or nil)
	for _, d in p.Character and p.Character:GetDescendants() or {} do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Name ~= "Girth" then d.Transparency = on and 0.75 or 0 end
	end
end
local function walkSpeeds()
	for _, p in Players:GetPlayers() do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = clockNow < speedUntil and 18 or 14 end
	end
end

local function removeVisitor()
	if not visit then return end
	if visit.model then visit.model:Destroy() end
	if visit.tall then visit.tall:Destroy() end
	visit.model, visit.tall = nil, nil
end

-- PLAN ---------------------------------------------------------------------
local ORDER = { "vale", "pip", "reed", "sam", "nell", "moss" }
local FLAWS = { "story", "story", "item", "list", "number", "next", "wear", "ride" }
local chapter = Story[1]
local function rules() return Config.Nights[math.min(level, #Config.Nights)] end
local function bring(who, item) return Config.People[who].name .. ", bringing " .. Config.Items[item] end
local function nearly(n) -- a number that is easy to mistake for n
	local a, b, c = n // 100, n // 10 % 10, n % 10
	if b ~= c and rng:NextNumber() < 0.6 then return a * 100 + c * 10 + b end
	return a * 100 + b * 10 + (c + rng:NextInteger(1, 8)) % 10
end
local function makePlan()
	for who in Config.People do files[who] = { number = rng:NextInteger(112, 987), wear = rng:NextInteger(1, 2) } end
	local kinds, odd = {}, { "mimic", "smiler", "long" }
	local bad = math.clamp(rules().monsters + rng:NextInteger(-1, 1), 3, Config.Visits - 2) -- never the same number two nights running
	for i = 1, Config.Visits do kinds[i] = i > bad and "human" or i <= 3 and odd[i] or rng:NextNumber() < 0.6 and "mimic" or odd[rng:NextInteger(2, 3)] end
	rng:Shuffle(kinds)
	chapter = Story[level] or Story[rng:NextInteger(1, #Story)]
	-- Once on most nights, one of them comes as the woman who owns the house. The real one is only ever there on the last night.
	local hers
	if level < #Config.Nights and rng:NextNumber() < Config.EdithChance then
		local at = {}
		for i, kind in kinds do if kind == "mimic" and i > 1 then table.insert(at, i) end end
		hers = #at > 0 and at[rng:NextInteger(1, #at)] or nil
	end
	local count, out, eased, last_ = {}, {}, level > 1, nil
	for i, kind in kinds do
		local who -- anybody, in any order: some come three times, some not at all
		repeat who = ORDER[rng:NextInteger(1, #ORDER)] until (count[who] or 0) < 3 and who ~= last_ -- never twice running
		count[who], last_ = (count[who] or 0) + 1, who
		local person = Config.People[who]
		local v = { kind = kind, who = who, listWho = who, time = (i - 1) * 45 + (i > 1 and rng:NextInteger(-12, 12) or 0), wear = files[who].wear, number = files[who].number }
		v.item = person.items[rng:NextInteger(1, 2)]
		v.listed = bring(who, v.item)
		v.hello = person.hello[rng:NextInteger(1, #person.hello)]
		v.mouth = rng:NextNumber() < 0.5 and 0 or 0.5
		local fact = chapter.facts[(i - 1) % 3 + 1]
		v.alibi = fact.ok[rng:NextInteger(1, 2)]
		v.car = person.car ~= nil
		v.rings = kind == "human" or rng:NextNumber() < Config.NoAnswer
		if kind == "mimic" then
			v.flaw = i == hers and "owner" or not eased and "item" or FLAWS[rng:NextInteger(1, #FLAWS)]
			if v.flaw ~= "owner" then eased = true end -- the first Mimic anyone meets is an easy one
			if v.flaw == "ride" and not v.car then v.flaw = "story" end
			if v.flaw == "owner" then -- the list still says who should have come
				local her = Config.People.edith
				v.who, v.item, v.hello, v.wear, v.car = "edith", her.items[rng:NextInteger(1, 2)], any(her.hello), 1, false
				v.why = "Edith has been gone a year. That was only her face."
			elseif v.flaw == "story" then
				v.alibi = fact.lie[rng:NextInteger(1, 2)]
				v.why = "Its story was a lie. " .. fact.say
			elseif v.flaw == "ride" then
				v.car = false
				v.why = "There was no " .. person.car .. " in the street."
			elseif v.flaw == "item" then
				local said = Config.Items[v.item]
				v.item = person.items[1] == v.item and person.items[2] or person.items[1]
				v.why = "The list said " .. said .. ", but it carried " .. Config.Items[v.item] .. "."
			elseif v.flaw == "list" then
				repeat v.listWho = ORDER[rng:NextInteger(1, #ORDER)] until v.listWho ~= who and (not out[i - 1] or out[i - 1].who ~= v.listWho)
				v.listed = bring(v.listWho, Config.People[v.listWho].items[rng:NextInteger(1, 2)])
				v.why = "The list said " .. Config.People[v.listWho].name .. ", not " .. person.name .. "."
			elseif v.flaw == "number" then
				v.number = nearly(v.number)
				v.why = "It said " .. v.number .. ". The real number was " .. files[who].number .. "."
			elseif v.flaw == "next" then
				v.why = "It got the next visitor wrong."
			else
				v.wear = 3 - v.wear
				v.why = "It wore a " .. person.wear[v.wear] .. ". The real one wore a " .. person.wear[3 - v.wear] .. "."
			end
		elseif kind == "smiler" then
			v.why = "It moved closer at every look, and never shifted on camera."
		elseif kind == "long" then
			v.why = "On camera its head was above the porch lamp."
		end
		out[i] = v
	end
	for i, v in out do
		v.gap = (out[i + 1] and out[i + 1].time or 360) - v.time
		local after = out[i + 1] and out[i + 1].listWho
		if v.flaw == "next" then
			local wrong
			repeat wrong = ORDER[rng:NextInteger(1, #ORDER)] until wrong ~= after and wrong ~= v.who
			after = wrong
		end
		v.after = after and "\"I passed " .. Config.People[after].name .. ". They're next.\"" or "\"Nobody. I'm the last one tonight.\""
	end
	return out
end

-- CHORES -------------------------------------------------------------------
local chores = {} -- tonight's jobs: { job, stage }
local function dress(id, stage) -- props that change as a job gets done
	for _, p in map.Chores:GetChildren() do
		if p:GetAttribute("Chore") == id then p.Transparency = stage >= p:GetAttribute("From") and stage <= p:GetAttribute("To") and 0 or 1 end
	end
end
local function choreSpots(on)
	for _, c in Config.Chores do
		local stage = 99
		for _, t in chores do if t.job == c then stage = t.stage end end
		for i in c.steps do map.Chores[c.id .. i].Chore.Enabled = on and i == stage + 1 end
	end
end
local function choreDone() local n = 0 for _, t in chores do if t.stage >= #t.job.steps then n += 1 end end return n end
local function tellChores()
	local lines = {}
	for i, t in chores do lines[i] = t.stage >= #t.job.steps and "*" .. t.job.steps[#t.job.steps] or t.job.steps[t.stage + 1] end
	set("Chores", table.concat(lines, "\n"))
end
local function pickChores()
	for _, p in Players:GetPlayers() do p:SetAttribute("Carry", nil) end
	table.clear(chores)
	local bag = table.clone(Config.Chores)
	rng:Shuffle(bag)
	if level == 5 then -- the last night always sets a place for her
		for i, c in bag do if c.id == "table" then bag[1], bag[i] = bag[i], bag[1] end end
	end
	for at, id in force.jobs or {} do -- tests can ask for certain jobs
		for i, c in bag do if c.id == id then bag[at], bag[i] = bag[i], bag[at] break end end
	end
	for i = 1, force.jobs and #force.jobs or Config.ChoresPerNight[math.clamp(#Players:GetPlayers(), 1, 4)] do chores[i] = { job = bag[i], stage = 0 } end
	for _, c in Config.Chores do dress(c.id, 9) end
	for _, t in chores do dress(t.job.id, 0) end
	tellChores()
	choreSpots(true)
end
for _, c in Config.Chores do
	for i in c.steps do
		map.Chores[c.id .. i].Chore.Triggered:Connect(function(p)
			if not living(p) or hunting or get("Phase") ~= "Night" then return end
			for _, t in chores do
				if t.job == c and t.stage == i - 1 then
					t.stage = i
					dress(c.id, i)
					for _, q in Players:GetPlayers() do if q:GetAttribute("Carry") == c.id then q:SetAttribute("Carry", nil) end end
					if i < #c.steps then p:SetAttribute("Carry", c.id) end -- in their hands until the next step
					tellChores()
					choreSpots(true)
					if i == #c.steps then
						set("Money", (get("Money") or 0) + Config.ChorePay)
						if c.sound then sound(c.sound) end
						caption(c.done)
					end
				end
			end
		end)
	end
end

-- HUNT ---------------------------------------------------------------------
local ROOMS = { Vector3.new(0, 4, -8), Vector3.new(-16, 4, -12), Vector3.new(-13, 4, 9), Vector3.new(0, 4, 13), Vector3.new(15, 4, 10), Vector3.new(14, 4, -15) }
local function sees(monster, p)
	local r = rootOf(p)
	if not r or not living(p) or p:GetAttribute("Hidden") then return false end
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
	local from = monster:GetPivot().Position + Vector3.new(0, 2, 0)
	return workspace:Raycast(from, r.Position + Vector3.new(0, 1, 0) - from, params) == nil
end
-- Someone crouched under a table is hidden from nobody who comes into the room
local spotOf = {} -- which hiding place each player is in
local WALLED = { Wall = true, Wainscot = true, Rail = true }
local function onShow(monster, p)
	local spot = p:GetAttribute("Hidden") and living(p) and spotOf[p]
	local reach = spot and Config.InView[spot.Name]
	if not reach then return false end
	local at = monster:GetPivot()
	local way = (spot.Position - at.Position) * Vector3.new(1, 0, 1)
	if way.Magnitude > reach or way.Magnitude > 4 and way.Unit:Dot(at.LookVector) < 0.25 then return false end -- too far, or behind its back
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
	for _, high in { 5, 2.6 } do -- standing, and bending down to look
		local from = Vector3.new(at.X, high, at.Z)
		local hit = workspace:Raycast(from, spot.Position - from, params)
		if not hit or (hit.Position - spot.Position).Magnitude < 3.4 and not WALLED[hit.Instance.Name] then return true end -- the furniture itself doesn't count as cover
	end
	return false
end
local function wornBy(kind) return kind == "mimic" and visit and visit.kind == "mimic" and visit.who .. (visit.wear or 1) .. visit.item or nil end -- the neighbour it still looks like
local function caught(p, kind)
	Tell:FireClient(p, "caught", kind, wornBy(kind))
	if #Players:GetPlayers() == 1 then
		setCandles(math.max(0, get("Candles") - 1))
		caption("It caught you. Another candle goes out.")
		return true
	end
	setGhost(p, true)
	caption(p.DisplayName .. " was caught. They're a ghost until the next hour.")
	return false
end
local function allGhosts()
	local list = Players:GetPlayers()
	if #list < 2 then return false end
	for _, p in list do if living(p) then return false end end
	return true
end
local function stage(kind, title, line, seconds)
	set("EventTitle", title)
	set("EventLine", line)
	set("EventEnds", workspace:GetServerTimeNow() + seconds)
	set("Event", kind)
end
local function hunt(kind, brief) -- "brief" is a visit of that many seconds, already announced, by something that knows who isn't hiding
	local hit = false
	hunting = true
	local lines, spoke = Config.Growl[kind], 0
	local see, lure, talk, said = any(lines.see), any(Config.Lure), table.clone(lines.hunt), 0
	if #talk > 2 then table.remove(talk, math.random(#talk)) end
	Tell:FireAllClients("ready", kind, { see, "I can hear your heart.", unpack(talk) }) -- so nothing it says comes late
	if kind == "mimic" then Tell:FireAllClients("ready", lure[1], { lure[2] }) end
	placeEdith(nil) -- the booth is empty while something is in the house
	set("Hunt", true)
	setPeep(false)
	local m, already = intruder, intruder ~= nil
	intruder = nil
	if not m then
		m = Rigs.build(kind)
		m.Name = "Monster"
		if kind == "mimic" and visit then Rigs.dressAs(m, visit.who, visit.wear) end -- still in what it stole
		Rigs.haunt(m)
	end
	if already then -- everyone saw it come in. It stands there and lets them run.
		task.wait(2.2) -- the first moments go to the fright
		m:SetAttribute("Stare", true)
		stage("hide", "Run and hide", "It's letting you go first.", Config.HeadStart + 1)
		caption("It's in the house. Hide!")
		local ends = os.clock() + Config.HeadStart + 1
		while os.clock() < ends do -- its head follows whoever is nearest
			local near_, best
			for _, p in Players:GetPlayers() do
				local r = rootOf(p)
				local d = r and living(p) and not p:GetAttribute("Hidden") and (r.Position - m:GetPivot().Position).Magnitude
				if d and d < (best or 40) then near_, best = r, d end
			end
			local at = m:GetPivot()
			if near_ then m:PivotTo(at:Lerp(CFrame.lookAt(at.Position, Vector3.new(near_.Position.X, at.Y, near_.Position.Z)), 0.12)) end
			task.wait(0.05)
		end
		m:SetAttribute("Stare", nil)
		set("Event", nil)
	elseif kind ~= "crawler" and not brief then -- everyone sees the door open
		m:PivotTo(D.VisitorSpot.CFrame * CFrame.new(0, 3, -4))
		m.Parent = workspace
		Tell:FireAllClients("entry")
		task.delay(0.9, voice, kind, any(lines.enter), m)
		task.wait(3)
	end
	if not brief and not already then
		caption("It's coming in. Hide!")
		task.wait(Config.HeadStart + 2) -- the first moments go to the fright
	end
	caption(already and "It's coming." or "It's inside.")
	sound("Sting")
	if not already then
		m:PivotTo(D.HuntSpawn.CFrame * CFrame.new(0, 3, 0))
		m.Parent = workspace
		task.wait(1.5) -- it stops to look around
	end
	local pace = math.min(13.5, Config.HuntSpeed[kind] + (level - 1) * 0.3)
	local human = Rigs.wake(m, pace)
	local sawAt, sniffed, sniffAt, began = -99, false, nil, os.clock()
	local shown = {} -- how long it has been looking straight at each badly hidden player
	spoke = os.clock() - 3
	local function speak(who, words, mix) spoke = os.clock() voice(who, words, m, mix) caption('"' .. words .. '"') end
	local ends, goal, path, step, nextPath = os.clock() + (brief or Config.HuntTime), nil, nil, 1, 0
	while os.clock() < ends do
		local root = m.PrimaryPart
		shove(root.Position - Vector3.new(0, 1.5, 0), 5)
		local target, best = nil, 60
		for _, p in Players:GetPlayers() do
			local r = rootOf(p)
			local dist = r and (r.Position - root.Position).Magnitude or 999
			local seen = dist < best and (sees(m, p) or brief and r and living(p) and not p:GetAttribute("Hidden"))
			p:SetAttribute("Spotted", seen and dist < 16 or nil)
			if seen then target, best = p, dist end
		end
		if target and os.clock() - sawAt > 9 then -- it stops, tilts its head, and then it comes
			speak(kind, see)
			m:SetAttribute("Stare", true)
			human:MoveTo(root.Position)
			human.AutoRotate = false
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(rootOf(target).Position.X, root.Position.Y, rootOf(target).Position.Z))
			task.wait(0.9)
			m:SetAttribute("Stare", nil)
			human.AutoRotate = true
			sound("Screech")
		end
		if target then sawAt = os.clock() end
		human.WalkSpeed = target and pace + 1 or pace * 0.8 -- it runs when it sees you and prowls when it doesn't
		if not target and os.clock() - spoke > 6.5 then
			said += 1
			if kind == "mimic" and said % 2 == 1 then speak(lure[1], lure[2], "almost") else speak(kind, talk[(said - 1) % #talk + 1]) end
		end
		if not target and not sniffed and os.clock() - began > 9 then -- once, it comes right up to where somebody is hiding, and leaves again
			local list = {}
			for _, p in Players:GetPlayers() do if p:GetAttribute("Hidden") and p:GetAttribute("HideFrom") then table.insert(list, p) end end
			if #list > 0 then
				local plain = {} -- the ones anybody could see come first
				for _, p in list do if spotOf[p] and Config.InView[spotOf[p].Name] then table.insert(plain, p) end end
				sniffed = any(#plain > 0 and plain or list)
				sniffAt = sniffed:GetAttribute("HideFrom").Position
			end
		end
		for _, p in Players:GetPlayers() do
			shown[p] = onShow(m, p) and (shown[p] or 0) + 0.1 or nil
			if shown[p] and shown[p] >= 0.6 and typeof(sniffed) ~= "Instance" and p:GetAttribute("HideFrom") then
				sniffed, sniffAt = p, p:GetAttribute("HideFrom").Position
				speak(kind, see)
				caption("It can see you in there. Get out and run!", p)
			end
		end
		if typeof(sniffed) == "Instance" then
			local r = sniffed:GetAttribute("Hidden") and rootOf(sniffed)
			if not r then sniffed = true
			elseif ((sniffAt - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 5 then
				human:MoveTo(root.Position)
				human.AutoRotate = false
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(r.Position.X, root.Position.Y, r.Position.Z))
				m:SetAttribute("Stare", true)
				local open_ = spotOf[sniffed] and Config.InView[spotOf[sniffed].Name]
				if open_ then sound("Screech") else speak(kind, "I can hear your heart.") end
				task.wait(open_ and 1.1 or 3.6)
				m:SetAttribute("Stare", nil)
				human.AutoRotate = true
				local pulled = open_ and sniffed.Parent and sniffed:GetAttribute("Hidden") and living(sniffed) and sniffed
				sniffed, goal, path = true, nil, nil
				if pulled then -- nothing to hide behind: it reaches in
					hit = true
					leaveHiding(pulled)
					local stop = caught(pulled, kind)
					if stop or allGhosts() then break end
				end
			elseif goal ~= sniffAt then goal, path = sniffAt, nil end
		end
		if target then
			goal = rootOf(target).Position
			if best < 4 and sees(m, target) then -- never through a wall
				hit = true
				local stop = caught(target, kind)
				if stop or allGhosts() then break end
				target, goal, path = nil, nil, nil
			end
		elseif not goal or (goal - root.Position).Magnitude < 5 then
			goal, path = ROOMS[rng:NextInteger(1, #ROOMS)], nil
		end
		if goal and (not path or os.clock() > nextPath) then
			nextPath = os.clock() + (target and 0.35 or 1.5)
			local try = Pathfinding:CreatePath({ AgentRadius = 2, AgentHeight = 6, AgentCanJump = false })
			local ok = pcall(function() try:ComputeAsync(m:GetPivot().Position - Vector3.new(0, 2.5, 0), goal - Vector3.new(0, 2.5, 0)) end)
			if ok and try.Status == Enum.PathStatus.Success then path, step = try:GetWaypoints(), 2
			else path = nil if not target then goal = nil end end
		end
		if path and path[step] then
			local flat = (path[step].Position - root.Position) * Vector3.new(1, 0, 1)
			if flat.Magnitude < 2 then step += 1 end
			if path[step] then human:MoveTo(path[step].Position) end
		elseif target then human:MoveTo(rootOf(target).Position) end
		task.wait(0.1)
	end
	m:Destroy()
	for _, p in Players:GetPlayers() do p:SetAttribute("Spotted", nil) end
	hunting = false
	set("Hunt", false)
	placeEdith("booth")
	if get("Candles") > 0 then caption("It's gone. For now.") end
	return hit
end

-- CHOICES ------------------------------------------------------------------
local function reward(row)
	streak += 1
	local pay = Config.Pay + Config.Streak * math.min(streak - 1, 3)
	set("Money", (get("Money") or 0) + pay)
	set("Streak", streak)
	row.pay = pay
end
local STREET = 38 -- how far down the path visitors appear
local function groundAt(z) return z > -34.6 and 1 or z > -37.6 and 0.5 or 0.12 end -- the porch and hall, the step, the path
local function walk(models, home, from, to, seconds, going)
	for _, m in models do m:SetAttribute("Walking", true) end
	local start, high = os.clock(), nil
	while true do
		local a = math.min((os.clock() - start) / seconds, 1)
		local at = home * CFrame.new(0, 0, from + (to - from) * a)
		local floor = groundAt(at.Z) + 3
		high = high and high + (floor - high) * 0.25 or floor
		at += Vector3.new(0, high - at.Y, 0)
		for _, m in models do if m.Parent then m:PivotTo(at * CFrame.Angles(0, going and math.pi or 0, 0)) end end
		if a >= 1 then break end
		task.wait()
	end
	for _, m in models do m:SetAttribute("Walking", nil) end
end
local function turnRound(models, seconds) -- on the spot, to face the other way
	local from, start = {}, os.clock()
	for _, m in models do from[m] = m:GetPivot() end
	repeat
		local a = math.min((os.clock() - start) / seconds, 1)
		for m, at in from do if m.Parent then m:PivotTo(at * CFrame.Angles(0, math.pi * a * a * (3 - 2 * a), 0)) end end
		task.wait()
	until a >= 1
end
local function sendAway(models, home, from, seconds) -- the body leaves on its own, after the visit is over
	for _, m in models do m.Name = "Leaving" end
	task.spawn(function()
		walk(models, home, from, STREET, seconds, true)
		for _, m in models do m:Destroy() end
	end)
end
local function unmask(v, at) -- the lights stutter, and the neighbour isn't a neighbour any more
	for _, lag in { 0.09, 0.07, 0.2 } do
		darkened = not darkened
		relight()
		task.wait(lag)
	end
	local m = Rigs.build(v.kind)
	m.Name = "Monster"
	if v.kind == "mimic" then Rigs.dressAs(m, v.who, v.wear) end
	Rigs.haunt(m)
	m:SetAttribute("Stare", true)
	m:PivotTo(at)
	removeVisitor()
	m.Parent = workspace
	sound("Sting")
	task.wait(0.12)
	darkened = false
	relight()
	return m
end
-- What everybody sees after the answer: they walk in, or they turn and go. Nobody just disappears.
local INSIDE = -13 -- how far past the doorstep they come
local function doorstep(v, choice)
	local human = v.kind == "human"
	Tell:FireAllClients("close")
	if choice == "in" then
		Tell:FireAllClients("doorstep", "in", human and 5.2 or 5.4)
		set("Door", true)
		task.wait(0.8)
		if v.tall then v.tall:Destroy() v.tall = nil end
		walk({ v.model }, v.home, 0, INSIDE, 2.1)
		if v.final then return task.wait(1.4) end
		task.wait(0.5)
		if human then
			voice(v.who, any(Config.Say[v.who].thanks), v.model)
			task.wait(2)
			local m = v.model
			v.model = nil
			m.Name = "Leaving"
			task.spawn(function() -- they can't stay, and they shut the door behind them
				task.wait(0.6)
				turnRound({ m }, 0.6)
				walk({ m }, v.home, INSIDE, 0, 2.4, true)
				set("Door", nil)
				sendAway({ m }, v.home, 0, 6)
			end)
		else
			local m = unmask(v, v.model:GetPivot())
			voice(v.kind, any(Config.Growl[v.kind].enter), m)
			set("Door", nil)
			task.wait(1.2)
			if shield then -- Reed is waiting for this one
				m.Name = "Leaving"
				task.spawn(function()
					set("Door", true)
					m:SetAttribute("Stare", nil)
					turnRound({ m }, 0.3)
					walk({ m }, v.home, INSIDE, 0, 1.2, true)
					set("Door", nil)
					sendAway({ m }, v.home, 0, 2.6)
				end)
			else intruder = m end
		end
	elseif human then -- they wait a moment in case you change your mind
		Tell:FireAllClients("doorstep", "out", 4.4)
		voice(v.who, any(Config.Say[v.who].sorry), v.model)
		task.wait(1.7)
		local models = { v.model, v.tall }
		v.model, v.tall = nil, nil
		turnRound(models, 0.7)
		sendAway(models, v.home, 0, 7)
		task.wait(2)
	else -- it knows that you know
		Tell:FireAllClients("doorstep", "out", 4)
		task.wait(0.7)
		local m = unmask(v, v.model:GetPivot())
		voice(v.kind, any(Config.Growl[v.kind].away), m)
		task.wait(0.5)
		D.FrontDoor.Knock.TimePosition = 0
		D.FrontDoor.Knock:Play()
		task.wait(1.1)
		m:SetAttribute("Stare", nil)
		turnRound({ m }, 0.35)
		sendAway({ m }, v.home, 0, 3.4)
		task.wait(1)
	end
end
local function finish(choice, by)
	local v = visit
	if not v or v.done then return end
	v.done, v.choice = true, choice
	set("Visitor", false)
	setPeep(false)
	if v.final then return Tell:FireAllClients("close") end
	local mine = run
	if (choice == "in" or choice == "out") and v.model then
		v.acting = true
		local ok, why = pcall(doorstep, v, choice)
		if not ok then warn("Doorstep stopped:", why) darkened = false relight() set("Door", nil) end
		v.acting = false
		if mine ~= run then return end
	end
	local person = Config.People[v.who]
	local row = { time = timeText(v.time), good = true, visit = choice ~= "scared" }
	if v.kind == "human" then
		row.name = person.name
		if choice == "scared" then
			row.text = "Ran off when the Crawler got in."
		elseif choice == "in" then
			reward(row)
			row.text = "Let in. " .. person.help
			if v.who == "vale" then setCandles(math.min(Config.Candles, get("Candles") + 1))
			elseif v.who == "pip" then speedUntil = clockNow + 60 walkSpeeds()
			elseif v.who == "reed" then shield = true
			elseif v.who == "nell" then callsLeft += 1
			elseif v.who == "moss" then set("Money", (get("Money") or 0) + 40)
			else safeUntil = v.time + 120 setPower(true) end
			caption(person.name .. " was human. " .. person.help)
		else
			row.good, row.lost, row.text = false, true, choice == "out" and "Human, but turned away." or "Human, but left waiting."
			v.follow = any({ "mimic", "smiler", "long" }) -- whatever was behind them on the lane
			caption(person.name .. " was human. You lost their help.")
		end
	else
		local name = Config.Monsters[v.kind]
		row.name = name
		if choice == "scared" then
			row.text = "Slipped away when the Crawler got in."
		elseif choice == "out" then
			reward(row)
			row.text = "Refused. " .. v.why
			if rng:NextNumber() < Config.Comeback[math.min(level, #Config.Comeback)] or force.comeback then v.follow = v.kind end -- some don't take no for an answer
			caption(name .. " leaves. " .. v.why)
		elseif choice == "locked" then
			row.text = "Kept out by locking the window. " .. v.why
			caption("The window holds. " .. name .. " gives up. " .. v.why)
		elseif shield then
			shield = false
			row.text = "Got in, but Officer Reed chased it off."
			caption(name .. " got in, but Officer Reed chased it off.")
		else
			row.good, row.text = false, "Got in. " .. v.why
			setCandles(math.max(0, get("Candles") - 1))
			caption(name .. " got in. " .. v.why)
			v.hunt = true
		end
	end
	if not row.good then streak = 0 set("Streak", 0) end
	table.insert(log, row)
	removeVisitor()
	Tell:FireAllClients("close")
	if not row.good then -- a mistake always jumps out at you, and then says what it was
		Tell:FireAllClients("scare", "wrong", nil, v.kind, v.kind == "human" and Config.People[v.who].name .. " was human. You lost their help." or Config.Monsters[v.kind] .. " got in. " .. v.why, wornBy(v.kind))
	end
end

local function knock(times)
	local k = D.FrontDoor.Knock
	k.TimePosition = 0
	k:Play()
	caption(times == 1 and "Knocking at the front door." or "More knocking at the front door.")
end

-- WINDOWS ------------------------------------------------------------------
local windows = map.Windows:GetChildren()
for k = #windows, 1, -1 do if not windows[k]:FindFirstChild("Lock") then table.remove(windows, k) end end
local held = false
local function mark(w, state) -- what the players see it do; see Latch
	w:SetAttribute("Since", workspace:GetServerTimeNow())
	w:SetAttribute("Holder", nil)
	w:SetAttribute("State", state)
end
for _, w in windows do
	w.Lock.Triggered:Connect(function(p)
		if not living(p) or w:GetAttribute("State") ~= "rattle" then return end
		held = true
		mark(w, "locked")
	end)
	w.Lock.PromptButtonHoldBegan:Connect(function(p)
		if not living(p) or w:GetAttribute("Holder") or w:GetAttribute("State") ~= "rattle" then return end
		w:SetAttribute("Held", workspace:GetServerTimeNow())
		w:SetAttribute("HoldTime", p:GetAttribute("Role") == "Fixer" and 1 or 2)
		w:SetAttribute("Holder", p.UserId)
	end)
	w.Lock.PromptButtonHoldEnded:Connect(function(p) if w:GetAttribute("Holder") == p.UserId then w:SetAttribute("Holder", nil) end end)
end

local lastWindow
local function atGlass(m, at, side) -- whatever its size, its face is in the window and its hands are on the glass
	local face = m.Head.Position.Y - m:GetPivot().Position.Y
	local reach = m.LeftUpperArm.Size.Y * 0.41 + (m.LeftLowerArm.Size.Y + m.LeftHand.Size.Y * 0.6) * 0.5
	return at * CFrame.new(side, 6.7 - face, reach - 2.9)
end
local function faceLight(m, strong) -- cold light from below, so that the face shows through the glass
	local glow = Instance.new("Attachment")
	glow.Position, glow.Parent = Vector3.new(0, -0.9, -1.5), m.Head
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = Color3.fromRGB(150, 178, 214), strong, 7, glow
	return glow
end
-- Nobody locked it. The glass goes, and it comes in over the sill on its hands.
local LANDING = { ["Living room"] = Vector3.new(-17, 4, -13.5), Kitchen = Vector3.new(18, 4, -16.5), Bedroom = Vector3.new(-14, 4, 10), ["Utility room"] = Vector3.new(16, 4, 14.5) }
local OVER = { ["Living room"] = { 5, 3.6, 7 }, Kitchen = { 5, 1, 1 }, Bedroom = { 5, 3.6, 11.5 }, ["Utility room"] = { 6, 1, 1 } } -- the sill, what stands behind it, and how far that reaches
local broken = {}
local function mend()
	for g, t in broken do g.Transparency = t end
	table.clear(broken)
	for _, w in windows do if w:GetAttribute("State") then mark(w, nil) end end
end
local function climbIn(m, w)
	local out = w.Outside.WorldCFrame.Position
	for _, g in map:GetDescendants() do
		if g.Name == "Glass" and g:IsA("BasePart") and ((g.Position - out) * Vector3.new(1, 0, 1)).Magnitude < 4 and not broken[g] then
			broken[g] = g.Transparency
			local into, wide = w.Outside.WorldCFrame.LookVector, w.Outside.WorldCFrame.RightVector
			for _ = 1, 16 do
				local bit = Instance.new("WedgePart")
				bit.Name, bit.Size, bit.Material, bit.Color, bit.Transparency = "Shard", Vector3.new(0.06, rng:NextNumber(0.3, 0.9), rng:NextNumber(0.3, 0.8)), Enum.Material.Glass, Color3.fromRGB(150, 170, 184), 0.35
				bit.CanCollide, bit.CanQuery, bit.CollisionGroup = true, false, "Limbs"
				bit.CFrame = CFrame.new(g.Position + into * 0.5 + wide * rng:NextNumber(-2.6, 2.6) + Vector3.new(0, rng:NextNumber(-1.7, 1.7), 0)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
				bit.AssemblyLinearVelocity = into * rng:NextNumber(5, 15) + Vector3.new(0, rng:NextNumber(0, 7), 0)
				bit.Parent = workspace
				Debris:AddItem(bit, 9)
			end
			g.Transparency = 1
		end
	end
	sound("Glass")
	sound("Sting")
	caption("It's coming in through the window: " .. string.lower(w.Name) .. "!")
	local to, over, start = LANDING[w.Name], OVER[w.Name], os.clock()
	local from = Vector3.new(out.X, 3.1, out.Z)
	local long = ((to - from) * Vector3.new(1, 0, 1)).Magnitude
	local face, high = CFrame.lookAt(Vector3.zero, (to - from) * Vector3.new(1, 0, 1)), m:GetPivot().Y - 3
	local crawls = m:GetAttribute("Crawl")
	m.Name = "Monster"
	m:SetAttribute("Crawl", true)
	local gone = 0
	while gone < long do
		local dt = task.wait()
		if os.clock() - start > 0.45 then gone = math.min(long, gone + dt * 5.5) end
		local floor = gone < 4.2 and over[1] + 0.15 or gone < over[3] and over[2] or 1 -- up to the sill, over the furniture, down to the floor
		high += (floor - high) * math.min(1, dt * 7)
		local flat = from:Lerp(to, gone / long)
		m:PivotTo(CFrame.new(flat.X, high + 3, flat.Z) * face)
	end
	m:PivotTo(CFrame.new(to) * face)
	m:SetAttribute("Crawl", crawls)
	return m
end
-- Something tries to climb in. Returns true if it was kept out, false if it got in, nil if it never tried.
local function attack(kind)
	local mine = run
	while attacking or hunting or eventing do task.wait(0.1) end
	if mine ~= run or breach or (kind == "crawler" and get("Power")) then return nil end
	attacking, held = true, false
	local w
	repeat w = windows[rng:NextInteger(1, #windows)] until w ~= lastWindow
	lastWindow = w
	local m = Rigs.build(kind)
	m.Name = "Climber"
	Rigs.haunt(m)
	m:PivotTo(atGlass(m, w.Outside.WorldCFrame, 0.9))
	faceLight(m, 3.2)
	m.Parent = workspace
	set("Window", w.Name)
	mark(w, "rattle")
	w.Lock.Enabled = true
	caption("Something is at the window: " .. string.lower(w.Name) .. ". Lock it!")
	task.delay(1, voice, kind, any(Config.Growl[kind].window), m)
	local start, bang = os.clock(), 0
	while not held and mine == run and os.clock() - start < Config.WindowTime do
		if kind == "crawler" and get("Power") then held = true end -- it can't stand the light
		if os.clock() > bang then
			bang = os.clock() + 1.2
			w.Bang.TimePosition = 0
			w.Bang:Play()
		end
		task.wait(0.1)
	end
	w.Lock.Enabled = false
	w.Bang:Stop()
	set("Window", nil)
	local kept_ = held or mine ~= run
	if w:GetAttribute("State") == "locked" then
		task.wait(0.55) -- one last blow, and it holds
		w.Bang.TimePosition = 0
		w.Bang:Play()
		task.delay(0.9, function() if get("Window") == nil then w.Bang:Stop() end end)
		task.wait(0.35)
		task.delay(25, function() if w:GetAttribute("State") == "locked" then mark(w, nil) end end) -- an old latch: it works loose
	else mark(w, not kept_ and not shield and "in" or nil) end
	if kept_ or shield then -- it drops off the glass and runs
		m.Name = "Leaving"
		local at = m:GetPivot()
		task.spawn(function()
			local start = os.clock()
			while os.clock() - start < 1.3 and m.Parent do
				local a = (os.clock() - start) / 1.3
				m:PivotTo(CFrame.new(at.X, 3.1, at.Z) * at.Rotation * CFrame.new(0, 0, 2 + a * 26) * CFrame.Angles(0, math.pi, 0))
				task.wait()
			end
			m:Destroy()
		end)
	else intruder = climbIn(m, w) end
	attacking = false
	return kept_
end

-- WANDERERS ----------------------------------------------------------------
-- Between knocks, Mimics walk about outside. Most come up to a window, any window, and look in until somebody comes close.
local V2 = Vector2.new
local GLASS = {} -- where one stands at each window, and the way it comes and goes
for _, d in { { -17, -24, 180, V2(-26, -58) }, { 18, -24, 180, V2(28, -58) }, { -30, 12, -90, V2(-52, 14) }, { -30, -11, -90, V2(-61, -11) }, { 30, -11, 90, V2(56, -24) }, { 16, 24, 0, V2(38, 53) }, { -17, 24, 0, V2(-39, 53) } } do
	table.insert(GLASS, { at = CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, math.rad(d[3]), 0), far = d[4] })
end
local WAYS = { -- past the house, never touching it
	{ V2(-46, -42), V2(-16, -43), V2(14, -42), V2(54, -41) }, { V2(-52, -58), V2(-14, -56), V2(12, -57), V2(20, -45), V2(48, -45) },
	{ V2(-36, -56), V2(-33, -8), V2(-32, 30) }, { V2(56, -40), V2(35, -20), V2(34, 40) }, { V2(-50, 34), V2(-14, 33), V2(14, 34), V2(36, 34), V2(40, 54) },
}
local roamers = {}
local lastGlass
local function roam(force_)
	local mine = run
	local m = Rigs.build(rng:NextNumber() < 0.85 and "mimic" or "long")
	m.Name = "Wanderer"
	Rigs.haunt(m)
	roamers[m] = true
	local pace = rng:NextNumber(4, 7)
	local function go(to, stop) -- one straight stretch, turning smoothly; "stop" ends it early
		to = Vector3.new(to.X, 3, to.Y)
		local from, start = m:GetPivot(), os.clock()
		local flat = Vector3.new(from.X, 3, from.Z)
		local long, gone = (to - flat).Magnitude, 0
		if long < 0.1 then return end
		local face = CFrame.lookAt(Vector3.zero, to - flat)
		local turn, dt = from.Rotation, 0
		while gone < long do
			dt = task.wait()
			if mine ~= run or not m.Parent then return end
			if stop and stop() then return end
			gone = math.min(long, gone + dt * (visit and 11 or pace)) -- it hurries off when somebody knocks
			turn = turn:Lerp(face, math.min(1, (os.clock() - start) * 2.5))
			m:PivotTo(CFrame.new(flat:Lerp(to, gone / long)) * turn)
		end
	end
	local g
	if force_ ~= "past" and (force_ or rng:NextNumber() < Config.RoamWindow) then
		repeat g = GLASS[type(force_) == "number" and force_ or rng:NextInteger(1, #GLASS)] until g ~= lastGlass or type(force_) == "number"
		lastGlass = g
	end
	local way = WAYS[rng:NextInteger(1, #WAYS)]
	if rng:NextNumber() < 0.5 then
		local back = {}
		for i = #way, 1, -1 do table.insert(back, way[i]) end
		way = back
	end
	local first = g and g.far or way[1]
	m:PivotTo(CFrame.new(first.X, 3, first.Y))
	m.Parent = workspace
	if g then
		local near = g.at.Position + g.at.LookVector * -3
		go(V2(near.X, near.Z), function() return visit ~= nil or attacking end)
		if not visit and not attacking and mine == run and m.Parent then
			m.Name = "Climber" -- both hands on the glass
			local glow = faceLight(m, 2.4)
			m:PivotTo(atGlass(m, g.at, (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(0.9, 1.3))) -- beside the bar down the middle
			local ends, close = os.clock() + rng:NextNumber(7, 13), 0
			while os.clock() < ends and close < 2.2 and not visit and not attacking and mine == run do
				local seen = false
				for _, p in Players:GetPlayers() do
					local r = rootOf(p)
					if r and living(p) and (r.Position - g.at.Position).Magnitude < 13 then seen = true end
				end
				close = seen and close + 0.1 or 0
				task.wait(0.1)
			end
			glow:Destroy()
			m.Name = "Wanderer"
			pace = 9
			m:PivotTo(CFrame.new(near.X, 3, near.Z) * m:GetPivot().Rotation)
		end
		go(g.far)
	else
		for i = 2, #way do
			go(way[i])
			if i < #way and not visit and mine == run and rng:NextNumber() < 0.6 then -- it stops, and looks at the house
				local at = m:GetPivot().Position
				local face, start = CFrame.lookAt(at, Vector3.new(0, 3, 0)), os.clock()
				local ends = start + rng:NextNumber(2, 4.5)
				while os.clock() < ends and not visit and mine == run do m:PivotTo(m:GetPivot():Lerp(face, 0.08)) task.wait() end
			end
		end
	end
	roamers[m] = nil
	m:Destroy()
end
local function roaming()
	local mine = run
	while true do
		task.wait(rng:NextNumber(Config.RoamGap[1], Config.RoamGap[2]))
		if mine ~= run then return end
		if get("Phase") == "Night" and not visit and not attacking and not hunting and not eventing and next(roamers) == nil then
			task.spawn(roam)
			if rng:NextNumber() < 0.3 then task.delay(rng:NextNumber(1, 5), function() if mine == run and not visit then roam("past") end end) end -- sometimes two
		end
	end
end

local function blackout()
	setPower(false)
	caption("The power is out. Reset it at the fuse box before something notices.")
	local mine = run
	task.spawn(function()
		while true do
			local ends = os.clock() + Config.CrawlDelay
			while os.clock() < ends do
				if mine ~= run or get("Power") then return end
				task.wait(0.2)
			end
			local kept = attack("crawler")
			if mine ~= run then return end
			if kept == nil then continue end
			local row = { time = timeText(clockNow), name = "The Crawler", good = true }
			if kept then
				row.text = "Kept out of the house."
				caption("The Crawler scuttles away.")
			elseif shield then
				shield = false
				row.text = "Got in, but Officer Reed chased it off."
				caption("The Crawler got in, but Officer Reed chased it off.")
			else
				row.good, row.text = false, "Got in through a window during the blackout."
				setCandles(math.max(0, get("Candles") - 1))
				breach = true
				Tell:FireAllClients("scare", "wrong", nil, "crawler", "The Crawler is in the house. Hide!")
			end
			table.insert(log, row)
		end
	end)
end

-- RANDOM EVENTS ------------------------------------------------------------
-- Between knocks, something else comes. Each kind has one rule: put the lights out, hide, or don't move.
local function outInTheDark() -- what can still be seen from outside, or nil
	for _, room in LIT_ROOMS do if lit[room] then return "the light in the " .. string.lower(room) end end
	for _, p in Players:GetPlayers() do
		if living(p) and p:GetAttribute("Torch") and not p:GetAttribute("Hidden") then return #Players:GetPlayers() == 1 and "your flashlight" or p.DisplayName .. "'s flashlight" end
	end
	return nil
end
local function everyone(test)
	for _, p in Players:GetPlayers() do if ready(p) and living(p) and not test(p) then return false end end
	return true
end
local ROUND = { Vector3.new(-17, 3, -27), Vector3.new(-32, 3, -27), Vector3.new(-32, 3, 27), Vector3.new(32, 3, 27), Vector3.new(32, 3, -27), Vector3.new(18, 3, -27) } -- past every window
local EVENTS = {}
function EVENTS.lights(mine, words)
	local ends = os.clock() + words.warn + (#Players:GetPlayers() == 1 and 8 or 0)
	stage("lights", words.title, words.line, ends - os.clock())
	caption(words.caption)
	sound("Whisper")
	Tell:FireAllClients("ready", "long", words.say)
	while os.clock() < ends and mine == run do
		if not outInTheDark() and ends - os.clock() > 3 then
			ends = os.clock() + 3
			set("EventEnds", workspace:GetServerTimeNow() + 3)
		end
		task.wait(0.1)
	end
	lit.Porch = false
	relight()
	stage("lights", words.then_title, words.then_line, words.last)
	local m = Rigs.build("long")
	m.Name = "Watcher"
	Rigs.haunt(m)
	m:SetAttribute("Walking", true)
	local total = 0
	for i = 2, #ROUND do total += (ROUND[i] - ROUND[i - 1]).Magnitude end
	local start, seen = os.clock(), nil
	m:PivotTo(CFrame.new(ROUND[1]))
	m.Parent = workspace
	task.delay(2, function() if m.Parent then voice("long", any(words.say), m) end end)
	while mine == run and os.clock() - start < words.last do
		local gone, i = total * (os.clock() - start) / words.last, 2
		while i < #ROUND and gone > (ROUND[i] - ROUND[i - 1]).Magnitude do gone -= (ROUND[i] - ROUND[i - 1]).Magnitude i += 1 end
		local dir = (ROUND[i] - ROUND[i - 1]).Unit
		local at = ROUND[i - 1] + dir * gone
		m:PivotTo(CFrame.lookAt(at, at + dir))
		if os.clock() - start > 1 then seen = outInTheDark() end
		if seen then
			m:SetAttribute("Walking", nil)
			m:PivotTo(CFrame.lookAt(at, Vector3.new(0, at.Y, 0))) -- it stops, and looks in
			break
		end
		task.wait()
	end
	if seen and mine == run then
		sound("Sting")
		caption("It saw " .. seen .. ".")
		task.wait(2)
	end
	m:Destroy()
	if not seen or mine ~= run then return true end
	set("Event", nil)
	if shield then
		shield = false
		return false, "It saw a light, but Officer Reed chased it off."
	end
	hunt("long")
	return false, "The Long Guest saw " .. seen .. " and came in."
end
function EVENTS.hide(mine, words)
	local ends = os.clock() + words.warn
	stage("hide", words.title, words.line, words.warn)
	caption(words.caption)
	sound("Creak")
	while os.clock() < ends and mine == run do
		if everyone(function(p) return p:GetAttribute("Hidden") end) and ends - os.clock() > 2 then
			ends = os.clock() + 2
			set("EventEnds", workspace:GetServerTimeNow() + 2)
		end
		task.wait(0.1)
	end
	if mine ~= run then return true end
	stage("hide", words.then_title, words.then_line, words.last)
	if hunt("smiler", words.last) then return false, "The Smiler walked in and found someone." end
	return true
end
function EVENTS.still(mine, words)
	darkened = true
	relight()
	sound("Creak")
	caption(words.caption)
	stage("still", words.title, words.line, words.warn)
	local list = {}
	for _, p in Players:GetPlayers() do if ready(p) and living(p) then table.insert(list, rootOf(p).Position) end end
	local by, spot, best = #list > 0 and any(list) or Vector3.zero, ROOMS[1], math.huge
	for _, r in ROOMS do -- the closest room to somebody, but never on top of anyone
		local close, clear = (r - by).Magnitude, true
		for _, at in list do if (r - at).Magnitude < 7 then clear = false end end
		if clear and close < best then spot, best = r, close end
	end
	task.wait(words.warn)
	if mine ~= run then return true end
	local m = Rigs.build("crawler")
	m.Name = "Listener"
	Rigs.haunt(m)
	m:PivotTo(CFrame.new(spot))
	m.Parent = workspace
	sound("Whisper")
	stage("still", words.then_title, words.then_line, words.last)
	local from, found = {}, false
	for _, p in Players:GetPlayers() do from[p] = rootOf(p) and rootOf(p).Position end
	local start, turn, said = os.clock(), 0, false
	while mine == run and os.clock() - start < words.last do
		if os.clock() > turn and #list > 0 then -- its head goes from one of you to the next
			turn = os.clock() + 2
			local at = any(list)
			if ((at - spot) * Vector3.new(1, 0, 1)).Magnitude > 1 then m:PivotTo(CFrame.lookAt(spot, Vector3.new(at.X, spot.Y, at.Z))) end
		end
		if not said and os.clock() - start > 2.5 then said = true voice("crawler", any(words.say), m) end
		local stop = false
		for _, p in Players:GetPlayers() do
			local r = rootOf(p)
			if r and from[p] and living(p) and not p:GetAttribute("Hidden") and ((r.Position - from[p]) * Vector3.new(1, 0, 1)).Magnitude > words.slack then
				found = true
				m:PivotTo(CFrame.lookAt(spot, Vector3.new(r.Position.X, spot.Y, r.Position.Z)))
				sound("Screech")
				if caught(p, "crawler") then stop = true end
			end
		end
		if stop or allGhosts() then break end
		task.wait(0.1)
	end
	m:Destroy()
	if found then return false, "The Crawler heard someone move in the dark." end
	return true
end
local NAMES = { lights = "The Long Guest", hide = "The Smiler", still = "The Crawler" }
local function runEvent(kind)
	if eventing or hunting or attacking then return end
	eventing = true
	local mine, words = run, Config.Events[kind]
	local ok, safe, text = pcall(EVENTS[kind], mine, words)
	if not ok then warn("Event stopped:", safe) end
	for _, n in { "Watcher", "Listener" } do local m = workspace:FindFirstChild(n) if m then m:Destroy() end end
	set("Event", nil)
	allLit()
	if ok and mine == run then
		table.insert(log, { time = timeText(clockNow), name = NAMES[kind], good = safe, text = safe and words.done or text })
		if safe then
			set("Money", (get("Money") or 0) + Config.EventPay)
			caption(words.done .. " You earned $" .. Config.EventPay .. ".")
		end
	end
	eventing = false
end

local function countVotes()
	local yes, no = 0, 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Vote") == "in" then yes += 1 elseif p:GetAttribute("Vote") == "out" then no += 1 end
	end
	set("VotesIn", yes)
	set("VotesOut", no)
end

-- SIGNS OUTSIDE ------------------------------------------------------------
-- A living person's breath shows and their shoes leave marks. Around anything else, the street goes wrong. Returns what puts it right.
local lastOmen
local printsOn = RaycastParams.new() -- the ground only
printsOn.FilterType, printsOn.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
local function omen(v)
	local O, person = Config.Omens, v.kind == "human"
	if rng:NextNumber() > (person and O.personChance or O.thingChance) then return function() end end
	local pool = {}
	for _, k in person and O.person or O.thing do if k ~= lastOmen then table.insert(pool, k) end end
	local kind = v.omen or any(pool)
	lastOmen = kind
	local live, undo, made = true, {}, {}
	local function dim(light, to) -- slowly down, and back to how it was afterwards
		local was = light.Brightness
		TweenService:Create(light, TweenInfo.new(2.5), { Brightness = was * to }):Play()
		table.insert(undo, function() TweenService:Create(light, TweenInfo.new(2.5), { Brightness = was }):Play() end)
	end
	if kind == "breath" then
		local a = Instance.new("Attachment")
		a.CFrame = CFrame.new(0, 1.75, -0.75)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.Enabled = "rbxasset://textures/particles/smoke_main.dds", 9, NumberRange.new(0.9, 1.5), NumberRange.new(0.7, 1.2), false
		e.Size, e.Transparency = NumberSequence.new(0.12, 0.7), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) })
		e.EmissionDirection, e.SpreadAngle, e.Color, e.LightInfluence = Enum.NormalId.Front, Vector2.new(12, 12), ColorSequence.new(Color3.fromRGB(214, 222, 230)), 0.4
		e.Parent, a.Parent = a, v.model.PrimaryPart
		task.spawn(function()
			while live and e.Parent do
				e.Enabled = true
				task.wait(0.7)
				e.Enabled = false
				task.wait(2.3)
			end
		end)
	elseif kind == "prints" then
		task.spawn(function()
			for i = 0, 17 do -- they appear behind the shoes, one at a time
				task.wait(6 / 18)
				if not live then return end
				local p = Instance.new("Part")
				p.Name, p.Size, p.Color, p.Material = "Print", Vector3.new(0.42, 0.04, 1), Color3.fromRGB(24, 26, 28), Enum.Material.Glass
				p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, 0.25
				p.CFrame = v.home * CFrame.new(i % 2 == 0 and 0.42 or -0.42, 0, STREET * (1 - i / 18))
				local hit = workspace:Raycast(p.Position, Vector3.new(0, -8, 0), printsOn)
				if hit then
					p.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.02, 0)) * p.CFrame.Rotation
					p.Parent = workspace
					table.insert(made, p)
				else p:Destroy() end
			end
		end)
	elseif kind == "hush" then
		set("Hush", true)
		table.insert(undo, function() set("Hush", nil) end)
	elseif kind == "lamp" then -- the street lamps nearest the gate give out
		for _, g in map.Garden:GetChildren() do
			if g.Name == "StreetGlow" and math.abs(g.Position.X) < 30 then
				local l = g:FindFirstChildWhichIsA("Light")
				g.Material, l.Enabled = Enum.Material.SmoothPlastic, false
				table.insert(undo, function() g.Material, l.Enabled = Enum.Material.Neon, true end)
			end
		end
	elseif kind == "houses" then -- the neighbours put out their lights
		for _, g in map.Garden:GetChildren() do if g.Name == "WindowGlow" then dim(g:FindFirstChildWhichIsA("Light"), 0) end end
	elseif kind == "porch" then
		for d, room in lamps do if room == "Porch" and d:IsA("Light") then dim(d, 0.35) end end
	elseif kind == "watcher" then -- somebody else by the fence, not moving
		local m = Rigs.build("mimic")
		m.Name = "Onlooker"
		m:SetAttribute("Still", true)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.Color, d.Material = Color3.fromRGB(8, 8, 10), Enum.Material.SmoothPlastic if d:IsA("MeshPart") then d.TextureID = "" end
			elseif d:IsA("SurfaceAppearance") or d:IsA("Clothing") or d:IsA("Decal") then d:Destroy() end
		end
		local at = Vector3.new(any({ -11, 11 }), 3, -70)
		m:PivotTo(CFrame.lookAt(at, Vector3.new(0, 3, -22)))
		m.Parent = workspace
		table.insert(made, m)
	end
	return function()
		live = false
		for _, f in undo do f() end
		for _, m in made do m:Destroy() end
	end
end
local function runVisit(v)
	local mine = run
	visit = v
	v.looks, v.asked = 0, {}
	v.questions = 0
	clearClues()
	v.model = Rigs.build(v.who, v.item, nil, v.wear)
	v.model:SetAttribute("Still", v.kind == "smiler" or nil)
	Rigs.face(v.model, v.mouth)
	v.home = D.VisitorSpot.CFrame * CFrame.new(0, 3, 0)
	v.model:PivotTo(v.home)
	if v.kind == "long" then -- the peephole shows one body, the camera shows the other
		v.tall = Rigs.build(v.who, v.item, true, v.wear)
		Rigs.face(v.tall, v.mouth)
		v.tall:PivotTo(v.home)
		v.model:SetAttribute("Twin", "near")
		v.tall:SetAttribute("Twin", "far")
		v.tall.Parent = workspace
	end
	v.model.Parent = workspace
	park(v.car and v.who)
	local endOmen = omen(v)
	walk({ v.model, v.tall }, v.home, STREET, 0, 6)
	for _, p in Players:GetPlayers() do p:SetAttribute("Vote", nil) end
	countVotes()
	set("Visitor", true)
	setPeep(true)
	knock(1)
	task.delay(1.1, function() if visit == v and not v.done then voice(v.who, v.hello, v.model) end end)
	local start = os.clock()
	local again, patience = false, rules().answer
	while not v.done and os.clock() - start < patience do
		if breach then finish("scared") break end
		if v.snapped and os.clock() > v.snapped then break end
		setClock(math.max(clockNow, v.time + math.min(v.gap - 1, v.gap * (os.clock() - start) / Config.SlotSeconds))) -- time passes while they wait
		if not again and os.clock() - start > patience / 2 then again = true knock(2) end
		task.wait(0.1)
	end
	while v.acting do task.wait() end
	if not v.done then
		if v.kind == "human" then finish("ignored")
		else
			removeVisitor()
			set("Visitor", false)
			setPeep(false)
			Tell:FireAllClients("close")
			finish(attack(v.kind) == false and "forced" or "locked")
		end
	end
	if v.follow and mine == run and get("Candles") > 0 and get("Power") and not breach then -- a wrong answer is heard out on the lane
		local name = Config.Monsters[v.follow]
		task.wait(v.kind == "human" and 5 or 2.5)
		if v.kind == "human" then caption("Something was behind " .. Config.People[v.who].name .. " on the lane.") task.wait(2.5) end
		local kept_ = attack(v.follow)
		if kept_ == true and mine == run then caption("The window holds. " .. name .. " gives up.")
		elseif kept_ == false and shield then
			shield = false
			caption(name .. " broke the window, but Officer Reed chased it off.")
		elseif kept_ == false then
			local why = v.kind == "human" and "It followed " .. Config.People[v.who].name .. " to the house." or "It came back after you turned it away."
			setCandles(math.max(0, get("Candles") - 1))
			table.insert(log, { time = timeText(clockNow), name = name, good = false, text = "Broke in through a window. " .. why })
			Tell:FireAllClients("scare", "wrong", nil, v.follow, name .. " broke in. " .. why)
			v.hunt, v.kind = true, v.follow
		end
	end
	if (v.hunt or breach) and get("Candles") > 0 then
		local kind = breach and "crawler" or v.kind
		breach = false
		hunt(kind)
	end
	if intruder then intruder:Destroy() intruder = nil end
	visit = nil
	park(nil)
	endOmen()
end

-- STATIONS -----------------------------------------------------------------
D.DoorStation.Peep.Triggered:Connect(function(p)
	if living(p) and visit and not visit.done then Tell:FireClient(p, "open", "door", visit.hello, visit.asks, visit.who) end
end)
map.LivingRoom.CameraStation.Cameras.Triggered:Connect(function(p) if not hunting then Tell:FireClient(p, "open", "cameras") end end)
map.Kitchen.ListStation.GuestList.Triggered:Connect(function(p)
	if not living(p) or hunting then return end
	local rows = {}
	for i, v in plan do rows[i] = { time = timeText(v.time), text = v.listed, now = v == visit } end
	local people = {}
	for i, who in ORDER do
		local person, f = Config.People[who], files[who]
		people[i] = { id = who, name = person.name, text = string.format(person.file, f.number) .. "\nWearing a " .. person.wear[f.wear] .. ". " .. person.ride .. "." }
	end
	Tell:FireClient(p, "open", "list", rows, people)
	if visit and not visit.done then clue("List: " .. visit.listed) end
end)
-- The radio comes on by itself: soon after the night starts, and again later for anyone who missed it
local function radio(again)
	local t = {}
	for i, f in chapter.facts do t[i] = f.say end
	Tell:FireAllClients("radio", t, again)
end
-- Now and then it says something else. It never lies, but it never says who it's about to knock either.
local function hintFor(i)
	local v = plan[i]
	if not v then return nil end
	local person = Config.People[v.who]
	local lines = v.kind == "human" and Config.Hints.human or v.kind == "mimic" and Config.Hints[v.flaw] or Config.Hints[v.kind]
	if not lines then return nil end
	local listed = Config.People[v.listWho]
	if v.kind == "human" then -- nobody is vouched for by name while something with their face is still to come
		for k = i, #plan do if plan[k].who == v.who and plan[k].kind ~= "human" then return lines[#lines] end end
	end
	return (any(lines):gsub("%$(%w+)", { name = person.name, listed = listed.name, car = person.car or "car", said = v.listed:match("bringing (.+)$") or "something" }))
end
local function tellHint(i)
	hint = hintFor(i)
	if hint then Tell:FireAllClients("radio", { hint }, false, true) end
end
local function readable(part, name, title, body)
	part[name].Triggered:Connect(function(p)
		if not living(p) or hunting then return end
		Tell:FireClient(p, "open", "paper", title(), body())
	end)
end
readable(map.LivingRoom.RadioStation, "Radio", function() return "Hollow Lane Radio" end, function()
	local t = {}
	for i, f in chapter.facts do t[i] = f.say end
	return table.concat(t, "\n\n") .. (hint and "\n\nHeard in between: " .. hint or "") .. "\n\nAsk visitors where they've been. Real people's stories fit the news."
end)
readable(map.Bedroom.DiaryStation, "Diary", function() return "Edith's diary" end, function() return chapter.diary end)
map.Kitchen.PhoneStation.Phone.Triggered:Connect(function(p)
	if not living(p) or hunting then return end
	if not visit or visit.done then return caption("Nobody to check on yet.", p) end
	Tell:FireClient(p, "open", "phone", callsLeft)
end)
local function call(p, who)
	local v = visit
	if callsLeft <= 0 or not near(p, map.Kitchen.PhoneStation) then return end
	if calling then return Tell:FireClient(p, "phone", "Someone else is on the line. Try again in a moment.", callsLeft) end
	calling = true
	callsLeft -= 1
	local person = Config.People[who]
	Tell:FireClient(p, "phone", "Ringing " .. person.name .. ".", callsLeft)
	local quick = p:GetAttribute("Role") == "Caller" or #Players:GetPlayers() == 1
	task.wait(Config.CallTime / (quick and 2 or 1))
	calling = false
	if not p.Parent then return end
	if visit ~= v or v.done then return Tell:FireClient(p, "phone", "The line went dead.", callsLeft) end
	if who == v.who and v.rings then
		clue("Phone: no answer from " .. person.name)
		Tell:FireClient(p, "phone", "No answer. They could be out, or asleep.", callsLeft)
	else
		clue("Phone: " .. person.name .. " is at home")
		Tell:FireClient(p, "phone", Config.HomeLines[who], callsLeft, who)
	end
end
map.Utility.FuseStation.Fuse.Triggered:Connect(function(p)
	if living(p) and not get("Power") then
		setPower(true)
		caption("The power is back.")
	end
end)
for _, spot in Collection:GetTagged("HideSpot") do
	local open_ = Config.InView[spot.Name] ~= nil
	if open_ then spot.Hide.ObjectText ..= " (easy to see)" end
	spot.Hide.Triggered:Connect(function(p)
		local r = rootOf(p)
		if not r or not living(p) or p:GetAttribute("Hidden") then return end
		if p:GetAttribute("Spotted") then return caption("It can see you. Get out of sight first.", p) end
		local key, taken = spot:GetFullName() .. spot.Position.X, {}
		for _, q in Players:GetPlayers() do if q:GetAttribute("Hidden") == key then taken[q:GetAttribute("Seat")] = true end end
		local seat = not taken[1] and 1 or not taken[2] and 2
		if not seat then return caption("There's no more room in there.", p) end
		p:SetAttribute("HideFrom", r.CFrame)
		p:SetAttribute("Seat", seat)
		spotOf[p] = spot
		p:SetAttribute("Hidden", key)
		if open_ then caption("This is a bad hiding place. If it comes in here, it will see you.", p) end
		freeze(p, spot["Seat" .. seat].WorldCFrame)
		Tell:FireClient(p, "open", "hide", spot["Seat" .. seat])
	end)
end

-- SHOP ---------------------------------------------------------------------
local nextScare = 0
local function sendScare(by) -- one at a time, with room to breathe between them
	local list = {}
	for _, q in Players:GetPlayers() do if q ~= by or #Players:GetPlayers() == 1 then table.insert(list, q) end end
	local at = math.max(os.clock() + 2, nextScare)
	nextScare = at + 15
	task.delay(at - os.clock(), function()
		while hunting do task.wait(0.5) end
		for _, q in list do if q.Parent then Tell:FireClient(q, "scare", "face", by.DisplayName) end end
	end)
end
local THINGS = { -- why it can't be used now, or nil; and what it does
	scare = { function() return hunting and "Not while something is in the house." or nil end, sendScare },
	candle = { function() return get("Phase") ~= "Night" and "Save it for the night." or get("Candles") >= Config.Candles and "All your candles are lit." or nil end,
		function() setCandles(get("Candles") + 1) caption("A candle is lit again.") end },
	calls = { function() return get("Phase") ~= "Night" and "Save it for the night." or nil end, function() callsLeft += 2 caption("Two more phone calls for tonight.") end },
	guard = { function() return get("Phase") ~= "Night" and "Save it for the night." or shield and "Reed is already on watch." or nil end, function() shield = true caption("Officer Reed is keeping an eye on the house.") end },
}
local busy = {}
local function useThing(p, id, how)
	local t, thing = THINGS[id], nil
	for _, x in Config.Shop do if x.id == id then thing = x end end
	if not t or not thing or busy[p] then return end
	local function no(why) Tell:FireClient(p, "shop", why) end
	local phase = get("Phase")
	if phase ~= "Lobby" and phase ~= "Night" then return no("Wait until the night starts.") end
	local why = t[1]()
	if why then return no(why) end
	if how == "cash" then
		local mine = phase == "Lobby" -- in the depot everyone has their own money; in the house it's shared
		local has = mine and (p:GetAttribute("Purse") or 0) or get("Money") or 0
		if has < thing.cash then return no("You need $" .. thing.cash .. ". Good calls, chores and the games in the hall earn money.") end
		if mine then p:SetAttribute("Purse", has - thing.cash) else set("Money", has - thing.cash) end
	elseif how == "spare" then
		busy[p] = true
		local ok, took = changeSpares(p.UserId, function(r)
			if (r.held[id] or 0) < 1 then return false end
			r.held[id] -= 1
			return true
		end)
		busy[p] = nil
		if not ok then return no("Couldn't reach the shop. Try again in a moment.") end
		if not took then return no("You don't have one of those.") end
		if t[1]() then -- things changed while it was being saved
			changeSpares(p.UserId, function(r) r.held[id] = (r.held[id] or 0) + 1 return true end)
			return no(t[1]() or "Try again.")
		end
	else return end
	t[2](p)
	no(id == "scare" and "On its way." or "Done.")
end

-- THE GAMES IN THE HALL -----------------------------------------------------
local tables = {} -- per player: the right answer, how many in a row, how much earned
local function seat(p, game_)
	local g = tables[p] or { row = 0, earned = 0 }
	tables[p] = g
	if g.game ~= game_ then g.game, g.row, g.answer = game_, 0, nil end
	return g
end
local function dealQuiz(p)
	local g = seat(p, "quiz")
	local who = ORDER[rng:NextInteger(1, #ORDER)]
	local person, wear, held = Config.People[who], rng:NextInteger(1, 2), rng:NextInteger(1, 2)
	local shown, kind = { who .. wear .. person.items[held] }, rng:NextInteger(1, g.row >= 2 and 4 or 3)
	local ask, options = nil, {}
	if kind == 1 then
		ask = "What were they carrying?"
		local all = {}
		for id in Config.Items do if id ~= person.items[held] then table.insert(all, id) end end
		table.sort(all)
		rng:Shuffle(all)
		options = { person.items[held], all[1], all[2], all[3] }
		rng:Shuffle(options)
		g.answer = table.find(options, person.items[held])
		for i, id in options do options[i] = Config.Items[id] end
	elseif kind == 2 then
		ask, options, g.answer = "What were they wearing?", { "a " .. person.wear[1], "a " .. person.wear[2] }, wear
	else -- two looks: did anything change, the way a Mimic gets things wrong
		ask, options = "Did anything change?", { "No, all the same", "Yes, something did" }
		local w, h = wear, held
		g.answer = rng:NextInteger(1, 2)
		if g.answer == 2 then if rng:NextNumber() < 0.5 then w = 3 - w else h = 3 - h end end
		shown[2] = who .. w .. person.items[h]
	end
	Tell:FireClient(p, "quiz", { shown = shown, ask = ask, options = options, row = g.row, time = math.max(0.8, 2.4 - g.row * 0.2) })
end
local function dealCups(p)
	local g = seat(p, "cups")
	local from = rng:NextInteger(1, 3)
	local at, swaps = from, {}
	for i = 1, math.min(4 + g.row, 12) do
		local a = rng:NextInteger(1, 3)
		local b = (a + rng:NextInteger(0, 1)) % 3 + 1
		swaps[i] = { a, b }
		at = at == a and b or at == b and a or at
	end
	g.answer = at
	Tell:FireClient(p, "cups", { from = from, swaps = swaps, row = g.row, time = math.max(0.2, 0.52 - g.row * 0.045) })
end
local function judge(p, pick)
	local g = tables[p]
	if not g or not g.answer or type(pick) ~= "number" then return end
	local right, answer, got = pick == g.answer, g.answer, 0
	g.answer = nil
	if right then
		g.row += 1
		got = math.min(Config.GamePay, Config.GameLimit - g.earned)
		g.earned += got
		if got > 0 then p:SetAttribute("Purse", (p:GetAttribute("Purse") or 0) + got) end
		local best = "Best" .. g.game
		if g.row > (get(best) or 0) then -- everyone in the hall plays for the same record
			if g.row >= 3 and get(best .. "Who") ~= p.DisplayName then
				for _, q in Players:GetPlayers() do if q ~= p then caption(p.DisplayName .. " has the best score in the hall: " .. g.row .. ".", q) end end
			end
			set(best, g.row) set(best .. "Who", p.DisplayName)
		end
	else g.row = 0 end
	Tell:FireClient(p, "judged", { right = right, answer = answer, row = g.row, got = got })
end
for spot, fn in { Quiz = dealQuiz, Cups = dealCups } do
	map.Lobby[spot .. "Station"][spot].Triggered:Connect(function(p) if get("Phase") == "Lobby" then fn(p) end end)
end

local last = {}
Act.OnServerEvent:Connect(function(p, what, arg)
	if type(what) ~= "string" then return end
	local now = os.clock()
	if now - (last[p] or 0) < 0.08 then return end
	last[p] = now
	if what == "ready" then
		if get("Phase") == "Results" then p:SetAttribute("Ready", true) end
	elseif what == "soft" then p:SetAttribute("Soft", arg == true or nil)
	elseif what == "leave" then
		if get("Phase") ~= "Results" then return end
		p:SetAttribute("Ready", true)
		if RunService:IsStudio() and #Players:GetPlayers() == 1 then inNight = false return end
		Tell:FireClient(p, "depart", 1.5)
		local ok = pcall(function() game:GetService("TeleportService"):TeleportAsync(game.PlaceId, { p }) end)
		if not ok then Tell:FireClient(p, "stay") caption("Couldn't get back to the depot. Try again.", p) end
	elseif what == "unhide" then leaveHiding(p)
	elseif what == "torch" then p:SetAttribute("Torch", arg == true or nil)
	elseif what == "seen" then p:SetAttribute("Seen", true)
	elseif what == "buy" then if type(arg) == "string" then useThing(p, arg, "cash") end
	elseif what == "use" then if type(arg) == "string" then useThing(p, arg, "spare") end
	elseif what == "pick" or what == "quiz" or what == "cups" then
		if get("Phase") ~= "Lobby" then return end
		if what == "pick" then judge(p, arg)
		elseif near(p, map.Lobby[what == "quiz" and "QuizStation" or "CupsStation"], 16) then (what == "quiz" and dealQuiz or dealCups)(p) end
	elseif what == "vote" then
		if get("Visitor") and (arg == "in" or arg == "out") then p:SetAttribute("Vote", arg) countVotes() end
	else
		local v = visit
		if not v or v.done or not v.model then return end
		if what == "street" then
			if near(p, map.LivingRoom.CameraStation) and get("Power") then
				clue("Street: " .. (v.car and Config.People[v.who].car .. " parked outside" or "no car or van outside"))
			end
			return
		end
		if what == "still" then -- has watched the porch camera for a few seconds
			if near(p, map.LivingRoom.CameraStation) and get("Power") then
				clue("Camera: head " .. (v.kind == "long" and "above" or "below") .. " the porch lamp, " .. (v.kind == "smiler" and "hasn't moved" or "shifting now and then"))
			end
			return
		end
		if not living(p) then return end
		if what == "call" then
			if type(arg) == "string" and Config.People[arg] then call(p, arg) end
			return
		end
		if not near(p, D.DoorStation) then return end
		if what == "look" then
			if now - (v.lastLook or 0) < 0.8 then return end
			v.lastLook = now
			v.looks += 1
			local person = Config.People[v.who]
			if v.final then return clue("Peephole: Edith Marlow, or something with her face") end
			clue("Peephole: " .. person.name .. ", " .. person.wear[v.wear] .. ", carrying " .. Config.Items[v.item])
			if v.looks >= 2 then
				if v.kind == "smiler" then
					local n = math.min(v.looks, 4)
					v.model:PivotTo(v.home * CFrame.new(0, 0, -({ 0, 0.7, 1.7, 4 })[n]))
					Rigs.face(v.model, ({ v.mouth, v.mouth, 1, 3 })[n])
					if n == 4 and not v.snapped then v.snapped = now + 1.3 voice("smiler", "Too many looks.", v.model) end -- one look too many
				end
				if v.looks <= 3 then clue("Look " .. v.looks .. ": " .. (v.kind == "smiler" and "a little closer" or "same spot")) end
			end
		elseif what == "ask" and (arg == 1 or arg == 2 or arg == 3) then
			local limit = v.final and 3 or (p:GetAttribute("Role") == "Doorkeeper" or #Players:GetPlayers() == 1) and 3 or 2
			if v.asked[arg] == nil then
				if v.questions >= limit then return Tell:FireClient(p, "answer", "They won't answer any more questions.") end
				v.questions += 1
				v.asked[arg] = v.final and v.answers[arg] or arg == 1 and string.format(Config.People[v.who].who, v.number) or arg == 2 and v.after or '"' .. v.alibi .. '"'
				clue((v.final and { "She left: ", "She stayed: ", "News: " } or { "Name: ", "Next: ", "Story: " })[arg] .. v.asked[arg])
			end
			Tell:FireClient(p, "answer", v.asked[arg])
		elseif what == "in" or what == "out" then finish(what, p) end
	end
end)

-- LOOP ---------------------------------------------------------------------
local function anyReady() for _, p in Players:GetPlayers() do if ready(p) then return true end end return false end
local function waitReady(seconds)
	local ends = os.clock() + seconds
	while os.clock() < ends do
		set("Countdown", math.ceil(ends - os.clock()))
		local all, n = true, 0
		for _, p in Players:GetPlayers() do if ready(p) then n += 1 if not p:GetAttribute("Ready") then all = false end end end
		if n > 0 and all then break end
		task.wait(0.2)
	end
end
-- THE DEPOT ----------------------------------------------------------------
-- Many people share one depot. Each van holds its own group, and drives them to a private server of this same place.
local TeleportService = game:GetService("TeleportService")
local carry = { money = 0, roles = {}, soft = {}, count = 1 } -- what a van brings with it
local vans = {}
for k in Config.Vans do vans[k] = {} end
local function aboard(k)
	local list = {}
	for _, p in Players:GetPlayers() do if p:GetAttribute("Van") == k then table.insert(list, p) end end
	return list
end
local function inside(k, p)
	local r, zone = rootOf(p), map.Depot["Zone" .. k]
	local at = r and zone.CFrame:PointToObjectSpace(r.Position)
	return at and math.abs(at.X) < zone.Size.X / 2 and math.abs(at.Y) < zone.Size.Y / 2 and math.abs(at.Z) < zone.Size.Z / 2
end
local function stepOut(k, p) if rootOf(p) then p.Character:PivotTo(map.Depot["Zone" .. k].CFrame * CFrame.new(0, -2.8, 22)) end end
local retries = {}
local function depart(k)
	local v, list = vans[k], aboard(k)
	local doors = map.Depot["Doors" .. k]
	v.gone, v.ends = true, nil
	set("Van" .. k .. "T", nil)
	set("Van" .. k .. "Go", true)
	doors.Transparency, doors.CanCollide = 0, true
	local pack = { van = true, count = #list, money = 0, roles = {}, soft = {} }
	for _, p in list do
		pack.money += p:GetAttribute("Purse") or 0
		pack.roles[tostring(p.UserId)] = p:GetAttribute("Role")
		pack.soft[tostring(p.UserId)] = p:GetAttribute("Soft")
		retries[p] = nil
		Tell:FireClient(p, "depart", 4.5)
	end
	task.wait(4.5)
	list = aboard(k)
	if RunService:IsStudio() and not Config.TryTeleport and #list == #Players:GetPlayers() then -- a test with one group stays in this server
		carry = pack
		for _, p in list do p:SetAttribute("Purse", nil) end
		inNight = true
	elseif #list > 0 then
		local o = Instance.new("TeleportOptions")
		o.ReservedServerId = game:GetService("HttpService"):GenerateGUID(false)
		o:SetTeleportData(pack)
		local ok, why
		for _ = 1, 4 do
			ok, why = pcall(function() TeleportService:TeleportAsync(game.PlaceId, list, o) end)
			if ok then break end
			task.wait(1.5)
		end
		if not ok then warn("Van " .. k .. " couldn't leave:", why) end
		local stop = os.clock() + (ok and 35 or 0)
		while os.clock() < stop and #aboard(k) > 0 do task.wait(0.5) end
		for _, p in aboard(k) do
			stepOut(k, p)
			Tell:FireClient(p, "stay")
			caption("The van wouldn't start. Get in again.", p)
		end
	end
	for _, p in aboard(k) do p:SetAttribute("Van", nil) end
	doors.Transparency, doors.CanCollide = 1, false
	set("Van" .. k .. "Go", nil)
	set("Van" .. k, 0)
	v.gone, v.host = false, nil
end
TeleportService.TeleportInitFailed:Connect(function(p, result, why, place, o)
	retries[p] = (retries[p] or 0) + 1
	if result == Enum.TeleportResult.IsTeleporting then return end
	if retries[p] > 3 then -- give up, and let them out straight away
		retries[p] = nil
		warn("Couldn't move one player:", result.Name, why)
		local k = p:GetAttribute("Van")
		if k then stepOut(k, p) p:SetAttribute("Van", nil) end
		Tell:FireClient(p, "stay")
		return caption(k and "The van wouldn't start. Get in again." or "Couldn't get back to the depot. Try again.", p)
	end
	warn("Trying again for one player:", result.Name, why)
	task.wait(result == Enum.TeleportResult.Flooded and 15 or 2)
	if p.Parent then pcall(function() TeleportService:TeleportAsync(place, { p }, o) end) end
end)
Players.PlayerRemoving:Connect(function(p) retries[p] = nil end)
for k in Config.Vans do
	map.Depot["Go" .. k].Go.Triggered:Connect(function(p)
		local v = vans[k]
		if p:GetAttribute("Van") ~= k or v.gone or not v.ends then return end
		if v.host and v.host ~= p and v.host.Parent then return caption(v.host.DisplayName .. " got in first, so it's up to them.", p) end
		v.ends = math.min(v.ends, os.clock() + 3)
	end)
end
-- Now and then the lamps go out, and something is standing by the far wall
local function dip()
	local lamps, bulbs = Collection:GetTagged("DepotLight"), Collection:GetTagged("DepotBulb")
	local function lit(on)
		for _, l in lamps do l.Enabled = on end
		for _, b in bulbs do b.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic end
	end
	local m = Rigs.build("smiler")
	local z = map.Depot.Zone1.Position.Z
	lit(false)
	m:PivotTo(CFrame.new(rng:NextInteger(0, 1) == 0 and -25 or 25, 4, z + 9) * CFrame.Angles(0, math.pi, 0))
	m.Parent = workspace
	for _, t in { 0.7, 0.12, 0.5, 0.16, 0.9 } do
		task.wait(t)
		lit(not lamps[1].Enabled)
	end
	m:Destroy()
	task.wait(0.5)
	lit(true)
end
local function depot() -- runs until a van leaves with everyone in a test; in the live game it never ends
	set("Level", 1)
	set("Phase", "Lobby")
	placeEdith("booth")
	setPower(true)
	setClock(0)
	Lighting.ClockTime = 0
	for _, p in Players:GetPlayers() do
		setGhost(p, false)
		for _, a in { "Ready", "Van", "Vote", "Carry" } do p:SetAttribute(a, nil) end
	end
	sendAll()
	local nextDip = os.clock() + 45
	while not inNight do
		local now = os.clock()
		for k, size in Config.Vans do
			local v = vans[k]
			if v.gone then continue end
			for _, p in Players:GetPlayers() do
				local here, mine = ready(p) and inside(k, p), p:GetAttribute("Van") == k
				if mine and not here then p:SetAttribute("Van", nil)
				elseif here and not mine then
					local list = aboard(k)
					if #list < size then
						p:SetAttribute("Van", k)
						for _, q in list do caption(p.DisplayName .. " got in.", q) end
						if v.ends then v.ends = math.max(v.ends, now + 6) end -- time to say hello, or to get out again
					else
						stepOut(k, p)
						caption("Van " .. k .. " is full. Try another.", p)
					end
				end
			end
			local list = aboard(k)
			if #list == 0 then v.ends, v.host = nil, nil
			else
				v.ends = v.ends or now + Config.VanWait
				if #list == size then v.ends = math.min(v.ends, now + Config.VanFull) end
				if not v.host or v.host:GetAttribute("Van") ~= k then v.host = list[1] end
			end
			set("Van" .. k, #list)
			set("Van" .. k .. "T", v.ends and math.max(0, math.ceil(v.ends - now)) or nil)
			if v.ends and now >= v.ends then task.spawn(depart, k) end
		end
		if now > nextDip then nextDip = now + rng:NextInteger(70, 130) task.spawn(dip) end
		task.wait(0.2)
	end
end
-- Everyone in the house has a job, one each.
local function giveJob(p, want)
	local count = {}
	for _, r in Config.Roles do count[r.id] = 0 end
	for _, q in Players:GetPlayers() do local r = q ~= p and q:GetAttribute("Role") if r and count[r] then count[r] += 1 end end
	local least = math.huge
	for _, n in count do least = math.min(least, n) end
	if want and count[want] == least then return p:SetAttribute("Role", want) end
	for _, r in Config.Roles do if count[r.id] == least then return p:SetAttribute("Role", r.id) end end
end
local function over() return get("Candles") <= 0 or allGhosts() or #Players:GetPlayers() == 0 end

-- The last knock of the last night. Returns which ending was reached.
local function lastKnock()
	setClock(350)
	clearClues()
	caption("It's almost six. The list is finished.")
	task.wait(8)
	local real = rng:NextNumber() < 0.5
	if force.real ~= nil then real = force.real end
	placeEdith(real and "booth" or nil) -- if she's herself, the thing in the booth is still out there
	local fact = chapter.facts[rng:NextInteger(1, 3)]
	local answers = { Story.Last[1].ok, Story.Last[2].ok, '"' .. fact.ok[rng:NextInteger(1, 2)] .. '"' }
	if not real then
		local wrong = rng:NextInteger(1, 3)
		answers[wrong] = wrong == 3 and '"' .. fact.lie[rng:NextInteger(1, 2)] .. '"' or Story.Last[wrong].lie
	end
	local v = { final = true, kind = "edith", who = "edith", listed = "nobody else is expected", hello = Story.Last.hello, asks = Story.Last.asks, answers = answers, looks = 0, asked = {}, questions = 0 }
	v.model = Rigs.build("edith")
	v.home = D.VisitorSpot.CFrame * CFrame.new(0, 3, 0)
	v.model:PivotTo(v.home)
	v.model.Parent = workspace
	visit = v
	walk({ v.model }, v.home, STREET, 0, 8)
	for _, p in Players:GetPlayers() do p:SetAttribute("Vote", nil) end
	countVotes()
	set("Visitor", true)
	setPeep(true)
	knock(1)
	task.delay(1.1, voice, "edith", v.hello, v.model)
	caption("One more knock. It says it's Edith.")
	local start, again = os.clock(), false
	while not v.done and os.clock() - start < 120 and #Players:GetPlayers() > 0 do
		if not again and os.clock() - start > 60 then again = true knock(2) end
		setClock(350 + math.min(9, 9 * (os.clock() - start) / 120))
		task.wait(0.1)
	end
	finish("out")
	if v.choice == "in" then doorstep(v, "in") set("Door", nil) end
	removeVisitor()
	visit = nil
	if v.choice ~= "in" then return real and "porch" or "booth" end
	if not real then return "taken" end
	return kept.chores >= kept.all * 0.75 and kept.wrong <= 3 and "full" or "home"
end
-- Puts everyone where the ending needs them
local function setEnding(id)
	placeEdith(({ full = "home", home = "home", taken = "hall", porch = "path" })[id])
	if id == "full" then
		for i, who in ORDER do
			local m = Rigs.build(who, nil, nil, files[who] and files[who].wear or 1)
			m.Name = "Guest"
			m:PivotTo(CFrame.new(({ -8.5, -6, -3.4, 3.4, 6, 8.5 })[i], 4, -29.5 + (i % 2)) * CFrame.Angles(0, ({ -0.6, -0.45, -0.25, 0.25, 0.45, 0.6 })[i], 0))
			m.Parent = workspace
			table.insert(guests, m)
		end
	elseif id == "taken" then -- now one of the players is the one in the booth
		local c = Players:GetPlayers()[1] and Players:GetPlayers()[1].Character
		if not c then return end
		c.Archivable = true
		local m = c:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = true if d.Name ~= "HumanoidRootPart" then d.Transparency = 0 end end
		end
		m.Name = "You"
		m:PivotTo(CFrame.lookAt(Vector3.new(14.5, 4, -78.2), Vector3.new(13.1, 4, -77.1)))
		m.Parent = workspace
		table.insert(guests, m)
	end
end
local function found(id)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("Endings", mergeEndings(p:GetAttribute("Endings"), id))
		saveEndings(p)
		badge(p, id)
		if id == "full" then badge(p, "home") end
	end
end

local function night()
	clearGuests()
	table.clear(chores)
	choreSpots(false)
	set("Chores", "")
	set("Level", level)
	streak = 0
	set("Streak", 0)
	run += 1
	local mineRun = run
	breach, calling, callsLeft = false, false, Config.Calls
	table.clear(log)
	clearClues()
	shield, safeUntil, speedUntil = false, 0, 0
	table.clear(tables)
	allLit()
	tidy()
	mend()
	hint = nil
	if intruder then intruder:Destroy() intruder = nil end
	set("Door", nil)
	set("Event", nil)
	placeEdith("booth")
	if level == 1 and kept.all == 0 then set("Money", carry.money) carry.money = 0 end -- a new story starts with what was won in the depot; otherwise what you earned is yours to spend
	setCandles(Config.Candles)
	setPower(true)
	setClock(0)
	Lighting.ClockTime = 0
	for _, p in Players:GetPlayers() do setGhost(p, false) p:SetAttribute("Ready", nil) p:SetAttribute("Van", nil) end
	for _, p in Players:GetPlayers() do
		local id = tostring(p.UserId)
		giveJob(p, p:GetAttribute("Role") or carry.roles[id])
		if carry.soft[id] then p:SetAttribute("Soft", true) end
	end
	plan = makePlan()
	for _, p in Players:GetPlayers() do p:SetAttribute("Seen", nil) end
	set("Phase", "Story")
	sendAll()
	Tell:FireAllClients("story", table.find(Story, chapter), level)
	local ends = os.clock() + 52
	while os.clock() < ends do
		local all = true
		for _, p in Players:GetPlayers() do if ready(p) and not p:GetAttribute("Seen") then all = false end end
		if all then break end
		task.wait(0.2)
	end
	set("Phase", "Night")
	pickChores()
	if force.rush then plan = {} end
	caption("Night " .. level .. ". Last until 6 AM. There are jobs to do between knocks.")
	-- Greetings are made before the knock, so the first thing a visitor says is never late. Only greetings: the rest would give them away.
	local function prepare(i)
		if plan[i] then Tell:FireAllClients("ready", plan[i].who, { plan[i].hello }) end
		if level == #Story and (i == 1 or i > #plan - 1) then Tell:FireAllClients("ready", "edith", { Story.Last.hello }) end
	end
	prepare(1)
	task.spawn(roaming)
	if not force.rush then
		task.delay(4, function() if mineRun == run then radio(false) end end)
	end
	task.wait(force.rush and 1 or Config.Settle)
	local cuts = { [rng:NextInteger(3, 4)] = true, [rng:NextInteger(6, 7)] = true }
	local events, free, kinds = {}, {}, { "lights", "hide", "still" }
	for i = 2, #plan - 1 do if not cuts[i] then table.insert(free, i) end end
	rng:Shuffle(free)
	rng:Shuffle(kinds)
	for k = 1, math.min(3, level + 1, #free) do events[free[k]] = kinds[k] end -- two on the first night, then three
	local hour = 0
	for i, v in plan do
		setClock(v.time)
		walkSpeeds()
		if math.floor(v.time / 60) > hour then
			hour = math.floor(v.time / 60)
			for _, p in Players:GetPlayers() do if not living(p) then setGhost(p, false) end end
		end
		if cuts[i] and v.time >= safeUntil then
			blackout()
		end
		local start = os.clock()
		runVisit(v)
		if over() then break end
		prepare(i + 1)
		local left, from = math.max(Config.MinGap, Config.SlotSeconds - (os.clock() - start)), clockNow
		local steps = math.floor(left * 5)
		local news = (i == 3 or i == 6) and not events[i]
		local hintAt = not events[i] and rng:NextNumber() < Config.HintChance and steps > (news and 190 or 70) and rng:NextInteger(news and 135 or 20, steps - 45) or nil
		for s = 1, steps do
			setClock(from + (v.time + v.gap - from) * s / steps)
			if s == 15 and (i == 3 or i == 6) and not events[i] and get("Power") then radio(true) end
			if s == hintAt and get("Power") and not breach then tellHint(math.min(#plan, i + rng:NextInteger(1, 2))) end
			if events[i] and s == 20 and get("Power") and not breach then task.spawn(runEvent, events[i]) end
			task.wait(0.2)
			if breach then
				breach = false
				if get("Candles") > 0 then hunt("crawler") end
				if over() then break end
			end
		end
		while eventing do task.wait(0.1) end -- the next knock waits for it to be over
		if over() then break end
	end
	allLit()
	local won = not over()
	run += 1
	park(nil)
	while attacking do task.wait(0.1) end
	breach = false
	local ending
	if won then
		kept.chores += choreDone()
		kept.all += #chores
		for _, r in log do if r.lost then kept.wrong += 1 end end
		if level >= #Config.Nights then
			setPower(true)
			ending = lastKnock()
			setEnding(ending)
		end
	end
	if ending or not won then found(ending or "dark") end
	if won then for _, p in Players:GetPlayers() do badge(p, "morning") end end
	choreSpots(false)
	if not ending then placeEdith("booth") end
	set("Phase", "Results")
	for _, p in Players:GetPlayers() do p:SetAttribute("Carry", nil) end
	setPeep(false)
	clearClues()
	for _, p in Players:GetPlayers() do setGhost(p, false) p:SetAttribute("Ready", nil) end
	if ending == "taken" then setPower(false)
	elseif won then
		setClock(360)
		setPower(true)
		TweenService:Create(Lighting, TweenInfo.new(2.5), { ClockTime = 7.3 }):Play()
		sound("Birds")
	else setPower(false) end
	Tell:FireAllClients("results", { won = won, money = get("Money") or 0, log = log, morning = won and chapter.morning or nil, ending = ending, chores = choreDone(), jobs = #chores })
	if ending or #Players:GetPlayers() == 0 then level, kept = 1, { chores = 0, all = 0, wrong = 0 } elseif won then level += 1 end
	waitReady((ending or not won) and 100 or 60)
	Tell:FireAllClients("stopsound", "Birds")
end

Players.PlayerRemoving:Connect(function(p) last[p], tables[p], busy[p], spotOf[p] = nil, nil, nil, nil task.defer(countVotes) end)
local function arrive(p) -- a new character always appears in the hall; mid-game it goes to the house
	local function placed(c)
		c:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2)
		Rigs.girth(c, 3.2)
		if get("Phase") ~= "Lobby" and get("Phase") ~= nil then send(p, table.find(Players:GetPlayers(), p)) end
	end
	p.CharacterAdded:Connect(placed)
	if p.Character then task.spawn(placed, p.Character) end
	task.spawn(loadEndings, p)
	task.spawn(loadShop, p)
	task.spawn(function()
		while p.Parent and p.Presence ~= Enum.PlayerPresence.Connected do task.wait(0.5) end
		if not p.Parent then return end
		if get("Phase") == "Lobby" then return end -- the depot is too busy for announcements
		for _, q in Players:GetPlayers() do if q ~= p then caption(p.DisplayName .. " came to help.", q) end end
	end)
end
Players.PlayerAdded:Connect(arrive)
Players.PlayerRemoving:Connect(function(p) if get("Phase") == "Lobby" then return end for _, q in Players:GetPlayers() do if q ~= p then caption(p.DisplayName .. " went home.", q) end end end)
for _, p in Players:GetPlayers() do arrive(p) end
-- The hall: pick the job you would like. Who gets it is settled when the van arrives.
local function takeRole(p, id)
	if get("Phase") ~= "Lobby" then return end
	p:SetAttribute("Role", id)
end
for _, r in Config.Roles do map.Lobby[r.id].Role.Triggered:Connect(function(p) takeRole(p, r.id) end) end
Players.PlayerAdded:Connect(function(p)
	if get("Phase") ~= "Lobby" and get("Phase") ~= nil then giveJob(p, carry.roles[tostring(p.UserId)])
	end
end)

if RunService:IsStudio() then -- lets tests see the plan and skip waiting; never exists in the live game
	local f = Instance.new("BindableFunction")
	f.Name, f.Parent = "Debug", script
	f.OnInvoke = function(what, a)
		if what == "roam" then return task.spawn(roam, a) and nil end
		if what == "radio" then return radio(a) end
		if what == "hint" then return a and hintFor(a) or tellHint(1) end
		if what == "ending" then -- the last scene, without playing up to it
			setEnding(a)
			set("Phase", "Results")
			if a == "taken" or a == "dark" then setPower(false) else setPower(true) end
			Lighting.ClockTime = (a == "taken" or a == "dark") and 0 or 7.3
			Tell:FireAllClients("results", { won = a ~= "dark", money = 0, log = {}, ending = a ~= "dark" and a or nil, chores = 0, jobs = 0 })
			return nil
		end
		if what == "deal" then -- plans for many nights, to see how mixed they are
			local keep, all = table.clone(files), {}
			for i = 1, 200 do
				local row = {}
				for k, v in makePlan() do row[k] = v.who .. ":" .. v.kind .. ":" .. tostring(v.flaw) .. ":" .. v.time end
				all[i] = table.concat(row, " ")
			end
			files = keep
			return table.concat(all, "\n")
		end
		if what == "visit" then return visit and { kind = visit.kind, who = visit.who, item = visit.item, flaw = visit.flaw, why = visit.why, alibi = visit.alibi, kindOf = visit.kind, after = visit.after, listed = visit.listed, looks = visit.looks, done = visit.done } end
		if what == "log" then return log end
		if what == "plan" then level = a or level return { makePlan(), files } end
		if what == "power" then setPower(a) end
		if what == "force" then force = a or {} end
		if what == "kept" then kept = a end
		if what == "scare" then for _, p in Players:GetPlayers() do Tell:FireClient(p, "scare", a) end end
		if what == "money" then set("Money", a) end
		if what == "answer" then local g = tables[Players:GetPlayers()[1]] return g and g.answer end
		if what == "receipt" then -- what a purchase does, without buying anything
			Config.Shop[a[1]].product = a[2]
			return tostring(grant({ PlayerId = Players:GetPlayers()[1].UserId, ProductId = a[2], PurchaseId = a[3] }))
		end
		if what == "chores" then return chores end
		if what == "attack" then task.spawn(attack, a) end
		if what == "repick" then force.jobs = a pickChores() end
		if what == "candles" then setCandles(a) end
		if what == "blackout" then blackout() end
		if what == "event" then task.spawn(runEvent, a) end
		if what == "hunt" then task.spawn(hunt, a[1], a[2]) end -- a kind, and for how many seconds
		if what == "kind" and plan[a[1]] then -- turn a coming visitor into another kind
			local v = plan[a[1]]
			v.kind, v.flaw, v.why = a[2], nil, "Test."
		end
		return nil
	end
end

set("Hunt", false)
set("Visitor", false)
setPeep(false)
-- A van brought these people here, or this is the depot itself
do
	while #Players:GetPlayers() == 0 do task.wait(0.1) end
	local own = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
	local data = Players:GetPlayers()[1]:GetJoinData().TeleportData
	local van = type(data) == "table" and data.van == true
	if own or van and RunService:IsStudio() then
		inNight = true
		if van then -- players could have changed this on the way, so nothing in it is trusted blindly
			carry.money = math.clamp(tonumber(data.money) or 0, 0, Config.GameLimit * 8)
			carry.count = math.clamp(tonumber(data.count) or 1, 1, 4)
			carry.roles = type(data.roles) == "table" and data.roles or {}
			carry.soft = type(data.soft) == "table" and data.soft or {}
		end
		set("Phase", "Travel")
		local stop = os.clock() + 25
		while os.clock() < stop do
			local n = 0
			for _, p in Players:GetPlayers() do if ready(p) then n += 1 end end
			if n >= carry.count then break end
			task.wait(0.2)
		end
	end
end
while true do
	while not anyReady() do task.wait(0.2) end
	if not inNight then
		level, kept, carry = 1, { chores = 0, all = 0, wrong = 0 }, { money = 0, roles = {}, soft = {}, count = 1 }
		clearGuests()
		depot()
	end
	local ok, err = pcall(night)
	if not ok then
		warn("Night stopped early:", err)
		removeVisitor()
		visit = nil
		run += 1
		hunting, attacking, eventing, darkened = false, false, false, false
		if intruder then intruder:Destroy() intruder = nil end
		set("Door", nil)
		set("Event", nil)
		set("Hunt", false)
		task.wait(2)
	end
end
