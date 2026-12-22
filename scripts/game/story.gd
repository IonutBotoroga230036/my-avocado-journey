class_name Story
extends RefCounted
## Every line of text in the game, in one place.
##
## Ionut: these are placeholders. You are the writer, so make them yours.

const TITLE := "MY AVOCADO JOURNEY"
const CHAPTERS := [
	{"name": "The Fridge", "scene": "res://scenes/chapter_1.tscn"},
	{"name": "The Kitchen", "scene": "res://scenes/chapter_2.tscn"},
	{"name": "The Counter", "scene": ""},
	{"name": "The Garden", "scene": ""},
	{"name": "Soil", "scene": ""},
]

const SKIP := "hold {skip} to skip"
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
const OPENING_2 := "It was cold in there. It was fine."
const OPENING_3 := "Wednesday. Breakfast."
const OPENING_4 := "One half became toast."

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
const SHAKE_OFF := "Frozen solid! Press {jump} a few times to shake it off."
## What he shouts after you, from further and further away. One line per shelf.
const LEMON_BELOW := ["", "You are up! Mind the eggs. They hold a grudge.", "Those boxes have been there since Easter!", "...don't eat... the butter...", "", "", "", ""]
const LEMON_LIGHT := "So that is what morning looks like."

# Lessons in the fridge. They stay on screen until you have done it.
const L_MOVE := "Walk with {move}, look around with {look}."
const L_LIME := "Air turns you brown. Eat lime to stay fresh!"
const LIME := "lime"
const L_JUMP := "Jump with {jump}."
const L_CLIMB := "Too high to jump over? Jump against it and he pulls himself up."
const L_UP := "There is a hole in the shelf above. Climb!"
const L_DASH := "Too far for a jump. Jump, then dash with {dash}."
const L_EGGS := "Walking on eggs. Keep moving, they crack."
const L_THROW := "Leftovers in the way. Hold {use} to aim, let go to throw your seed."
const L_FETCH := "Now go and get it back!"
const L_LIGHT := "The seed is heavy. Throw it up there first. Without it you can jump twice."
const L_CALL := "Stand still and hold {call}. Your seed always finds you."
const L_BUTTER := "Butter! No brakes, and it is all downhill."
const L_JELLY := "Jelly! Jump on it. Press {slam} in the air and it throws you twice as high."
const L_PARTS := "Too high, even for jelly. But everything you need for a bow is on this shelf."
const L_FLY := "See that slice of cheese up there? Toothpicks love cheese. Aim at it, hold {use} and fly."
const FLY_HERE := "fly here"
const L_ACROSS := "Aim at the cheese on the other side and hold {use}. Or swing on a salami."
const L_PICKS := "You carry two toothpicks. Stand still for a moment and they grow back."
const L_BAR := "A drawbridge made of chocolate. Aim high and pull it over with {alt}."
const BAR_LOW := "Too low, it only wobbles. Aim higher."
const L_TIN := "Up! Climb the yarn."
const L_ICE := "Ice! You stop when the ice lets you."
const L_FREEZE := "Too high, even with two jumps. Throw your seed to the foot of the ice and leave it there for a moment."
const L_CUBE := "A step! Push it to the wall, jump on top, and then up with two jumps."
const L_BREAK := "Stand still and hold {call}. The ice breaks and your seed comes to you."
const L_DIAL := "The hole in the ceiling is frozen shut. Throw your seed at the thermostat!"
const DIAL := "thermostat"
const L_RACK := "Across the bottles in the door! Stay in the middle of the lids, but not for long."
const L_WEDGE := "One bit of cheese holds that melon. With {alt} the string brings things to you."
const PARTS := {"part_wishbone": "Wishbone", "part_band": "Rubber band", "part_twine": "Kitchen string", "part_picks": "Toothpicks"}
const NO_WISHBONE := "There is something hard in that chicken. Throw your seed at it!"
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
const WORLD := "It was a lot bigger than the fridge."
const LEMON_KITCHEN := [
	"See that little door over there, kid? That is the garden.",
	"It only opens for the cat. The trick is the tag on its collar.",
	"And it sleeps on it. All day. I have watched.",
	"But cats follow the sun. Open the curtain and it will move.",
	"And tiptoe. It hears everything. I once dropped a pip."]
const OOPS := "Ah."

# Sneaking.
const TASK_CURTAIN := "Open the curtain"
const TASK_TAG := "Take the tag from its collar"
const TASK_FLAP := "Get out through the cat flap"
const TASK_FIND_TAG := "Pick up the tag"
const HUM := "brrrrr"
const S_NOISE := "Every sound wakes it up a bit more. Keep an eye on its ears."
const S_SOFT := "Soft things swallow the noise: towels, laundry, rugs."
const S_TIPTOE := "Hold {slam_key} to tiptoe. No sound at all."
const S_HUM := "The fridge is humming. As long as it does, the cat hears nothing. Run!"
const S_EYE := "Don't move! You are just an avocado."
const S_EYE_AGAIN := "Don't move!"
const S_CORD := "Jump and grab the cord."
const S_BED := "It sleeps on the tag. First it has to move."
const S_TAG := "Hold {call} to take the tag. Slowly."
const S_SEED_FIRST := "Not without your seed. Stand still and hold {call}."
const SUNNY := "Cats follow the sun."
const THE_TAG := "There. The tag."
const GOT_TAG := "Got it."
const TAG_FELL := "Its tag came off! Take it, the cat flap listens to it."
const NEED_TAG := "Locked. It only listens to the tag."
const BOSS_NAME := "THE CAT"
const BOSS_LINE := "has not been fed for eleven minutes"

# Hints during the fight.
const GET_SEED := "Get your seed back!"
const BAIT := "It is going to pounce. Stand in front of something solid, then dash!"
const DIZZY := "It is seeing stars! Hold {use} and throw the seed at its head."
const TAKE_SEED := "Take your seed with {swap}. "
const TAKE_BOW := "Take your bow with {swap}. "
const TIRED := "It ran out of breath! Now!"
const STOLEN := "It stole your seed! Run it down and grab its tail."
const DROPPED := "It dropped the seed!"
const LOST := "Your seed! You are fast and light without it. Grab it!"
const CALL := "Seed out of reach? Stand still and hold {call}."
const PERCHED := "Too high to reach! But cats love string. Tap {use} and leave some dangling in front of something solid."
const STRING_BAIT := "It saw the string. Look at those eyes."
const FELL_FOR_IT := "Headfirst. Every single time."
const FRESH := "You are turning brown. Smash boxes and bags to find lime."
const PHASE_2 := "It wants a better view."
const PHASE_3 := "Zoomies. Oh no."
const ASLEEP := "Shhh."
const LEAVE := "The cat flap knows the tag. Take your seed outside."
const NEED_SEED := "Not without your seed."

const NO_TOOTHPICKS := "No toothpicks left. They grow back while you stand on the ground."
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
const PICTURE := "{picture} saves this as a picture"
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
