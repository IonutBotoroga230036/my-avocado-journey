class_name Story
extends RefCounted
## Every line of text in the game, in one place.
##
## Ionut: these are placeholders. You are the writer, so make them yours.

const TITLE := "MY AVOCADO JOURNEY"
const CHAPTERS := [
	{"name": "The Fridge", "scene": ""},
	{"name": "The Kitchen", "scene": "res://scenes/chapter_2.tscn"},
	{"name": "The Counter", "scene": ""},
	{"name": "The Garden", "scene": ""},
	{"name": "Soil", "scene": ""},
]

# Chapter 2, opening scene.
const WORLD := "It was a lot bigger than the fridge."
const OOPS := "Ah."
const BOSS_NAME := "THE CAT"
const BOSS_LINE := "has not been fed for eleven minutes"

# Hints during the fight.
const GET_SEED := "Get your seed back!"
const BAIT := "It is going to pounce. Stand in front of something solid, then dash!"
const DIZZY := "It is seeing stars! Hold {throw} and throw the seed at its head."
const TIRED := "It ran out of breath! Now!"
const STOLEN := "It stole your seed! Run it down and grab its tail."
const DROPPED := "It dropped the seed!"
const LOST := "Your seed! You are fast and light without it. Grab it!"
const CALL := "Seed out of reach? Stand still and hold {call}."
const PERCHED := "Too high to reach! But cats love string. Tap {string} and leave some dangling in front of something solid."
const STRING_BAIT := "It saw the string. Look at those eyes."
const FELL_FOR_IT := "Headfirst. Every single time."
const FRESH := "You are turning brown. Smash boxes and bags to find lime."
const PHASE_2 := "It wants a better view."
const PHASE_3 := "Zoomies. Oh no."
const ASLEEP := "Shhh."
const LEAVE := "The cat flap is open. Take your seed outside."
const NEED_SEED := "Not without your seed."

const SWITCH := " ({swap} switches the string to \"take me there\".)"
const TAKE_ME := "take me there"
const COME_HERE := "come here"

# Endings.
const BROWN := "YOU WENT BROWN"
const BROWN_LINE := "It happens to the best of us."
const AGAIN := "press R to try again"
const OUTSIDE := "The garden smells of soil. This could be the place."
const CONTINUED := "To be continued"

# The receipt at the end of every chapter. Each line: what Stats counts, what it is called.
const SHOP := "MOM'S GROCERIES"
const SHOP_LINE := "one avocado, sold in halves"
const RECEIPT := [
	["throws", "Seed thrown"],
	["bonks", "...at the cat, and hit it"],
	["lost", "Seed lost"],
	["called", "Seed called back"],
	["apart", "Seconds without your seed"],
	["strings", "String shots"],
	["flown", "Flown on a string, in avocados"],
	["climbs", "Ledges climbed"],
	["highest", "Highest point, in avocados"],
	["walked", "Walked, in avocados"],
	["jumps", "Jumps"],
	["dashes", "Dashes"],
	["slams", "Slams"],
	["dizzy", "Times the cat saw stars"],
	["tricks", "Times the cat fell for string"],
	["hurt", "Times you got hurt"],
	["limes", "Limes eaten"],
	["browned", "Times gone brown"],
	["ruined", "Household items ruined"],
]
const TOTAL := "VOXELS BROKEN"
const TIME := "TIME"
const FRESHNESS := "FRESHNESS LEFT"
const VERDICT := "You were"
const THANKS := "Thank you. No refunds on broken cups."
const ANY_KEY := "press any key"
# Name, line, what it is about, and how much of it per minute is a lot. The last one is for everybody else.
const TITLES := [
	["THE WRECKING HALF", "Nothing was left standing.", "voxels", 15000],
	["THE PITCHER", "Throws first, thinks later.", "throws", 8.0],
	["THE MOUNTAINEER", "Rarely seen on the ground.", "climbs", 5.0],
	["THE TRAPEZE ARTIST", "Lives on a string.", "strings", 9.0],
	["THE CAT WHISPERER", "One bit of string, one cat.", "tricks", 0.9],
	["THE JUMPING BEAN", "Technically still an avocado.", "jumps", 24.0],
	["ALMOST GUACAMOLE", "Took every hit and kept going.", "hurt", 2.4],
	["A VERY FINE AVOCADO", "Ripe, calm and in one piece."],
]
