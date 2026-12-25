-- Everybody's voice. Lines are spoken with Roblox's text-to-speech; monsters go through extra effects.
-- Roblox allows 1 + 6 per player new lines a minute, so spoken lines are kept and used again. If one can't be made, the text is still on screen.
local SoundService = game:GetService("SoundService")
local Voice = {}

-- Who sounds like what. "id" is one of Roblox's voices, "pitch" is in semitones.
local WHO = {
	vale = { id = "2", pitch = -2, speed = 0.9 },
	pip = { id = "7", pitch = 2, speed = 1.12 },
	reed = { id = "4", pitch = -1, speed = 1 },
	sam = { id = "3", pitch = -1, speed = 1 },
	nell = { id = "8", pitch = 0, speed = 1.02 },
	moss = { id = "5", pitch = -4, speed = 0.86 },
	edith = { id = "6", pitch = -3, speed = 0.82 },
	story = { id = "1", pitch = -2, speed = 0.94, mix = "room" },
	radio = { id = "11", pitch = 0, speed = 1, mix = "radio" },
	mimic = { id = "2", pitch = -7, speed = 0.78, mix = "beast" },
	smiler = { id = "8", pitch = 4, speed = 0.7, mix = "beast" },
	long = { id = "1", pitch = -12, speed = 0.62, mix = "beast" },
	crawler = { id = "6", pitch = -9, speed = 0.85, mix = "beast" },
}
-- Effects in order, each with its settings. A "both" step plays the voice twice at once: as it is, and shifted.
local MIX = {
	door = { { "AudioEqualizer", { HighGain = -16, MidGain = -3, LowGain = 2 } } }, -- through the wood
	peep = { { "AudioEqualizer", { HighGain = -5, MidGain = 0, LowGain = 1 } } },
	phone = { { "AudioEqualizer", { LowGain = -40, HighGain = -14, MidGain = 5 } }, { "AudioDistortion", { Level = 0.35 } } },
	radio = { { "AudioEqualizer", { LowGain = -30, HighGain = -8, MidGain = 4 } }, { "AudioDistortion", { Level = 0.45 } } },
	room = { { "AudioReverb", { WetLevel = -14, DryLevel = 0, DecayTime = 1.6 } } },
	almost = { { "AudioPitchShifter", { Pitch = 0.88 } }, { "AudioReverb", { WetLevel = -5, DryLevel = 0, DecayTime = 3 } } }, -- a neighbour's voice, not quite right
	beast = { { "both", 0.55 }, { "AudioDistortion", { Level = 0.38 } }, { "AudioReverb", { WetLevel = -5, DryLevel = 0, DecayTime = 3.4 } } },
}

local shelf = Instance.new("Folder")
shelf.Name, shelf.Parent = "Voices", SoundService
local function new(class, parent, props)
	local x = Instance.new(class)
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
local function wire(a, b) return new("Wire", b, { SourceInstance = a, TargetInstance = b }) end
local speaker = new("AudioDeviceOutput", shelf)
local master = new("AudioFader", shelf, { Volume = 1 })
wire(master, speaker)
do -- ears, for voices that come from a place in the world
	local ears
	local function hear()
		if ears then ears:Destroy() end
		ears = new("AudioListener", workspace.CurrentCamera)
		wire(ears, master)
	end
	hear()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hear)
end

local function chain(mix, parent, out) -- returns where the voice goes in
	local first = new("AudioFader", parent)
	local last = first
	for _, step in MIX[mix] or {} do
		if step[1] == "both" then
			local low, join = new("AudioPitchShifter", parent, { Pitch = step[2] }), new("AudioFader", parent)
			wire(last, low) wire(last, join) wire(low, join)
			last = join
		else
			local fx = new(step[1], parent, step[2])
			wire(last, fx)
			last = fx
		end
	end
	wire(last, out)
	return first
end

local loading, waiting, nextAsk = false, 0, 0
local made, order = {}, {} -- finished lines by voice and words
local ONES = string.split("one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen", " ")
local TENS = string.split("ten twenty thirty forty fifty sixty seventy eighty ninety", " ")
local function spell(n) -- Roblox's text filter refuses some lines with figures in them, so numbers are written out
	n = tonumber(n)
	if n == 0 then return "zero" end
	local o = {}
	if n >= 100 then table.insert(o, spell(n // 100) .. " hundred") n %= 100 if n > 0 then table.insert(o, "and") end end
	if n >= 20 then table.insert(o, TENS[n // 10]) n %= 10 end
	if n > 0 then table.insert(o, ONES[n]) end
	return table.concat(o, " ")
end
local function clean(str) return (str:gsub("<.->", ""):gsub('"', ""):gsub("%d+", spell):gsub("%s+", " ")) end
local function line(who, words)
	local key = who .. "|" .. words
	local v = made[key]
	if v then return v end
	local w = WHO[who]
	v = { sound = new("AudioTextToSpeech", shelf, { Text = words:sub(1, 300), VoiceId = w.id, Pitch = w.pitch, Speed = w.speed, AutoLocalize = false, Volume = 1.6 }) }
	made[key] = v
	table.insert(order, key)
	if #order > 60 then local old = made[order[1]] made[order[1]] = nil table.remove(order, 1) old.sound:Destroy() end
	task.spawn(function()
		local asked = os.clock()
		waiting += 1
		while true do -- one at a time, and again if Roblox says it's too soon
			while loading or os.clock() < nextAsk do task.wait(0.05) end
			loading = true
			local ok, how = pcall(function() return v.sound:LoadAsync() end)
			loading, nextAsk = false, os.clock() + 1.1
			v.good = ok and how == Enum.AssetFetchStatus.Success
			if v.good or os.clock() - asked > 12 or made[key] ~= v then break end
			task.wait(1.5 + waiting * 0.5)
		end
		waiting -= 1
		v.done = true
		if not v.good and made[key] == v then made[key] = nil local i = table.find(order, key) if i then table.remove(order, i) end end -- try again next time
	end)
	return v
end
-- Gets lines ready, so they start without a wait
function Voice.ready(who, lines) if master.Volume > 0 then for _, s in lines do if s ~= "" then line(who, clean(s)) end end end end

local slots = {}
function Voice.hush(slot)
	local s = slots[slot]
	if not s then return end
	slots[slot] = nil
	s.playing = false
	if s.sound and s.sound.Parent then s.sound:Pause() end
	if s.gear then s.gear:Destroy() end
end
-- how: { mix, at = a part to speak from, slot = one line at a time in each, late = give up after this many seconds, began = function(seconds) }
local heard = { till = 0 }
function Voice.say(who, words, how)
	how = how or {}
	local slot = how.slot or who
	if slot == "visitor" and heard.words == words and os.clock() < heard.till then return slots[slot] or { playing = false } end -- not twice in a row
	Voice.hush(slot)
	local s = { playing = true }
	slots[slot] = s
	if master.Volume == 0 or not WHO[who] or not words or words == "" then s.playing = false return s end
	task.spawn(function()
		local v, asked = line(who, clean(words)), os.clock()
		while not v.done and os.clock() - asked < (how.late or 4) do task.wait() end
		if slots[slot] ~= s then return end
		if not v.good or how.at and not how.at:IsDescendantOf(workspace) then slots[slot] = nil s.playing = false return end
		local home = how.at or shelf
		s.sound, s.gear = v.sound, new("Folder", home, { Name = "Speech" })
		local out = master
		if how.at then
			out = new("AudioEmitter", how.at)
			out:SetDistanceAttenuation({ [0] = 1, [10] = 0.85, [30] = 0.45, [60] = 0.12, [90] = 0 })
			s.gear.Destroying:Once(function() out:Destroy() end)
		end
		wire(v.sound, chain(how.mix or WHO[who].mix, s.gear, out)).Parent = s.gear
		v.sound.TimePosition = 0
		v.sound:Play()
		if slot == "visitor" then heard.words, heard.till = words, os.clock() + v.sound.TimeLength + 8 end
		if how.began then how.began(v.sound.TimeLength) end
		local ends = os.clock() + v.sound.TimeLength + 0.1
		while os.clock() < ends and slots[slot] == s do task.wait(0.05) end
		s.playing = false
		if slots[slot] == s then
			task.wait(2.5) -- lets the echo die away
			if slots[slot] == s then Voice.hush(slot) end
		end
	end)
	return s
end
function Voice.set(on) master.Volume = on and 1 or 0 if not on then for k in table.clone(slots) do Voice.hush(k) end end end
function Voice.on() return master.Volume > 0 end

return Voice
