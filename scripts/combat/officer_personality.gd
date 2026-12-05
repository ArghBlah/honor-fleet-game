# Commanding officers' personalities, and how a commander answers a demand to surrender.
# HOUSE rules throughout (PROJECT_NOTES section 6a, requests 1 and 6). Pure logic, no scene access,
# so it can be tested headless.
extends RefCounted

# surrender: added to the % chance of accepting a demand to surrender.
# strike: added to the d10 target when a single ship weighs striking on its own (playtest's
#   _ai_consider_surrender).
# demand: added when an officer with this personality is the one making a demand (their name carries weight).
# weight: how often the personality is rolled (out of the total of all weights).
const PERSONALITIES := {
	"steady": {"name": "Steady", "surrender": 0, "strike": 0, "demand": 0, "weight": 30,
		"blurb": "Judges the odds coolly and acts on them.",
		"accept": "\"The position is untenable. We accept your terms.\"",
		"refuse": "\"Not while the odds are what they are. Request denied.\""},
	"honourable": {"name": "Honourable", "surrender": -10, "strike": -1, "demand": 5, "weight": 20,
		"blurb": "Yields to a superior force, but never early. Enemies trust their word.",
		"accept": "\"You have fought well. On my honour, we strike.\"",
		"refuse": "\"My duty is not yet done. With respect, no.\""},
	"cautious": {"name": "Cautious", "surrender": 10, "strike": 1, "demand": 0, "weight": 15,
		"blurb": "Reluctant to risk the ship or the people in it.",
		"accept": "\"There's no sense in more dying. We strike.\"",
		"refuse": "\"We're not finished yet. Stand off.\""},
	"compassionate": {"name": "Compassionate", "surrender": 20, "strike": 1, "demand": 0, "weight": 12,
		"blurb": "Puts the lives of the crew first. Repeated demands don't harden them.",
		"accept": "\"My people have given enough. We accept.\"",
		"refuse": "\"I can't hand them over yet. Not yet.\""},
	"hardline": {"name": "Hard-liner", "surrender": -25, "strike": -2, "demand": -5, "weight": 13,
		"blurb": "Fights on long after the odds turn. Hard to deal with, on either side.",
		"accept": "\"...Very well. Damn you. We strike.\"",
		"refuse": "\"You'll have to come and take her.\""},
	"glory": {"name": "Glory-seeker", "surrender": -15, "strike": -1, "demand": -5, "weight": 10,
		"blurb": "Wants a name. A surrender would end the career they're building.",
		"accept": "\"This isn't over. Not for me. ...We strike.\"",
		"refuse": "\"And go down in history as the one who quit? Never.\""},
}
const ORDER := ["steady", "honourable", "cautious", "compassionate", "hardline", "glory"]

const EVEN_ODDS_RATIO := 1.0     # never surrenders while its fleet is at least as strong as yours
const NO_SURRENDER_RATIO := 0.6  # at or above this strength ratio the base chance is zero
const RATIO_SLOPE := 125.0       # % chance per unit of strength ratio below NO_SURRENDER_RATIO
const DISABLED_WEIGHT := 25.0    # % added when every ship in its fleet is crippled
const REFUSAL_STIFFEN := 5       # % lost per earlier refusal this battle (pride), except Compassionate
const MAX_CHANCE := 95


# Picks a personality from a roll of 1..total weight (pass randi_range(1, total_weight())).
static func pick(roll: int) -> String:
	var running := 0
	for id in ORDER:
		running += int(PERSONALITIES[id]["weight"])
		if roll <= running:
			return id
	return "steady"


static func total_weight() -> int:
	var total := 0
	for id in ORDER:
		total += int(PERSONALITIES[id]["weight"])
	return total


static func display_name(id: String) -> String:
	return str(PERSONALITIES.get(id, PERSONALITIES["steady"])["name"])


static func field(id: String, key: String):
	return PERSONALITIES.get(id, PERSONALITIES["steady"])[key]


# % chance (0..MAX_CHANCE) that a commander accepts a demand to surrender for their whole fleet.
# their_strength / our_strength: fighting strength of the defender's and the demander's fleets.
# able / total: the defender's ships still able to fight, and all its ships still in the battle.
# refusals: how many demands this commander has already refused this battle.
# demander: the personality of the officer making the demand ("" if none).
static func surrender_chance(their_strength: float, our_strength: float, able: int, total: int, personality: String, refusals: int, demander: String = "") -> int:
	if our_strength <= 0.0 or total <= 0:
		return 0
	var ratio := their_strength / our_strength
	if ratio >= EVEN_ODDS_RATIO:
		return 0
	var chance := maxf(0.0, NO_SURRENDER_RATIO - ratio) * RATIO_SLOPE
	chance += (1.0 - float(able) / float(total)) * DISABLED_WEIGHT
	if chance <= 0.0:
		return 0
	chance += float(field(personality, "surrender"))
	if demander != "":
		chance += float(field(demander, "demand"))
	if personality != "compassionate":
		chance -= float(REFUSAL_STIFFEN * refusals)
	return clampi(roundi(chance), 0, MAX_CHANCE)
