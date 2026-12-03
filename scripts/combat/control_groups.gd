# Pure rules for control groups. The scene decides what to select; these functions decide membership.
class_name ControlGroups
extends RefCounted


# Living members of a group, in stored order, without duplicates. alive maps ship key -> bool.
static func living_members(members: Array, alive: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for key in members:
		var name := str(key)
		if bool(alive.get(name, false)) and not result.has(name):
			result.append(name)
	return result


# Group number for a number-row keycode: 1 to 9, or 0 for any other key.
static func digit_for_keycode(keycode: int) -> int:
	if keycode >= KEY_1 and keycode <= KEY_9:
		return keycode - KEY_0
	return 0
