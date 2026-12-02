class_name Story
## All story text lives here, so writing and code stay separate.
## Each line: {"who": speaker (see Cast), "text": what they say}.

const SCENES := {
	"prologue": [
		{"who": "", "text": "The Sahrim Empire. Here, nobles are born with an ember mark: fire, sand or wind."},
		{"who": "", "text": "Those born without a mark serve. Forever."},
		{"who": "", "text": "House Veyl, the night before the Ascension Trial."},
		{"who": "Seren", "text": "Darius is dead. A fall from the stable roof. Tomorrow he was to fight for our seat."},
		{"who": "Seren", "text": "If no Veyl enters the Trial, the house is stripped. And every servant in it is sold."},
		{"who": "Seren", "text": "You. Nara. You are his height. Fighters wear their house mask. No one will see your face."},
		{"who": "Nara", "text": "My lady... I have no mark. They will burn me alive in that arena."},
		{"who": "Seren", "text": "Then do not get burned. Win, girl. Or we all go to the slave market together."},
		{"who": "", "text": "Later, in the servants' quarters."},
		{"who": "Ibra", "text": "So. She gave you the mask. Sit, child. Let an old blind man tell you a tale."},
		{"who": "Ibra", "text": "Long ago, each age had an Empty Vessel. No single mark would stay on them..."},
		{"who": "Ibra", "text": "...because they could hold every element at once."},
		{"who": "Nara", "text": "And where is this Vessel now?"},
		{"who": "Ibra", "text": "Gone, for centuries. It is just a tale. But you have something they don't: you have never had help. Use your head."},
	],
}

const BARKS := {
	"pit_start": [
		{"who": "Announcer", "text": "Trial One: THE PIT! Survive the sand hounds of the Emperor!"},
		{"who": "Announcer", "text": "And from House Veyl... Darius? He looks smaller than I remember."},
		{"who": "Cassian", "text": "Veyl's weak heir won't last a minute. Watch him run."},
		{"who": "Nara", "text": "(I can't fight them. But hounds chase noise. Stones, spikes... the gate lever.)"},
	],
	"pit_wave": [
		{"who": "Announcer", "text": "More hounds! Release the next pack!"},
	],
	"pit_win": [
		{"who": "Announcer", "text": "Every hound trapped... without a single spark of magic?!"},
		{"who": "Cassian", "text": "Luck. Nothing more. Enjoy it while it lasts, Veyl."},
	],
}
