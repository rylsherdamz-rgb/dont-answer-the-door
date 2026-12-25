-- The story, one chapter a night. Each chapter has three facts from the radio.
-- Real people's stories always fit the facts ("ok"). A liar's story breaks one ("lie").
local Story = {
	{
		title = "The Rule",
		shots = { "porch", "booth", "candles", "radio" },
		lines = {
			"Edith Marlow lives at 14 Hollow Lane. Her letter asks you to mind the house for five nights.",
			"Somebody is standing in the phone booth by the gate. She looks just like Edith.",
			"There are three candles in the hall, and a note. \"Never let them all go out.\"",
			"Things will knock tonight, looking like Edith's neighbours. Listen to the radio. They always get the news wrong.",
		},
		diary = "They wear a face well, but they don't live here. Ask where they've been. Ask who they passed on the road. Then check. I always check.",
		morning = "Some of last night's visitors were real people. The rest were something else.",
		facts = {
			{ say = "Mill Bridge washed away at nine o'clock.", ok = { "I came the long way round. The river took the bridge.", "With Mill Bridge gone, it's an hour's detour." }, lie = { "Easy trip. I came straight over Mill Bridge.", "I stopped on Mill Bridge to look at the river." } },
			{ say = "The street lamps on Elm Road are out.", ok = { "Elm Road is pitch black. I felt my way along the wall.", "I nearly tripped out there. No lamps on Elm Road." }, lie = { "Elm Road looks lovely with its lamps lit.", "I read my watch under a lamp on Elm Road." } },
			{ say = "The church bell has no rope and can't be rung.", ok = { "It's strange not hearing the church bell.", "I lost track of time without the bell." }, lie = { "The church bell rang as I walked past.", "I heard the bell strike and hurried over." } },
		},
	},
	{
		title = "The Empty House",
		shots = { "neighbour", "booth", "hall", "radio" },
		lines = {
			"Edith isn't away. The neighbours say she went missing a year ago.",
			"They all see her in the booth at night. They all say it isn't her.",
			"So who wrote you that letter last week, in her handwriting?",
			"The radio is on again. Remember what it says.",
		},
		diary = "The smiling one is patient. It comes a little closer each time you look. Three looks tell you. Four is one too many. On the camera it never shifts its feet.",
		morning = "There's a second set of footprints on the porch. They only lead in.",
		facts = {
			{ say = "The bakery on the corner closed for good on Monday.", ok = { "I miss the bakery. The corner's so dark now.", "The corner's empty with the bakery shut." }, lie = { "I just came from the bakery. It was warm in there.", "I picked something up at the bakery tonight." } },
			{ say = "There has been no rain since Sunday.", ok = { "The road's bone dry. It's dusty, even.", "Dry night, at least. Cold, though." }, lie = { "I'm soaked. It's pouring at the end of the lane.", "I waited for the rain to stop before coming." } },
			{ say = "The late train was cancelled.", ok = { "The station's locked up. No late train.", "Nobody's about. The late train never ran." }, lie = { "I came in on the late train.", "I walked over with people from the late train." } },
		},
	},
	{
		title = "The Diary",
		shots = { "bedroom", "hall", "candles", "booth" },
		lines = {
			"It's all in Edith's diary. She answered this door for forty nights, and wrote down how each of them works.",
			"The people on the list are her real neighbours. They're the only ones she ever meant to let in.",
			"On the last night she wrote, \"I was so tired. I let the wrong one in.\"",
			"It took her, and it kept her face. That's what is standing in the booth.",
		},
		diary = "The long one folds itself up small for the peephole. It can't fold for a camera. Look at the porch lamp. If its head is higher than the lamp, it isn't a neighbour.",
		morning = "Somebody wrote in the diary while you slept. \"Open the door, dear.\" It isn't Edith's handwriting.",
		facts = {
			{ say = "The Crown Inn is closed for repairs.", ok = { "I'd have stopped at the Crown, but it's boarded up.", "Nowhere to warm up with the Crown closed." }, lie = { "I've been in the Crown Inn all evening.", "They were singing in the Crown when I passed." } },
			{ say = "A fallen tree has blocked North Road.", ok = { "I turned back at the tree on North Road.", "North Road's blocked. I came by the south side." }, lie = { "I came down North Road. Not a soul on it.", "North Road was clear all the way." } },
			{ say = "The school hall burned down last night.", ok = { "You can still smell smoke from the school.", "They've roped off the school after the fire." }, lie = { "I was at the school hall for the concert.", "The school hall's lit up. There's a dance on." } },
		},
	},
	{
		title = "Whoever Lets Them In",
		shots = { "booth", "window", "graves", "candles" },
		lines = {
			"The thing in the booth can't come in unless somebody opens the door. So it wrote to you, and signed it \"Edith\".",
			"It sends the others to knock first. It's waiting for you to get tired, like she did.",
			"There's an empty grave behind the church. The neighbours dug it for Edith, but they never found her.",
			"She isn't dead. It has to keep her for as long as it wears her face.",
		},
		diary = "If the lights fail, don't wait. The crawling one hates light and never knocks. Fix the fuse, or be ready at the windows.",
		morning = "The phone rang at dawn. It was Edith's voice, asking if you slept. It wasn't Edith.",
		facts = {
			{ say = "The churchyard gate is chained shut.", ok = { "I went round the churchyard. The gate's chained.", "They've put a chain on the churchyard gate." }, lie = { "I cut through the churchyard. It's quicker.", "The churchyard gate was open, so I sat a while." } },
			{ say = "The fair left town yesterday.", ok = { "The field's just mud now the fair's gone.", "It's quiet without the fair." }, lie = { "I can still hear the fair from the lane.", "I won a prize at the fair tonight." } },
			{ say = "Buses stopped running at six.", ok = { "I had to walk. No buses after six.", "I missed the last bus at six." }, lie = { "The ten o'clock bus dropped me at the corner.", "I sat at the back of the bus all the way here." } },
		},
	},
	{
		title = "The Last Guest",
		shots = { "candles", "booth", "porch", "radio" },
		lines = {
			"Edith's last page says, \"If a candle still burns on the fifth morning, it has to give me back.\"",
			"The thing in the booth knows. It will try the door itself tonight, with her face and her voice.",
			"So the last knock could be Edith, or it could be the thing that took her. Only Edith gets every answer right.",
			"Check every word. Keep one candle burning.",
		},
		diary = "I kept this door for forty nights. When I knock, make me prove it. And look past me. If it's really me, that thing will still be out there in the booth.",
		morning = "The sun is up.",
		facts = {
			{ say = "Every shop on the lane shut at noon.", ok = { "Every shutter on the lane is down.", "I couldn't buy a thing. All shut since noon." }, lie = { "I stopped at the shop on the lane an hour ago.", "The shop on the lane is still open, you know." } },
			{ say = "The river has frozen over.", ok = { "The river's solid ice.", "You can't hear the river. It's frozen." }, lie = { "The river's running fast tonight.", "I watched the boats on the river." } },
			{ say = "The town clock stopped at ten.", ok = { "The town clock's stuck at ten.", "I can't tell the time. The town clock's stopped." }, lie = { "The town clock just struck, so I'm on time.", "I checked the town clock. It's right." } },
		},
	},
}

-- The last knock of the last night. It is really Edith, or it is the thing from the booth, which gets one answer wrong.
Story.Last = {
	hello = "\"It's me. It's Edith. May I come home?\"",
	asks = { "What did you leave me?", "How long did you stay?", "What's the news?" },
	{ ok = "\"Three candles, and one rule.\"", lie = "\"Two candles, and one rule.\"" },
	{ ok = "\"Forty nights. I counted them all.\"", lie = "\"Fourteen nights. I counted them all.\"" },
}

-- How the story can end. "hint" is shown for endings a player hasn't found.
Story.Endings = {
	full = {
		hint = "Look after the house. Know her when you see her.",
		title = "A Full House",
		lines = {
			"The real Edith steps inside and touches the wall, as if to check the house is still there.",
			"The clock is wound. The plant is green. There's a place set for her at the table.",
			"\"You kept it,\" she says. \"You kept all of it.\"",
			"By breakfast the whole lane is on the porch. For the first time in a year, nobody at number 14 is afraid of the door.",
		},
	},
	home = {
		hint = "Let the right one in.",
		title = "Edith Comes Home",
		lines = {
			"The real Edith steps inside. The candles don't even flicker.",
			"The house is dusty, and the neighbours are wary. She doesn't mind. She's been gone a year, and she's home.",
			"Across the lane, the thing with her face hangs up the phone and walks away.",
			"You pick up your bag and go out by the front door. Edith watches you all the way down the path. Nothing follows.",
		},
	},
	taken = {
		hint = "Let the wrong one in.",
		title = "Whoever Lets Them In",
		lines = {
			"It wasn't Edith. It had her face and her voice, and it had one answer wrong.",
			"It walks down the hall and blows out the candles, one by one. By morning you're missing too.",
			"Somebody is standing in the booth again. It wears your face now, and it's writing a kind letter to somebody new.",
		},
	},
	porch = {
		hint = "Be too careful.",
		title = "Left on the Porch",
		lines = {
			"You don't open the door. But that was really Edith, and everything she told you was true.",
			"She waits until the sun is up. Then she walks back down the lane, and nobody sees her again.",
			"There are three new candles on the step, and a note. \"You did what I taught you. It's still out there. Mind the door, dear.\"",
			"You leave while it's light. You got out, and she didn't get in.",
		},
	},
	booth = {
		hint = "Look past her.",
		title = "The Empty Booth",
		lines = {
			"You don't open the door. The thing smiles with Edith's mouth, and then it isn't there.",
			"The booth is empty, and its phone is ringing. This time it's the real Edith. \"It let me go. I'm walking home.\"",
			"Nothing knocks at number 14 again. She comes up the path as the sun does.",
			"You walk out past the booth. It's only a booth now.",
		},
	},
	dark = {
		title = "The House Went Dark",
		hint = "Lose every candle.",
		lines = {
			"The last candle goes out. So does everything else.",
			"You run for the front door. It's only a few steps. You nearly make it.",
			"In the morning you're all out on the porch, looking at the lane. None of you blinks.",
			"In the booth, somebody picks up the phone. There's a house on Hollow Lane that needs looking after.",
		},
	},
}
return Story
