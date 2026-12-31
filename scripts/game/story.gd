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
	{"name": "The Kid's Room", "scene": "res://scenes/chapter_3.tscn", "best": 85},
	{"name": "The Other Half", "scene": "res://scenes/chapter_4.tscn", "best": 75},
	{"name": "Guacamole", "scene": "res://scenes/chapter_5.tscn", "best": 65},
	{"name": "The Garden", "scene": "res://scenes/chapter_6.tscn", "best": 55},
	{"name": "Soil", "scene": "res://scenes/chapter_7.tscn", "best": 40},
]

# Only for test players, see playtest.gd.
const TEST_ASK := "What is going on?"
const TEST_KINDS := {"fun": "This is fun", "stuck": "I am stuck", "why": "I don't get it", "bug": "Something is broken"}
const TEST_WORDS := "Write as much or as little as you like. A picture of this moment comes with it."
const TEST_KEEP := "Keep it"
const TEST_NEVER := "Never mind"

const MUSIC_ON := "Music on"
const MUSIC_OFF := "Music off"
const TIPS_ON := "Tips on"
const TIPS_OFF := "Tips off"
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


## The knife went through his name. This is what the other half got.
static func other_name() -> String:
	var n := hero_name()
	var rest := n.substr(n.length() / 2).strip_edges()
	return rest.left(1).to_upper() + rest.substr(1) if rest != "" else n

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
const S_ALMOST := "Close! Next time it wakes up"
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

# Chapter 3. Somebody seven years old.
const KID := "The kid"
const TASK_SEED := "Get your seed back"
const TASK_REMOTE := "Get the remote from the wardrobe"
const TASK_HAMSTER := "It has your seed. Feed it"
const TASK_TRUCK := "Get on the truck"
const TASK_CHEEK := "Get out of its cheek"
const THINGS := {"Fridge magnet": "magnet", "Popcorn kernel": "popcorn"}
const MARK_PULL := "pull"
const MARK_THROW := "throw it here"
const MARK_PSST := "psst!"
const MARK_TACKS := "tacks"
const MARK_LADDER := "make a ladder"
const MARK_BANK := "savings"
const MARK_POPCORN := "popcorn"
const MARK_HOT := "hot light"
const MARK_WARDROBE := "up there"
const MARK_WAIT := "wait here"
const MARK_MAGNET := "magnet"
const MARK_PUSH := "push"
const MARK_CHEEK := "in its cheek"
const MARK_FEED := "feed it!"
const MARK_FULL := "full"
const MAGNET := "FRIDGE MAGNET"
const MAGNET_LINE := "as if it was made for him"
const MARK_GET_ON := "get on"
const MARK_STICK := "red stick"
const K_FIND := "{swap} Put it in the hole"
const K_PULL := "Hold {use} Pull metal"
const K_FLING := "Aim, then let go"
const K_TACKS := "Hold {use} Pull the tacks"
const K_WALL := "Throw them into the wall"
const K_CLIMB := "Now climb!"
const K_SHOE := "Throw something at the shoe"
const K_BANK := "Coins! Metal, too"
const K_BIG := "Too big to pull? Hold {use} Fly there"
const K_FLY := "Hold {use} Fly"
const K_CALL := "Hold {call} Call the seed"
const K_STUCK := "It is stuck. Go and get it"
const K_SWAP := "One hole! {swap} Seed or magnet"
const K_KERNEL := "{swap} Take a kernel"
const K_WARM := "Cold. Take it to the hot light"
const WARMING := "Stay! It gets warm"
const K_HOT := "HOT! Run to the wardrobe"
const K_WAIT := "Here. Wait until it pops"
const K_FLOAT := "{move} Float up there"
const K_RADIATOR := "Ow! The heating is on"
const HAMSTER := "THE HAMSTER"
const HAMSTER_LINE := "has room for one more"
const K_FEED := "It eats everything. Make it popcorn!"
const K_THROW_IT := "Hold {use} Throw it. Quick!"
const K_COLD := "Too cold. Heat it up first"
const K_BELLY := "Jump on its belly!"
const K_FULL := "It is full for now. Dodge!"
const K_HUNGRY := "Its tummy rumbles. Feed it!"
const K_BALL := "Popcorn does not get in there"
const K_MAGNET := "{swap} Magnet. Throw metal!"
const K_CRACK := "It cracks! More metal"
const K_FURIOUS := "It wants MORE popcorn"
const K_BREATH := "Run! Or feed it now"
const K_KICK := "Kick the popcorn into its throat"
const K_STICK := "Hold {use} Hit the red stick"
const K_YOUR_SEED := "Hold {call} Your seed! Quick!"
const K_HOLD_ON := "Hold on tight!"
const K_GET_ON := "It needs a driver"
# What the films say.
const R_OUTSIDE := "Outside smelled of soil. For about two seconds."
const KID_LEGS := "MOM! It has LEGS!"
const MOM_DEAR := "That's nice, dear. Shoes off."
const KID_SEED := "This is how you make a tree. We did it at school."
const KID_WATER := "It needs sun. And fresh water, every single day."
const KID_BEFORE := "The other two dried up. I forgot the water. Only a bit."
const KID_PROMISE := "But this time I will never, ever for..."
const MOM_SCHOOL := "SCHOOL! SHOES!"
const KID_COMING := "COMING!"
const KID_SLEEP := "You have legs, so you get a bed. I am back at four!"
const R_EIGHT := ["At eight he had promised.", "By nine he had forgotten all about the water."]
const R_PLAN := ["The door was shut.", "The truck was strong enough for a door. It looked like it had done it before.", "And the remote was up there. Of course it was."]
const R_BALL := "It went where no popcorn could follow."
const R_ONE_MORE := "It did have room for one more."
const R_BREAKFAST := ["It had never been hungry. It had just never been full.", "Now it was."]
const R_SPAT := "He tasted of fridge."
const R_LANDING := ["Somebody was waiting on the landing.", "On his back was the rest of the name."]
const OTHER_BETWEEN := "This stays between us."
const OTHER_TOAST := "I heard it was a very good toast."

# The one on the bed. He has been here the longest.
const DOMINO := "Domino"
const DOMINO_PSST := "Psst! Green one! Up here, on the bed."
const DOMINO_SAYS := [
	["So you are the one with the legs. I have heard all about you. For ten minutes.",
	"Don't be mad at the kid. He means well. He just forgets things. Mostly plants.",
	"Your seed is over there, in the window. Up the wall, along the shelf, over the books.",
	"There are tacks on the nightstand. And you are magnetic today. You see where I am going with this."],
	["You are not the first avocado in here, you know.", "There was one last night. Green feet. It painted arrows on everything."]]
const DOMINO_OUCH := ["Hey. I am a good boy.", "I have been through the washing machine. This is nothing.", "Woof. There. Happy?"]
# The one who is waiting for the rocket.
const BUTTON := "Captain Button"
const BUTTON_SAYS := [
	["We are saving for fuel. It is all in the shoe. We have four euros and ten cents.",
	"They say nothing can grow on the moon.",
	"But nobody has ever asked an avocado."]]
const BUTTON_LAUNCH := "Every time. Too much ceiling."
const BUTTON_OUCH := ["Houston, we have a vegetable.", "Grandma made me. I can take it."]
# What is left of the last two school projects.
const LAST_YEAR := "Last Year"
const LAST_YEAR_SAYS := [
	["Oh, look. A wet one.",
	"First week: fresh water, every single day. Second week: football.",
	"I am not angry. I am just dry."]]
const THE_DOOR_SAYS := [
	["Out of here? That door only moves for something big. Like the truck.",
	"The remote is on top of the wardrobe. No driving on school days.",
	"Go on. Find some real soil. The rain never forgets."]]

# Under the bed.
const SOCK := "Sock"
const SOCK_SAYS := [
	["Oh, good. Company. It brings me everything it does not like.", "You have not seen my brother, have you? Left foot. He said he would be right back.", "That was in spring. The light is over there."],
	["You again. You taste like a fridge, I heard.", "It had a snack in the meantime. Several."],
	["That tooth over there fell out on Monday. Everybody up there is looking for it.", "Nobody ever looks under the bed. Off you go."],
	["Somebody told me my brother lives under a sideboard now. With a raisin.", "Imagine. So close.", "Go on. One of us has to get somewhere."]]

# Endings.
const BROWN := "YOU WENT BROWN"
const BROWN_LINE := "It happens to the best of us."
const AGAIN := "{restart} Try again"

# Overripe: one life, no lime.
const OVER := "Overripe"
const OVER_ABOUT := ["One life.", "No lime.", "From the fridge to the cat flap."]
const OVER_BEST := "Best time"
const OVER_LOST := "GUACAMOLE"
const OVER_LINES := ["Everybody has to go one day.", "He had a good run.", "So close to the soil.", "At least he was tasty."]
const OVER_AGAIN := "{restart} Once more, from the beginning"
const LEMON_OVER := "You look terrible. No lime this time, kid."
const OUTSIDE := "The garden smells of soil. This could be the place."
const CHAPTER_LINE := "Chapter %d: %s"

# Chapter 4. The whole afternoon in a few words, and the key that does it.
const T_HUG := "{swap} Hug"
const T_ROLL := "{move} Roll"
const T_STRIKE := "{dash} Right through the middle!"
const T_RUN := "Into the bathroom!"
const T_STEPS := "Up the steps, into the tub"
const T_TUB := "{swap} Hug, then {dash} up the side"
const T_HIGHER := "Back and forth. Higher!"
const T_POWDER := "Smash the powder!"
const T_ROLL_IN := "{swap} Hug. Roll through the powder"
const T_LET_GO := "{swap} Let go of each other"
const T_PASS := "Hold {use} Throw it to {other}"
const T_WEAK := "Too weak. {other} has a spoon!"
const T_LEAD := "Roll to the gate. He follows!"
const T_AGAIN := "Cracked! Get more powder"
const T_NOT_THERE := "Into the GATE"
const T_DOWN := "Down the stairs!"
const T_POT := "{dash} Smash the pot!"
const T_SOIL := "Roll through the soil"
const T_EDGE := "Lead him to the stairs"
const T_PUSH := "{dash} PUSH him!"
const T_NEARLY := "Nearly! Once more"
const T_DODGE := "Jump aside. Let him crash!"
const T_FEED := "Break things. He eats it all"
const T_FULL := "He is full. Hit him!"
const T_FINISH := "Hold {use} Throw it to {other}!"
const TASK_GATE := "Get past the gate"
const TASK_DIRT := "Get the powder"
const TASK_LEAD := "Lead him into the gate"
const TASK_STAIRS := "Push him down the stairs"
const TASK_FULL := "Get {other} out"
const TASK_END := "Switch him off"
const TASK_DOOR := "Open the door"
const TASK_DUST := "Find a way out of him"
const MARK_STRIKE := "strike!"
const MARK_IN_HERE := "in here"
const MARK_TUB := "the tub"
const MARK_POWDER := "powder"
const MARK_ROLL := "roll here"
const MARK_GATE := "gate"
const MARK_DOWN := "down"
const MARK_POT := "soil"
const MARK_EDGE := "to the edge"
const MARK_BACK := "push!"
const MARK_BREAK := "break this"
const MARK_HIT := "hit him"
const MARK_CATCH := "over here!"
# The one with the brush. Somebody seven years old gave him the name, and the eyes.
const DUSTIN := "DUSTIN"
const DUSTIN_LINE := "only wants you clean"
const V_START := ["Good afternoon. Dirt detected.", "Thank you.", "Large crumb detected."]
const V_TRAIL := ["A trail of dirt. How wonderful.", "More? For me?", "Dirt trail detected."]
const V_BUMP := ["Obstacle detected.", "Obstacle detected. Again."]
const V_BIG := ["Item too large.", "Please cut the item into smaller pieces.", "This is not dirt. This is lunch."]
const V_FALL := "Stairs detected. Stairs detected. Stairs det"
const V_RESTART := "Hello. My name is Dustin. Please connect me to the internet."
const V_EDGE := ["Stairs detected. Safety first.", "Stairs. I remember stairs."]
const V_PUSH := "Please do not push the device."
const V_POWER := ["That is enough.", "Power mode."]
const V_AIM := ["Full power.", "Hold still, please.", "This will only take a second."]
const V_EAT := ["Shoes. Thank you.", "Delicious.", "More."]
const V_FULL := "Please empty the dust container."
const V_EMPTY := "Container empty. Thank you. Where were we?"
const V_NIGHT := ["Cleaning finished. Ninety-seven percent.", "Good night, crumbs."]
# The one with the spoon.
const O_OPEN := ["You don't talk much, do you.", "Me neither. I was alone in a bowl.", "The arrows? That was me. Somebody had to.", "The soil is out there. The way out is down there. And that is a gate.", "So I have been practising.", "Only one problem. Half a ball does not roll."]
const R_TALK := "They had a lot to talk about."
const O_STRIKE := "STRIKE!"
const O_ONE_LEFT := "Good enough!"
const O_OH_NO := ["Oh no. That is Dustin.", "He means us. BATHROOM!"]
const O_DOORSTEP := ["He can't get over the doorstep. Nobody tell him.", "He follows dirt, all day long. So let's give him some."]
const O_MIRROR := ["The brown? That is from being cut open. I have it, too.", "It does not go away.", "But look. Together you can't even see it."]
const R_MIRROR := "He had never seen himself before."
const O_WHITE := "Not. One. Word."
const O_DOOR := "And now the door handle. You throw, I hit."
const O_OUTSIDE := ["There he is. Going round and round like a shark.", "Roll in the powder. He will follow the trail. Straight into the gate."]
const O_EDGE := ["Now he looks where he is going.", "He stops at the stairs. So somebody has to push."]
const O_INSIDE := ["It's fine. There is a raisin in here.", "He eats everything. So feed him until he bursts!"]
const O_EATEN := ["That was a shoe. Keep going.", "It's getting crowded in here.", "I can't see my feet."]
const O_OUT := ["We never talk about this.", "Now throw me that seed!"]
const O_NIGHT := "He was only doing his job."
# Four o'clock.
const KID_HOME := "MOM! I'm home!"
const KID_MESS := ["Whoa.", "DUSTIN! What did you DO?", "You found each other!", "MOM! There are TWO of them now! And they FIT!"]
const MOM_DINNER := "Two halves? Perfect. That's dinner, sweetheart."
const O_KNEW := "I knew it."
# In the bathroom. She has been the captain for six years.
const DUCK := "Captain Quack"
const DUCK_AHOY := "Ahoy! Up here! By the window!"
const DUCK_SAYS := [
	["Dirt? I have powder up here. White as snow, and it gets everywhere.", "Take the tub! Full speed down one side, and up the other!", "That is how I got up here. That, and a very big wave."],
	["Land ho! Well done, sailors.", "This tin next to me. Hit it as hard as you can."]]
const DUCK_OUCH := ["Quack.", "I am unsinkable, you know.", "Mind the captain!"]
# Under the plant on the stairs. Nobody knew.
const WORM := "Worm"
const WORM_SAYS := ["HEY! I LIVE here!", "Oh. That is a nice view, actually."]
# Inside of him. It is very soft in there.
const BUNNY := "Dust Bunny"
const BUNNY_SAYS := [
	["Oh! A new one! Are you dirt, too?", "We are all dirt in here. It's lovely. Very soft.", "The flap over there? It opens when he hiccups."],
	["Back already? He must really like you.", "There is a lot of you missing. Did he keep it?"],
	["You know, you could just stay.", "No? They all want to go somewhere. The flap, then."]]

# Chapter 5. Thursday evening, on the kitchen counter.
const D_FOLLOW := "Follow the knife. Never overtake it!"
const D_NOW := "NOW! Under the knife!"
const D_RUN := "RUN!"
const D_ICE := "{swap} Ice cube into your belly"
const D_TOMATO := "Bump 2 tomatoes into Mom's hand"
const D_OUT := "Out of the sink! The ice is melting"
const D_WHIRL := "{dash} Get out of the whirl!"
const D_CHILI := "{swap} Take a chili"
const D_ROCKET := "Hold {use} Rocket"
const D_FIRE := "Fire can't hurt you now. Walk in!"
const D_HOT := "Too hot. Take a chili first"
const D_UP := "Hold {use} Rocket. Up there!"
const D_WAVE := "{jump} Jump over the wave"
const D_WIND := "She pulls you in. Run!"
const D_SALT := "{swap} Salt. It makes you heavy"
const D_LET_GO := "In the wind {swap} Let go of the salt"
const D_CLOSER := "Closer! Into the wind"
const D_WAIT := "Wait until she breathes in"
const D_BUTTON := "Hold {use} Hit her button!"
const D_FLY := "Hold {use} Fly over her"
const D_DROP := "{swap} Drop it in!"
const D_LUMPS := "Mind the circles!"
const D_HOLD := "Hold {swap} Hold on to him!"
const D_HARD := "Only one thing here is hard enough."
const D_THROW := "Hold {use} Throw your seed"
const D_LET_FLY := "Now let go"
const D_SHUT := "Shut. Only the top one is open"
const D_FIVE := "{swap} High five"
const D_CLIMB_IN := "{use} Climb in"
const D_AIM := "{look} Aim at the open window"
const D_LEVER := "Hold {use} Lever down, let go"
const D_MISSED := "Not quite. Once more"
const TASK_WINDOW := "Get to the open window"
const TASK_KNIFE := "Get past the knife"
const TASK_TOMATO := "Push 2 tomatoes to Mom"
const TASK_SINK := "Get across the sink"
const TASK_FIRE := "Get over the bread bin"
const TASK_LEMON := "Somebody is calling you"
const TASK_BLENDA := "Switch her off"
const TASK_STORM := "Don't lose him"
const TASK_BREAD := "Find a way out of the bread bin"
const MARK_WINDOW := "window"
const MARK_ICE := "ice"
const MARK_SHORE := "over there"
const MARK_HAND := "Mom's hand"
const MARK_LIME := "lime"
const MARK_CHILI := "chili"
const MARK_LEMON := "psst, kid!"
const MARK_SALT := "salt"
const MARK_BUTTON := "button"
const MARK_JAR := "drop it here"
const MARK_TOASTER := "toaster"
const MARK_HOLD := "hold him!"
const RECIPE := ["GUACAMOLE", "1 onion", "2 tomatoes", "1 chili", "1 lime", "salt", "1 avocado"]
# The one with the knife.
const M_READS := ["Guacamole. One onion. Two tomatoes. A chili. A lime. Salt.", "And one avocado."]
const M_PRESENT := "And look what was at the back of the cupboard! Our wedding present. Eleven years, and never used once."
const M_FIRST := "So. First the onion."
const M_TEARS := ["Ooh. That one bites.", "I can't see a thing.", "Why do I always cry on a Thursday?"]
const M_ONION := "And into the bowl with it!"
const M_CHECK := {"onion": "Onion. Check!", "tomato": "Two tomatoes. Check!"}
const M_ONE := "Come here, you. That is one."
const M_COLD := ["Brr! That one is cold.", "Did I buy frozen ones?"]
const M_BOARD := "And now a clean board."
const M_PLUG := "Clean enough. Water out!"
const M_CHILI := "Now where did I put that chili?"
const M_LIMES := "Limes, limes... I bought SIX. Where are all the limes?"
const M_LEMON := "Oh well. A lemon will do."
const M_ON := "Let's see if you still work."
const M_MANUAL := ["'Congratulations on your new BLENDA.' Aww.", "'Speed one. Never put anything hard in it.' Hm.", "'Speed two. Nothing hot, please.' Well, obviously.", "'Speed three...' That page is missing."]
const M_LOUD := "It is a bit loud, isn't it?"
const M_FUSE := "The fuse! Nobody move. I'm going to find a candle."
const M_THERE := ["Oh! There you are.", "Funny. I could have sworn there were two."]
const M_LAST := "One avocado. Check."
# The other half.
const O_PLATE := ["Don't move. She is reading.", "One avocado. That's us. You and me. One.", "Look. Over there. The window is open.", "Garden. Moon. Soil. All we have to do is get past dinner."]
const O_LEAVE := "Right. We're leaving."
const O_ONION := "I'm not crying. It's the onion."
const O_SINK := ["I can't swim. But I can sail.", "You give me the seed. You take the ice. Trust me."]
const O_SAILOR := "Ahoy!"
const O_WAY := "There! That is our way out."
const O_CHILI := ["That is a chili. Don't.", "And he did it."]
const O_WET := ["Got you.", "Again?", "You are supposed to stay ON it."]
const O_SALT := "Hard as a rock, that stuff. I bet she can't chew it."
const O_HOT := "And now something she really won't like."
const O_STORM := ["Thanks. That was close.", "Just... don't let go."]
const O_LEFT := ["Where WERE you?", "Twice? Really?"]
const O_FINE := "I'm fine! It's FINE!"
const O_DONT := "Not the seed. NOT THE SEED!"
const O_NOT_US := "We are not in it. We were just leaving."
const O_SAW := "Salt! Did you see that? She can't chew it."
# He has been waiting for this longer than anybody.
const LEMON_SHELF := [
	"Look at you. Still a bit green around the edges.",
	"She took me out this morning. The very top shelf. I closed my eyes. I missed it.",
	"Shh. She is looking for something."]
const LEMON_SIX := "Six limes, kid. SIX."
const LEMON_DO := ["Did you hear that? I'll DO!", "Ninety-seven days. Nobody has ever needed me for anything.", "Hold still. This stings a bit.", "That was the last of it. Make it count."]
const LEMON_TOP := "Kid! KID! I can see the TOP!"
const LEMON_KNOCK := ["Up here, kid! On the bread bin!", "Come up! You look like you are on fire already."]
# She was a wedding present.
const BLENDA := "BLENDA"
const BLENDA_LINE := "has been waiting for this for eleven years"
const B_WAKES := ["...hello? Is it time?", "It IS time! Eleven years in a box!", "What are we making? No. Don't tell me. I LOVE surprises.", "Oh! And there comes the avocado!"]
const B_COME := "Don't be shy, darling. In you go!"
const B_SALT := "Khh! What was THAT?"
const B_TALK := ["Come closer! I don't bite. I BLEND.", "It says ONE avocado. I can count, darling.", "Dance with me!", "I have dreamt of this. In the dark. Next to the fondue set."]
const B_NIBBLE := ["You don't fit. How rude.", "Smaller pieces, please!"]
const B_JAM := ["What... is... THAT?", "My TEETH!"]
const B_BACK := ["Hrm. Where were we? Ah yes. YOU.", "I am fine. I have a warranty."]
const B_LID := ["My LID!", "No lid? Then everybody gets some."]
const B_SPIT := ["Taste this!", "Needs avocado!", "More for you!"]
const B_HOT := ["HOT! HOT! HOT!", "Who puts a CHILI in the... oh. Right."]
const B_GLASS := ["My glass. My beautiful glass.", "You know what? The party is just getting started.", "SPEED. THREE."]
const B_STONE := ["Oh.", "That was a stone.", "It was the best evening of my life."]
const R_STONE := ["He had kept it through a fridge, a cat, a hamster and a robot.", "Now it had a crack from top to bottom.", "It still weighed the same."]
# There is one thing left on the list.
const R_DINNER := ["Onion. Tomatoes. Chili. Lemon. Salt.", "They had made dinner."]
const O_LIST := ["There is one thing left on the list.", "If it isn't in that bowl, she will look for it. Behind everything.", "Moms find things.", "And it says ONE."]
const O_SPOON := ["No. You have a seed. I have a spoon.", "Here. You will need something to dig with."]
const O_TOASTER := ["See the little window up there? It is open.", "And that is a toaster. It throws things."]
const O_BOWL := ["Oh. That is nice, actually. It's soft.", "I have a feeling this is going to be a very good guacamole.", "I'm not crying. It's the onion.", "Go. Before she finds the candles."]
const O_STILL := ["Still here?", "It's warm. I'm fine. Go.", "..."]
const R_ALONE := "Nobody said anything for a while."
const R_FLIGHT := ["Outside smelled of soil.", "This time for a lot longer than two seconds."]
# In the bread bin. Everybody in here has been told that he is still good for something.
const BANANA := "Banana"
const BANANA_SAYS := [
	["Too brown for the salad. Too brown for the lunchbox. So it's the bread bin.", "Do you know what they do with us? They make BREAD out of us. Bread! Out of a banana!", "The lid does not close properly. Over there. Say hello to the light."],
	["Back so soon?", "You are a bit browner. It suits you. I'm one big freckle, look."],
	["They say the spots are where it is sweetest.", "Go on. I'll keep your place warm."],
	["I had a cousin who became a smoothie. We never talk about it.", "The lid, dear."]]

# Chapter 6. The same night, outside.
const Y_LOOK := "Climb out and look through the window"
const Y_GLUE := "Hold {use} Glue"
const Y_RIDE := "{move} The cat follows the string"
const Y_FLICK := "{use} Flick it. The cat jumps there"
const Y_WATER := "Cats hate water!"
const Y_HUNT := "Get close, aim at her, {use}"
const Y_DIVE := "She is coming! {use} Jump at her"
const Y_STEP := "Hold {use} Glue the tree, and climb on it"
const Y_SOON := "Up! It won't hold for long"
const Y_KITE := "Ants eat glue. Put some on the kite"
const Y_THEY_COME := "They can smell it"
const Y_PUDDLE := "Hold {use} A puddle of glue"
const Y_BAIT := "{swap} Something shiny into the glue"
const Y_BACK := "Now step back and wait"
const Y_CALL := "She is stuck! {call} Call your seed"
const Y_NEAR := "Closer to the nest"
const Y_THIN := "That was not sticky enough"
const Y_GIVE := "Hold {use} Throw the seed into the nest"
const Y_MEND := "Hold {use} Mend her nest"
const Y_TAKE := "{call}"
const Y_AIR := "The night air is good for you"
const TASK_LOOK := "Look through the window"
const TASK_BRIDGE := "Mend the bridge"
const TASK_SHINY := "Follow what glitters"
const TASK_HUNT := "Catch the crow"
const TASK_CLIMB := "Up to her nest"
const TASK_KITE := "Get past the kite"
const TASK_TRAP := "Get your seed back"
const TASK_NEST := "Hold it together"
const TASK_GUTTER := "Find a way down from the roof"
const MARK_LIGHT := "light"
const MARK_BRIDGE := "bridge"
const MARK_SHINY := "shiny"
const MARK_NEST := "nest"
const MARK_KITE := "kite"
const MARK_HATCH := "way down"
const MARK_PIPE := "down"
const MARK_CRACK := "glue"
const R_SOIL := ["He had made it.", "Soil. All around him. Just like the old lemon had said.", "There was just one thing missing."]
const M_BEST := "This is the best guacamole I have ever made."
const M_EAT := "Don't you want any, sweetheart?"
const KID_NO := "I'm not hungry."
const R_I := ["I wasn't hungry.", "I knew who was in there."]
const KID_WINDOW := "Mom! He's at the window!"
const M_NICE := "That's nice, dear."
const R_ARROW := ["I had seen where that crow lives.", "So I showed him."]
const R_CLUMSY := "It was not a good start."
const R_SOFT := ["He was two days old, and he was getting soft.", "It was sticky, too."]
const R_LIKE := "They liked their new bridge. They liked it a lot."
const R_ANTS := ["Ants never say anything.", "They never forget anything, either."]
const R_STRING := ["This morning he had left it his string.", "It had been waiting all day for somebody to pull."]
const R_STEER := "You don't steer a cat. You steer the string."
const R_BRIGADE := ["The cat could have climbed after her.", "It had done that once. It had taken the fire brigade two hours."]
const R_COULD := ["He had his seed. And the way down was right there.", "He could have gone."]
const R_FAR := "This is how far he got."
const R_EMPTY := "There was nothing left of him to give."
const R_THEY := "Ants never forget anything."
const R_LOOKED := ["She looked at him for a while.", "Then she looked the other way."]
const R_SKY := ["The first time he saw the sky, it was for two seconds.", "This time it was all of it."]
const R_DOWN := "And it smelled of soil."
# The crow. Tonight the moon has laid an egg.
const CROW := "LENORE"
const CROW_LINE := "is going to be a mother"
const CROW_EGG := ["The moon has laid an EGG!", "Right in front of my beak! For ME!"]
const CROW_SIT := ["He's MINE! I found him!", "Shhh. Mommy is here.", "Take that CAT away from my child!", "He has my eyes. Look at him."]
const CROW_HIT := ["My TAIL!", "Not in front of the baby!"]
const CROW_DIVE := "Get AWAY from him!"
const CROW_WORM := ["He must be hungry.", "Ooh! A WORM!"]
const CROW_NEST := ["I have tried it with a marble.", "I have tried it with a golf ball.", "I have sat on a Christmas ball for eleven weeks.", "But YOU have a crack. YOU are hatching!"]
const CROW_AWAY := ["Not one step closer!", "He's SLEEPING!"]
const CROW_OOH := ["Ooh. What is THAT?", "Ooh. ANOTHER one?", "Don't look. Don't look. Oh, it's PRETTY."]
const CROW_WAITS := "I'm not coming while you stand there."
const CROW_THANKS := ["For me? How nice of you.", "Thank you. Now go away."]
const CROW_STUCK := ["What... my FEET!", "Not AGAIN!", "Is this GUACAMOLE?"]
const CROW_FREE := "Ha! Free!"
const CROW_BACK := ["MY BABY!", "Never do that to your mother again!"]
const CROW_NO := ["No. No, no, no. The NEST!", "GREGORY!"]
const CROW_GIVE := "You are... giving him back?"
const CROW_HOLD := ["It's breaking!", "Over there! OVER THERE!", "Don't you dare fall down."]
const CROW_BROWN := ["You are all brown.", "Sit down. You'll get wet."]
const CROW_GREEN := ["There is something green in there.", "That's not a beak, is it?"]
const CROW_DIRT := ["Down THERE? In the dirt?", "But it's dark down there."]
const CROW_HANDS := "Hold him with both hands."
const CROW_UP := "Come on. I know a nicer way down."
# He is in a race. Nobody knows who else is.
const SNAIL := "Presto"
const SNAIL_SAYS := ["Out of my way! I'm in a race!", "You again? Keep up!", "I know a short cut.", "Halfway there. Personal best!", "Wrong turn. Don't ask.", "There you are. What took you so long?"]
# In the rain gutter. None of them has ever hatched.
const GLORIA := "Gloria"
const GLORIA_SAYS := [
	["Oh, a new one. Did you hatch? No. None of us did.", "She sat on me for eleven weeks. ELEVEN. I'm made of GLASS, darling.", "I'm not an egg. I'm a DECORATION."],
	["Back again? You did not hatch this time, either.", "That is Howard over there. He is a golf ball. He misses her."],
	["Do you know what I think? She doesn't want an egg.", "She just doesn't want to sit up there on her own."],
	["The pipe, darling. At the end. Mind the leaves."]]

# Chapter 7. The part that nobody saw.
const Z_DIG := "Hold {use} Dig"
const Z_WAY := "{move} and {use} Dig that way"
const Z_HOT := "Too hot! Dig around it"
const Z_STONE := "Stone. Dig around it"
const Z_NOT_UP := "Not up. Down there"
const Z_CALL := "Hold {call} Call your seed"
const Z_GLOW := "It answers! Dig there"
const Z_NOT_ALONE := "Not without your seed"
const Z_GET_IN := "{use} Get in"
const Z_HOP := "{jump} Hop"
const Z_COAT := "{swap} Put it down next to you"
const Z_SIT := "Sit down next to it"
const Z_BOTH := "Hold {use} and {alt}"
const Z_BOTH_TOO := "Or hold {swap} and {call}"  ## on most touchpads one can't press left and right at the same time
const Z_LET_GO := "Let go."
const TASK_ARROW := "Follow the arrow"
const TASK_DOWN := "Dig down"
const TASK_DARK := "Find your seed"
const TASK_PLACE := "There is room for two"
const MARK_HERE := "here"
## He was seven, and he has drawn it: words...
const SOIL_WORDS := ["DIG!", "stones (Dad)", "too small", "a worm (nice)", "HOT!!!", "compost", "the big tree", "down here", "leaves from before I was born", "10 meters", "50 meters", "a dinosaur!!", "this used to be the sea", "1000 meters", "NOT before 2050!!"]
## ...where they are, how big, and how crooked.
const SOIL_PLACES := [[-31.6, -2.3, 1.1, 0.10], [-55.0, -8.45, 0.9, 0.02], [-33.5, -11.6, 0.8, 0.05], [-19.4, 1.25, 1.0, 0.05], [-1.2, 5.2, 2.6, 0.08], [13.5, 15.5, 1.7, -0.06], [35.4, -8.2, 1.1, 0.72], [13.4, -10.6, 1.0, -0.04], [-47.0, -34.6, 1.0, 0.03], [3.0, -54.0, 1.2, -0.28], [14.0, -70.2, 1.2, 0.24], [-16.0, -91.0, 2.0, 0.05], [-40.0, -76.4, 1.2, 0.06], [-50.0, -91.4, 1.3, 0.0], [19.4, 5.0, 0.72, 0.05]]
const R_BED := ["Nobody saw this part.", "I was in bed. I was supposed to be asleep.", "So I have to make it up.", "But I have drawn it so many times that I know exactly what it looked like."]
# He lives down there. He doesn't see anything, and he has never missed it.
const HUMUS := "Humus"
const HUMUS_HELLO := [
	"Oh! Somebody is digging. With a SPOON! How old-fashioned.",
	"Humus. With one M. The other one is a dip. We don't talk about dips down here.",
	"Let me smell you. Mmh. Brown from top to bottom. WONDERFUL!",
	"Up there they make such a fuss about it. Down here everybody wants to be brown.",
	"You want to go DOWN? Everybody else always wants to go up. Then mind the middle. It is seventy degrees in there."]
const HUMUS_MORE := [
	["Everything comes down to me in the end. Peels. Leaves. Homework.", "I don't see anything, by the way. I have never missed it."],
	["Below it or over it. Just not through it."]]
const HUMUS_HOT := "Not through the middle, my friend!"
const HUMUS_BYE := "I'll take the long way. I always do."
# The last line on the list.
const M_COMPOST := ["Compost. And that was the last one.", "Good night, everybody."]
const R_THURSDAY := "And that was Thursday."
const R_DARK := ["It was very dark.", "And very quiet."]
const R_ANSWER := ["It had always come when he called.", "This time it couldn't.", "So he went to it."]
const LEMON_BOTTOM := [
	"Kid? KID! Is that you? You smell different.",
	"I saw the TOP! And now look at me: the very bottom. Nobody I know has ever seen both.",
	"They squeezed me to the last drop. Ninety-seven days I have waited for that. It tickled.",
	"Where is your... Oh. It came past here. It was glowing, kid. As if it knew the way.",
	"Down there. And don't look so sad. I told you on the first day. That is not a wound. That is a tree."]
const LEMON_MORE := "Go on, kid. I'm staying. It's warm, and nobody turns off the light. There isn't one."
const BANANA_BOTTOM := ["They made bread out of me.", "And do you know what? It was REALLY good bread."]
const R_COAT := ["It was his coat. The rest of the name was still on it.", "And in the middle of it lay the seed. He had caught it.", "He always caught it."]
const R_SLIDE := ["It was a hundred meters deep. At least.", "There was a dinosaur. There is always a dinosaur.", "And for a moment they were round again."]
const R_BOTTOM := "It wasn't dark down there at all."
const R_BEFORE := ["Somebody had been here before.", "On the very first night. With a teaspoon.", "He could have stayed.", "He had gone back up. Because there was room for two."]
const R_HANDS := ["He had thrown it, and he had lost it.", "He had called it, and it had always come.", "He had carried it for two days. For an avocado, that is a whole life."]
const R_HESITATE := ["It's all right.", "Take your time.", "There is no hurry."]
const R_THAT := "That is how I think it was."
# Friday. And then all the other days.
const R_MORNING := "In the morning I went out to look."
const R_HOLE := ["There was a hole, exactly as big as he was.", "And a stick with his name on it. The whole name.", "I never found out who had put it there."]
const KID_WATER_2 := "I brought you some water."
const KID_FOUR := "I'll be back at four."
const R_WATER := ["And I was.", "I was there the next day, too. And the day after that.", "I forgot a lot of things. My gym bag. My maths book. My own birthday, once.", "I never forgot the water."]
const R_NOTHING := ["For a long time nothing happened.", "That's how it is with trees."]
const KID_LEAVES := "MOM! It has LEAVES!"
const M_OH := "...Oh."
const CROW_LAST := "SHHH! They are SLEEPING!"

# What has gone missing in this house over the years. It was all down there.
const R_FOUND := {
	"marble": "My best marble! I had blamed the cat.",
	"car": "My red car! I had looked for it everywhere. Except in the compost.",
	"sock": "One sock. It is always one sock.",
	"key": "The key to the shed. Dad had bought a new shed.",
	"homework": "My maths homework. I had said the cat had eaten it.",
	"star": "I have no idea what that is. But it was mine."}

# The very last receipt. Everybody who was in it, and what has become of them.
const CAST := "Everybody"
const THE_CAT := "The cat"
const THE_HAMSTER := "The hamster"
const THE_SEED := "The seed"
const CAST_WHO := ["", "?", MOM, LEMON, POP, THE_CAT, KID, THE_HAMSTER, "Dustin", "Blenda", BANANA, "Lenore", GLORIA, SNAIL, HUMUS, THE_SEED]  ## "" is his name, "?" is the rest of it
const CAST_NOW := ["a tree", "caught it", "priceless", "squeezed", "melted", "asleep", "grown up", "full", "charging", "salty", "good bread", "Shhh!", "not an egg", "still first", "one M", "see above"]
const ALL_OF_IT := "All of it"
const NEVER_MIND := "never mind"
## A "#" in front makes it small. Whoever made this game goes in here, too.
const THE_MAKERS := ["My Avocado Journey", "#An idea from a childhood. It took a while to get ripe.", "", "#Made with the Godot Engine, by its contributors (MIT licence)", "#Font: Pixelify Sans, by the Pixelify Sans Project Authors (OFL)", ""]
const FOR_YOU := "And thank YOU."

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
	["flung", "Metal things thrown"],
	["notes", "Notes played"],
	["popcorn", "Flights with popcorn"],
	["fed", "Times the hamster was full"],
	["cracked", "Cracks in its ball"],
	["rolled", "Rolled together, in avocados"],
	["bowled", "Vases bowled over"],
	["passed", "Seeds passed"],
	["crashed", "Times Dustin found an obstacle"],
	["sucked", "Small things he ate"],
	["tomatoes", "Tomatoes bumped into"],
	["rockets", "Rockets"],
	["seasoned", "Things put into Blenda"],
	["fives", "High fives"],
	["held", "Times you held on to him"],
	["reached", "Hands held out"],
	["glued", "Spoonfuls of himself"],
	["ridden", "Ridden on a cat, in avocados"],
	["leaps", "Jumps on a cat"],
	["shiny", "Shiny things found"],
	["wet", "Times the cat got wet"],
	["paws", "Times the crow met a paw"],
	["sticky", "Times she got stuck"],
	["mended", "Things mended"],
	["dug", "Spoonfuls of soil"],
	["found", "Lost things found"],
	["watered", "Glasses of water"],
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
	["THE MAIN ATTRACTION", "Everything came to him. Mostly fast.", "flung", 1.1],
	["THE COOK", "Nobody left the table hungry.", "fed", 0.34],
	["THE BOWLING BALL", "Never once touched the brakes.", "rolled", 95],
	["THE GOOD PASS", "There is always somebody to throw to.", "passed", 0.8],
	["THE HOT ONE", "Everything he touched was on fire.", "rockets", 1.0],
	["THE SECRET INGREDIENT", "It would not have been the same without him.", "seasoned", 0.27],
	["THE COWBOY", "You don't steer a cat. You steer the string.", "ridden", 95],
	["THE GLUE", "Everything held together because of him.", "glued", 34],
	["THE GARDENER", "Left nothing behind but a hole.", "dug", 14],
	["THE JUMPING BEAN", "Technically still an avocado.", "jumps", 24.0],
	["ALMOST GUACAMOLE", "Took every hit and kept going.", "hurt", 2.4],
	["A VERY FINE AVOCADO", "Ripe, calm and in one piece."],
]
