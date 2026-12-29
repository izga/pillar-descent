class_name Lines
## Everything Plop says, and the jokes on the end screens.

const FALL := ["Wheee!", "I regret nothing!", "My tummy!", "Gravity again?!", "Look, no hands!"]
const LAND := ["Oof.", "My bum!", "Nailed it.", "Soft-ish.", "Ow. Again!", "Mmm, icing."]
const BOUNCE := ["Boing!", "Again! Again!", "Jelly legs!", "I'm a bird!"]
const CRUMBLE := ["Uh-oh.", "Crumbs!", "Who baked this?", "Not the biscuit!"]
const CLOSE := ["Too spicy!", "Eek!", "I felt that!", "Nope nope nope"]
const SLEEPY := ["*yaaawn*", "Five more minutes...", "So... sleepy...", "Wake me later"]
const DIZZY := ["I'm gonna hurl", "Make it stop!", "Which way is up?"]
const FLOW := ["Smooth!", "Buttery!", "Silky!", "Unreal!", "PLOPTASTIC!"]
const WIN := ["PLOP!", "SPLAT-TACULAR!", "SWEET LANDING!", "TOUCHDOUGH!", "PIECE OF CAKE!"]
const FAIL_HAZARD := ["Spicy bum!", "That chilli had a point.", "Too hot to handle.", "Plop has left the bakery.", "Ouch-erino!", "10/10 dive. Wrong place."]
const FAIL_STUCK := ["Plop fell asleep.", "Nap time won.", "Zzz... five more layers...", "Too comfy to continue."]
const FAIL_CLOSE := ["SO close!", "One more try. You know you want to.", "The cake was RIGHT there!"]

static var _last := {}


## Never the same line twice in a row.
static func pick(lines: Array) -> String:
	var index := randi() % lines.size()
	if _last.get(lines, -1) == index:
		index = (index + 1) % lines.size()
	_last[lines] = index
	return lines[index]


## Shown at the start of the level where a piece appears for the first time.
const NEW_PIECES := {
	LevelGenerator.FIRST_SLOPE: ["Slides!", "Turn with the slope to go faster"],
	LevelGenerator.FIRST_HAZARD: ["Chillies!", "Spikes are hot. Turn the other way"],
	LevelGenerator.FIRST_BOUNCE: ["Jelly!", "Bounce over the chillies"],
	LevelGenerator.FIRST_CRUMBLE: ["Biscuits!", "No gap? Break the biscuit"],
}
