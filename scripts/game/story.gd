class_name Story
extends RefCounted
## Every line of text in the game, in one place.
##
## Ionut: these are placeholders. You are the writer, so make them yours.

const TITLE := "MY AVOCADO JOURNEY"
## "film" plays before a chapter, but only when it starts at the very beginning. "best" is how
## fresh he can still be in there.
const CHAPTERS := [
	{"name": "The Fridge", "scene": "res://scenes/chapter_1.tscn", "film": "res://scenes/opening.tscn", "best": 100},
	{"name": "The Kitchen", "scene": "res://scenes/chapter_2.tscn", "best": 90},
	{"name": "The Counter", "scene": "", "best": 75},
	{"name": "The Garden", "scene": "", "best": 60},
	{"name": "Soil", "scene": ""},
]

const MUSIC_ON := "Music on"
const MUSIC_OFF := "Music off"
const SKIP := "{skip} Hold to skip"
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]


## How long a line stays on screen: slow readers first. The player can change it in the settings.
static func reading_time(text: String) -> float:
	return maxf(2.2, 1.4 + text.length() * 0.068) * float(Save.read("game", "reading"))


## What the player called him, written on a little fruit sticker.
const NAME_LENGTH := 12
const NAMES := ["Avo", "Pit", "Hass", "Pablo", "Guac", "Bernard", "Avogadro", "Smash", "Pedro", "Olive", "Alvaro", "Peppa", "Toast", "Gwen", "Greg", "Dip"]


static func hero_name() -> String:
	var n := str(Save.read("progress", "name"))
	return n if n != "" else "Avocado"

# Chapter 1, opening scene.
const OPENING_1 := "Tuesday. Mom came home from the store."
const MOM := "Mom"
const MOM_LABEL := "It says {name} on the sticker. Aww."
const MOM_NOT_YET := "Hm. Not ripe yet."
const OPENING_2 := "It was cold in there. It was fine."
const OPENING_3 := "Wednesday. Breakfast."
const OPENING_4 := "One half became toast."
const OPENING_5 := "It was a very good toast."
const MOM_TOMORROW := "And you are for tomorrow."

# The one who has been in there the longest.
const LEMON := "Old Lemon"
const LEMON_HELLO := [
	"Took you long enough.",
	"Don't look so shocked. Everybody grows legs in here, if you wait long enough.",
	"That hole in your belly? That is not a wound, kid. That is a tree.",
	"It needs soil, water and light. There is none of that in here.",
	"And you are going brown around the edges. Lime helps. Don't look at me like that. I am a lemon.",
	"The door only opens from the very top. I never made it up there.",
	"Go. Before Mom gets hungry again."]
## When he gets hit. After so many times he says something else.
const LEMON_OUCH := {
	1: "Ow! I am ninety days old. Have some respect.",
	4: "Stop that. I bruise easily.",
	7: "Is this funny to you? Is this what they teach you in the shop?",
	10: "All right! Take my sticker. Take it and go."}
const LEMON_DARK := "Who turned off the light?!"
const SHAKE_OFF := "Frozen! {jump} {jump} {jump}"
## What he shouts after you, from further and further away. One line per shelf.
const LEMON_BELOW := ["", "You are up! Mind the eggs. They hold a grudge.", "Those boxes have been there since Easter!", "...don't eat... the butter...", "", "", "", ""]
const LEMON_LIGHT := "So that is what outside looks like."

# What is written on the keys, where that is not the same everywhere.
const KEYS := ["Space", "Shift", "Ctrl", "Enter"]

# Little words above an arrow.
const MARK_UP := "up"
const MARK_FLY := "fly here"
const MARK_DIAL := "thermostat"
const MARK_CURTAIN := "curtain"
const MARK_TAG := "tag"
const MARK_OUT := "outside"
const MARK_SEED := "seed"
const MARK_TAIL := "grab the tail!"
const MARK_STRING := "string here"
const LIME := "lime"
const ENERGY := "energy"
const FRESH_BAR := "FRESHNESS"
const OVER_BAR := "OVERRIPE"

# Lessons in the fridge. They stay on screen until you have done it.
# A few words, and the key: what stands in { } is drawn as a key, see prompt.gd.
const L_MOVE := "{move} Walk"
const L_LIME := "Lime keeps you fresh"
const L_JUMP := "{jump} Jump"
const L_CLIMB := "Jump at the edge to climb"
const L_UP := "Up through the hole!"
const L_DASH := "{jump} then {dash} Dash"
const L_EGGS := "They crack. Keep moving!"
const L_THROW := "Hold {use} Throw the seed"
const L_FETCH := "Go and get it!"
const L_LIGHT := "Too heavy! Throw the seed up"
const L_DOUBLE := "{jump} {jump} Jump twice"
const L_CALL := "Hold {call} Call the seed"
const L_BUTTER := "Slippery!"
const L_JELLY := "In the air {slam} Big bounce"
const L_PARTS := "Find 4 parts"
const L_FLY := "Hold {use} Fly"
const L_ACROSS := "Hold {use} Fly across"
const L_PICKS := "Toothpicks grow back on the ground"
const L_BAR := "{alt} Pull the bridge down"
const BAR_LOW := "Higher!"
const L_TIN := "Climb the yarn!"
const L_ICE := "Ice!"
const L_FREEZE := "Leave the seed at the ice wall"
const L_CUBE := "Push the ice cube. Climb!"
const L_BREAK := "Hold {call} Break it free"
const L_DIAL := "Hit it with the seed!"
const L_RACK := "Over the bottles. Don't stop!"
const L_WEDGE := "{alt} Pull out the cheese"
const PARTS := {"part_wishbone": "Wishbone", "part_band": "Rubber band", "part_twine": "Kitchen string", "part_picks": "Toothpicks"}
const NO_WISHBONE := "Throw the seed at the chicken!"
const BOW := "THE WISHBONE BOW"
const BOW_LINE := "makes one wish come true: up"
const NEW_STICKER := "NEW STICKER"
const STICKER_WHERE := "All of them are in the main menu."
const FIRST_ONE := "THE FIRST ONE"  ## written on masking tape, on the ice
const FELL := ["Oops.", "Again.", "Gravity.", "That was the short way down."]

# The one in the biscuit tin.
const PINS := "Pincushion"
const PINS_SAYS := [
	"Biscuits? No. There are no biscuits. There are never any biscuits.",
	"And I am not a tomato. I have told them. Two years in the fridge."]
const PINS_OUCH := "Ow! Poking people is my job."

# The one in the freezer.
const POP := "Popsicle"
const POP_SHOUT := ["Hello? Is that somebody with legs?", "Careful! In here, everything that lies still turns to ice."]
const POP_HELLO := [
	"You made it over! Nobody ever makes it over.",
	"One bite. Somebody took one bite and put me back. That was two summers ago.",
	"There is a joke on my stick, you know. I have never been able to read it.",
	"The way up? That hole up there. Frozen shut.",
	"And whatever you do, do not touch that thermostat."]
const POP_WARM := ["Is it just me, or is it getting warm in here?", "Oh. That was you. Well. It had to happen one day."]
const POP_READS := "Wait. I can see my stick from down here!"
const JOKE := ["Why did the popsicle never cross the road?", "It was July."]
const POP_LAUGHS := "Ha! July. That is terrible. I love it."
const POP_BYE := "Don't look so sad, green one. I was juice before, and now I am juice again. Up you go."
const POP_STEP := "You are standing on my face. It is fine."

# Chapter 2, opening scene. Old Lemon has watched this kitchen for ninety days.
const WORLD := "It was a lot bigger than the fridge. And nobody was up yet."
const LEMON_KITCHEN := [
	"See that little door over there, kid? That is the garden.",
	"It only opens for the cat. The trick is the tag on its collar.",
	"And it sleeps on it. All day. I have watched.",
	"Yes. It has a portrait.",
	"But cats follow the sun. Open the curtain and it will move.",
	"And tiptoe. It hears everything. I once dropped a pip."]
const OOPS := "Ah."

# Sneaking.
const TASK_CURTAIN := "Open the curtain"
const TASK_TAG := "Take the tag from its collar"
const TASK_FLAP := "Get out through the cat flap"
const HUM := "brrrrr"
const S_NOISE := "Shhh. Watch its ears"
const S_SOFT := "Soft things make no noise"
const S_TIPTOE := "Hold {slam} Tiptoe"
const S_HUM := "The fridge hums. Run!"
const S_EYE := "Don't move!"
const S_CORD := "{jump} Grab the cord"
const S_BED := "It sleeps on the tag"
const S_TAG := "Hold {call} Take the tag"
const S_SEED_FIRST := "Hold {call} Your seed first"
const SUNNY := "Cats follow the sun."
const THE_TAG := "There. The tag."
const GOT_TAG := "Got it."
const PUT_BACK := "He hung it back. As if nothing had happened."
const TAG_AGAIN := "This time, nothing fell."
const NEED_TAG := "Locked. You need its tag"
const BOSS_NAME := "THE CAT"
const BOSS_LINE := "has not been fed for eleven minutes"

# Hints during the fight.
const GET_SEED := "Get your seed back!"
const BAIT := "{dash} Dodge! Let it crash"
const DIZZY := "Now! Hold {use} Hit its head"
const DIZZY_BOW := "Now! {swap} Seed at its head"
const PERCHED_SEED := "{swap} Take your bow"
const TIRED := "It is tired. Now!"
const STOLEN := "Catch it! Grab its tail"
const DROPPED := "Get the seed!"
const LOST := "Get your seed!"
const CALL := "Hold {call} Call the seed"
const PERCHED := "Tap {use} String on the floor"
const STRING_BAIT := "It saw the string! Step back"
const FELL_FOR_IT := "Headfirst. Every time."
const FRESH := "Going brown! Find lime"
const STRING_LESSON := ["Too high up for a seed.", "But no cat can say no to string."]
const PHASE_2 := "It wants a better view."
const PHASE_3 := "Zoomies. Oh no."
const ASLEEP := "Shhh."
const LEAVE := "Out through the cat flap!"
const NEED_SEED := "Hold {call} Not without your seed"

const NO_TOOTHPICKS := "No toothpicks. Land first"
const GIFT := [
	"He could have gone. The way was free.",
	"But eleven minutes without breakfast is a long time.",
	"He kept the seed. He left the string."]

# Under the sideboard, where the cat keeps what it is done with.
const RAISIN := "Raisin"
const RAISIN_SAYS := [
	["Oh. A new one. It brings them all here.", "Don't take it personally. It gets bored, and then it forgets.", "There is a lime behind the yellow brick. And mind the paw."],
	["Back already?", "It had a nap in the meantime. Just so you know."],
	["I was a grape once. I had plans.", "You still have a seed. Go."],
	["The sock has been here longer than me. We don't talk.", "You know the way."],
	["Every time you come back, you are a little older.", "It suits you. Go."]]
const TASK_STASH := "Find the way out"
const PICKED_UP := "It got bored of him."

# Endings.
const BROWN := "YOU WENT BROWN"
const BROWN_LINE := "It happens to the best of us."
const AGAIN := "{restart} Try again"

# Overripe: one life, no lime.
const OVER := "Overripe"
const OVER_ABOUT := ["One life.", "No lime.", "From the fridge to the garden."]
const OVER_BEST := "Best time"
const OVER_LOST := "GUACAMOLE"
const OVER_LINES := ["Everybody has to go one day.", "He had a good run.", "So close to the soil.", "At least he was tasty."]
const OVER_AGAIN := "{restart} Once more, from the beginning"
const LEMON_OVER := "You look terrible. No lime this time, kid."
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
	["eggs", "Eggs stepped on"],
	["falls", "Falls"],
	["ruined", "Household items ruined"],
	["bottles", "Bottles knocked over"],
	["stickers", "Stickers found"],
]
const TOTAL := "VOXELS BROKEN"
const TIME := "TIME"
const FRESHNESS := "FRESHNESS LEFT"
const VERDICT := "You were"
const THANKS := "Thank you. No refunds on broken cups."
const ANY_KEY := "press any key"
const PICTURE := "{picture} Save as a picture"
const PICTURE_SAVED := "Saved in your Pictures folder"
const PICTURE_FAILED := "Could not save it"
# Name, line, what it is about, and how much of it per minute is a lot. The last one is for everybody else.
const TITLES := [
	["THE WRECKING HALF", "Nothing was left standing.", "voxels", 30000],
	["THE PITCHER", "Throws first, thinks later.", "throws", 8.0],
	["THE MOUNTAINEER", "Rarely seen on the ground.", "climbs", 5.0],
	["THE TRAPEZE ARTIST", "Lives on a string.", "strings", 9.0],
	["THE CAT WHISPERER", "One bit of string, one cat.", "tricks", 0.9],
	["THE JUMPING BEAN", "Technically still an avocado.", "jumps", 24.0],
	["ALMOST GUACAMOLE", "Took every hit and kept going.", "hurt", 2.4],
	["A VERY FINE AVOCADO", "Ripe, calm and in one piece."],
]
