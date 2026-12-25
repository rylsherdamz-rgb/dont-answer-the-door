-- Every number and line of dialogue you are likely to tune lives here.
return {
	Vans = { 4, 4, 4, 4, 4, 4 }, -- the vans in the depot, and how many people fit in each
	VanWait = 25, -- once someone gets in, how long the others have
	VanFull = 5, -- a full van leaves after this
	SlotSeconds = 75, -- real seconds for 45 minutes on the house clock, from one knock to the next
	MinGap = 22, -- there is always at least this much quiet between visitors
	Settle = 20, -- quiet time before the first knock
	WindowTime = 12, -- seconds to lock a window
	CrawlDelay = 18, -- seconds of darkness before the Crawler comes
	CallTime = 8, -- halved for the Caller
	Calls = 2, -- phone calls each night
	NoAnswer = 0.35, -- how often the phone rings out even though a monster is at the door
	HuntTime = 30,
	HeadStart = 6, -- seconds to hide before it comes in
	Comeback = { 0.2, 0.25, 0.3, 0.35, 0.4 }, -- how often something you turned away tries a window, each night
	HuntSpeed = { mimic = 11.5, smiler = 11.5, long = 10.5, crawler = 12.5 },
	Monsters = { mimic = "The Mimic", smiler = "The Smiler", long = "The Long Guest", crawler = "The Crawler" },
	Visits = 8,
	-- Quiet signs outside while somebody is at the door. Nothing in the game explains them. Each one is always true, but they don't always show up.
	Omens = { person = { "breath", "prints" }, thing = { "hush", "lamp", "houses", "watcher", "porch" }, personChance = 0.5, thingChance = 0.7 },

	-- Random events between knocks. "warn" is how long there is to get ready, "last" how long it stays.
	EventPay = 40, -- for getting through one
	Events = {
		lights = { warn = 22, last = 16, title = "Lights out", line = "It's drawn to the light. Switch off every room, and your flashlight.",
			then_title = "It's at the windows", then_line = "Keep every light off.", caption = "Something tall is coming up the lane, looking for a lit window.",
			say = { "Somebody is home.", "Which room are you in?" }, done = "It saw nothing but a dark house." },
		hide = { warn = 15, last = 20, title = "Hide", line = "The back door is open. Get into a hiding place.",
			then_title = "It's in the house", then_line = "Stay where you are.", caption = "The back door just opened by itself.", done = "It looked, and found nobody." },
		still = { warn = 4, last = 9, slack = 1.5, title = "Stop walking", line = "The lights are gone. It can't see you, but it can hear you.",
			then_title = "Don't move", then_line = "It's listening for footsteps.", caption = "Every light just went out. Stand still.",
			say = { "I heard a step.", "Breathe quieter." }, done = "It heard nothing, and crawled away." },
	},
	-- Things the radio lets slip between knocks. Always true of somebody still to come tonight, never who or when.
	HintChance = 0.6,
	Hints = {
		human = { "$name was seen on the lane tonight. Just walking. Just $name.", "A caller says $name waved to her this evening. It was a warm hand.", "Somebody you can trust is still out in the cold tonight." },
		story = { "One of them hasn't been listening to the news.", "Ask them about the news tonight. Somebody gets it wrong." },
		item = { "Look at their hands, dear listeners. Somebody brought the wrong thing.", "Were you expecting $said? Look twice." },
		list = { "Keep your list close. Somebody on the lane was never invited.", "If you were expecting $listed, make sure it's $listed." },
		number = { "Somebody out there nearly has the number right. Nearly.", "Check every number tonight. All the digits." },
		next = { "Ask them who's behind them. One of them doesn't know.", "Somebody will say they passed a neighbour. They didn't." },
		wear = { "Somebody has put on the wrong clothes tonight.", "$name was dressed differently this morning, a caller says." },
		ride = { "There's no $car on the lane tonight. Listen for the engine.", "Somebody will say they drove. Look at the street." },
		owner = { "Nobody has seen Edith Marlow for a year. If you see her tonight, you haven't.", "The lady of the house is not coming home tonight. Remember that." },
		smiler = { "A listener says her neighbour got closer every time she looked. She has stopped looking.", "If one of them never fidgets, don't look a third time." },
		long = { "Measure them against the porch lamp, dear listeners.", "One of them had to bend down to knock. Use your camera." },
	},
	-- Hiding places with no door or cloth: how far off something in the house can see you in there
	InView = { UnderTable = 17, BehindSofa = 9, BehindBoxes = 9 },
	Candles = 3,
	Pay = 50,
	Streak = 25, -- extra for each good call in a row, up to three

	-- Scares that come on their own, separately for each player
	ScareGap = { 45, 95 }, -- seconds between them
	FaceGap = 130, -- seconds at least between two that fill the screen

	-- The shop. "cash" is money earned in the game. "product" is a developer product id from the Creator Dashboard;
	-- while it's 0 the thing can only be bought with game money. Prices in Robux are set on the dashboard.
	Shop = {
		{ id = "scare", name = "Send a scare", text = "Everyone else gets a fright. On your own, you do.", cash = 75, product = 3751237499 },
		{ id = "candle", name = "Relight a candle", text = "Get back one candle that went out.", cash = 250, product = 3751237609 },
		{ id = "calls", name = "Two more phone calls", text = "For tonight, on top of the usual two.", cash = 100, product = 3751237610 },
		{ id = "guard", name = "Officer Reed on watch", text = "The next monster to get in is chased off.", cash = 300, product = 3751237627 },
	},
	Lantern = { pass = 2132882658, name = "Edith's lantern", text = "A wider, brighter light. Yours for good." }, -- a game pass

	-- The two games in the hall
	GamePay = 10, -- for each right answer
	GameLimit = 100, -- the most each player can earn from them before a night

	-- Badge ids from the Creator Dashboard. 0 means it isn't set up yet.
	Badges = { morning = 265615566278498, home = 3289915339382450, full = 2645593953201392, taken = 3236433589548368, booth = 3164805804562112 },

	Sounds = {
		Ambience = "rbxassetid://9119386571",
		Heartbeat = "rbxassetid://9043365842",
		Sting = "rbxassetid://1846887425",
		Jump = "rbxassetid://1837950656",
		Screech = "rbxassetid://9113985604", -- played faster than it was recorded
		Whisper = "rbxassetid://9125440141",
		Creak = "rbxassetid://9120829478",
		Birds = "rbxassetid://9112831284",
		Engine = "rbxassetid://9112938032",
		VanDoor = "rbxassetid://9116887564",
		Click = "rbxassetid://9120484518",
		Crickets = "rbxassetid://9112764023",
		Glass = "rbxassetid://9114592716",
		Ring = "rbxassetid://9114566732",
		Slam = "rbxassetid://9114129572",
		Piano = "rbxassetid://9042154951",
	},

	Roles = {
		{ id = "Doorkeeper", job = "Peephole and questions", perk = "Asks 3 questions at the door, not 2" },
		{ id = "Watcher", job = "Security cameras", perk = "Reads the cameras twice as fast" },
		{ id = "Caller", job = "Guest list and phone", perk = "Phone calls connect twice as fast" },
		{ id = "Fixer", job = "Fuse box, window locks and chores", perk = "Does fuses, locks and chores twice as fast" },
	},

	-- Each night every person gets a new number and one of two outfits. The guest list page shows them.
	People = {
		vale = {
			name = "Mrs. Vale", items = { "pie", "umbrella" }, wear = { "red scarf", "green scarf" }, ride = "Comes on foot",
			hello = { "\"Hello, dear. It's only me.\"", "\"It's bitter out here. May I come in?\"", "\"Oh good, you're still up.\"" },
			file = "House number %d", who = "\"Mrs. Vale, dear. Number %d.\"",
			help = "She relit a candle.",
		},
		pip = {
			name = "Pip the courier", items = { "pizza", "parcel" }, wear = { "red cap", "blue cap" }, ride = "Comes in a white van", car = "white van",
			hello = { "\"Delivery! Sorry it's so late.\"", "\"Last stop of the night.\"", "\"Hi. Is this the right house?\"" },
			file = "Van %d", who = "\"Pip. I drive van %d.\"",
			help = "Everyone runs faster for a while.",
		},
		reed = {
			name = "Officer Reed", items = { "radio", "clipboard" }, wear = { "red armband", "white armband" }, ride = "Comes in a police car", car = "police car",
			hello = { "\"Evening. Just doing my rounds.\"", "\"Everything all right in there?\"", "\"We've had calls about this street.\"" },
			file = "Badge number %d", who = "\"Officer Reed. Badge number %d.\"",
			help = "The next monster to get in will be chased off.",
		},
		sam = {
			name = "Sam the electrician", items = { "toolbox", "lantern" }, wear = { "yellow hard hat", "white hard hat" }, ride = "Comes on foot",
			hello = { "\"You called about the lights?\"", "\"I came as fast as I could.\"", "\"Is your power still acting up?\"" },
			file = "Job number %d", who = "\"Sam. I'm here for job number %d.\"",
			help = "The power stays on for two hours.",
		},
		nell = {
			name = "Nurse Nell", items = { "aid", "flowers" }, wear = { "white jumper", "blue jumper" }, ride = "Comes on foot",
			hello = { "\"I saw your light on. Are you hurt?\"", "\"Long shift. Can I sit down a minute?\"", "\"It's Nell, from the clinic.\"" },
			file = "Ward number %d", who = "\"Nell. I'm on ward %d.\"",
			help = "You get one more phone call.",
		},
		moss = {
			name = "Mr. Moss the undertaker", items = { "wreath", "candle" }, wear = { "black top hat", "white top hat" }, ride = "Comes on foot",
			hello = { "\"Good evening. Nobody has died. Not yet.\"", "\"I was passing. I am always passing.\"", "\"You look pale. May I come in?\"" },
			file = "Plot number %d", who = "\"Moss. I keep the graves. Mine is plot %d.\"",
			help = "He left $40 on the table.",
		},
		edith = { -- never on the list, and never really her
			name = "Edith Marlow", items = { "candle", "flowers" }, wear = { "grey coat", "grey coat" }, ride = "",
			hello = { "\"It's Edith. I've lost my key, dear.\"", "\"This is my house. Why is the door locked?\"", "\"You got my letter. Let me in now.\"" },
			file = "%d", who = "\"Edith Marlow. Number 14. I live here.\"",
			help = "",
		},
	},
	-- Jobs for the quiet time. Each step has a spot in the house called <id><step>. "done" is what you learn about Edith.
	ChoresPerNight = { 4, 5, 6, 6 }, -- by how many are in the house
	ChorePay = 10,
	Chores = {
		{ id = "dishes", steps = { "Clear the kitchen table", "Wash the dishes in the sink" }, done = "One cup has fresh lipstick on it. It isn't yours." },
		{ id = "laundry", steps = { "Get the laundry from the utility room", "Put it in the bedroom chest" }, done = "Every nightdress is folded the same way. Edith's way." },
		{ id = "clock", steps = { "Wind the hall clock" }, done = "The clock runs steady again. Edith wound it every night." },
		{ id = "plant", steps = { "Fill the watering can in the kitchen", "Water the plant in the hall" }, done = "A year without her, and the plant never died." },
		{ id = "dust", steps = { "Dust the living room bookcase" }, done = "A photo falls out. Edith, with all her neighbours at her table." },
		{ id = "cat", steps = { "Get cat food from the utility room", "Fill the bowl in the kitchen" }, done = "You've never seen a cat here. The bowl is always empty by morning." },
		{ id = "table", steps = { "Take a plate from the kitchen counter", "Set a place for Edith" }, done = "One place set for Edith. She'd have liked that." },
		{ id = "bin", steps = { "Tie up the rubbish in the kitchen", "Put the bag in the utility crate" }, done = "There are photographs in the bag. All of them are of you." },
		{ id = "bed", steps = { "Make Edith's bed" }, done = "The sheets are still warm. Nobody has slept here." },
		{ id = "mirror", steps = { "Wipe the bedroom mirror" }, done = "The handprint was on the inside of the glass." },
		{ id = "picture", steps = { "Straighten the picture in the hall" }, done = "Your name is written on the back. The ink is old." },
		{ id = "mop", steps = { "Get the mop from the utility room", "Mop the footprints in the hall" }, done = "The footprints only go one way. In." },
		{ id = "post", steps = { "Pick up the letters by the door", "Leave them on the kitchen counter" }, done = "They're all for Edith. The newest was posted today." },
		{ id = "trap", steps = { "Check the kitchen mousetrap", "Check the utility room mousetrap", "Check the bedroom mousetrap" }, done = "All three have snapped shut. There's only grey hair in them." },
		{ id = "tea", steps = { "Make a cup of tea at the stove", "Leave the tea by the armchair" }, done = "Edith had one every night at this hour. You look back, and it's half gone." },
		{ id = "piano", steps = { "Play Edith's song on the piano" }, sound = "Piano", done = "You stopped playing before the song did." },
	},
	Items = { aid = "a first aid box", flowers = "a bunch of flowers", wreath = "a wreath", candle = "a candle", pie = "a pie", umbrella = "an umbrella", pizza = "a pizza box", parcel = "a parcel", radio = "a radio", clipboard = "a clipboard", toolbox = "a toolbox", lantern = "a lantern" },
	-- Difficulty. Winning moves you to the next night; the last row repeats.
	Nights = {
		{ monsters = 4, answer = 75 },
		{ monsters = 4, answer = 70 },
		{ monsters = 5, answer = 64 },
		{ monsters = 5, answer = 58 },
		{ monsters = 6, answer = 52 },
	},
	-- What they say out loud. "thanks" is a neighbour let in, "sorry" is one turned away.
	Say = {
		vale = { thanks = { "Bless you, dear.", "Oh, it's lovely and warm in here." }, sorry = { "Oh. Well. Goodnight, then.", "I've known you a year, dear. Shame on you." } },
		pip = { thanks = { "Cheers. You're a lifesaver.", "Thanks. It's freezing out there." }, sorry = { "Seriously? I walked up here for nothing.", "Fine. No tip, I guess." } },
		reed = { thanks = { "Thank you. Lock it behind me.", "Good. I'll keep an eye out." }, sorry = { "Suit yourself. I won't come back.", "Your choice. Stay safe in there." } },
		sam = { thanks = { "Right. Let's see that fuse box.", "Thanks. Won't take long." }, sorry = { "You called me, you know.", "All right. Sit in the dark, then." } },
		nell = { thanks = { "Oh, thank you. My feet are killing me.", "Good. Let me look at you." }, sorry = { "I only wanted to help.", "Right. Call the clinic if you need me." } },
		moss = { thanks = { "Most kind. Most people don't.", "Thank you. I won't stay long." }, sorry = { "I am used to it.", "As you wish. We'll meet again." } },
	},
	-- And the things that aren't neighbours. "away" is after you refuse one, "enter" when it gets in, "hunt" while it looks for you.
	Growl = {
		mimic = { away = { "You knew. How did you know?", "I'll wear someone else tomorrow." }, enter = { "Thank you, dear." }, hunt = { "Come out, dear.", "I know this house.", "Which one of them do you miss?" }, see = { "There you are." }, window = { "Let me in. Let me in." } },
		smiler = { away = { "You looked. I felt you look." }, enter = { "Keep looking at me." }, hunt = { "Smile.", "I can hear you not breathing.", "Look at me." }, see = { "I see you." }, window = { "Smile for me." } },
		long = { away = { "I can wait. I have always waited." }, enter = { "So many small rooms." }, hunt = { "I can reach every corner.", "You are folded up so small.", "I will not hurry." }, see = { "Found you." }, window = { "Open. Open. Open." } },
		crawler = { away = { "Turn off the light." }, enter = { "It's dark in here. Good." }, hunt = { "Under the bed. Behind the door.", "I can smell the candles on you.", "Don't move. Don't move." }, see = { "Run." }, window = { "It's dark. I'm coming in." } },
	},
	Lure = { -- a neighbour's voice, from something that isn't them
		{ "vale", "It's only me, dear. Where are you?" }, { "pip", "Hello? I've got a parcel for you." }, { "reed", "It's all right. It's gone. You can come out now." }, { "sam", "I fixed the lights. Come and see." }, { "nell", "You're bleeding. Come out and let me look." }, { "moss", "It is quite safe now. Do come out." },
	},
	-- Mimics that wander outside between knocks. Some come right up to a window.
	RoamGap = { 14, 34 }, -- seconds from one to the next
	RoamWindow = 0.6, -- how often one goes to a window rather than past the house
	EdithChance = 0.55, -- how often something comes to the door as Edith, once a night at most
	Behind = { "Don't turn around.", "I'm already inside.", "You left the back door open.", "Edith said you'd be alone." }, -- whispered at your back
	HomeLines = { -- the real person, at home, when something else is on your porch
		vale = "\"I'm in bed, dear. I haven't been out all night.\"",
		pip = "\"I clocked off hours ago. I'm at home.\"",
		reed = "\"I'm at the station. I never came by.\"",
		sam = "\"I'm at home. You didn't call me out tonight.\"",
		nell = "\"I'm still on the ward. I can't talk now.\"",
		moss = "\"I am at home. I have not gone out tonight.\"",
	},
}
