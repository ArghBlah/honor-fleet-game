# Formats launcher tubes for the ship-status readout: cooldown plus any queued salvo that reserves the tube.
# Presentation-only: reads launcher and order data, never changes it.
class_name TubeStatus
extends RefCounted


static func tube_states(launchers: Array, orders: Array, game_time: float) -> PackedStringArray:
	var parts := PackedStringArray()
	for launcher in launchers:
		var tube_id := str(launcher["id"])
		var remaining := maxf(0.0, float(launcher["ready_at"]) - game_time)
		var state := "READY" if remaining <= 0.0 else "%.1fs" % remaining
		var reserved := ""
		for order in orders:
			if tube_id in order.get("launcher_ids", []):
				reserved = " [#%d T+%.1f]" % [int(order["order_id"]), float(order["t"])]
				break
		parts.append("%s:%s%s" % [tube_id.trim_prefix("tube-"), state, reserved])
	return parts
