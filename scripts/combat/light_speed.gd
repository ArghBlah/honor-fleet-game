# Light-speed lag and the full ping. House rules, not from the book (the book's tactical hex is 0.8 light-seconds,
# which would make light slower than our missiles; see PROJECT_NOTES section 6a).
class_name LightSpeed
extends RefCounted

const LIGHT_HEXES_PER_S := 24.0       # HOUSE (Build 231): light covers 24 hexes/s (4x missile speed; 4.2s per 100 hexes)
const PING_RADIUS_HEXES := 180.0      # HOUSE: twice the radius of the 90-hex ring (the ring's diameter)


# Seconds for light (and so any laser data link or ping) to cross a distance in hexes.
static func lag_seconds(distance_hexes: float) -> float:
	return maxf(0.0, distance_hexes) / LIGHT_HEXES_PER_S


# True if a full ping reaches a target at this distance.
static func ping_reaches(distance_hexes: float) -> bool:
	return distance_hexes <= PING_RADIUS_HEXES


# How far a ping's wavefront has spread this many seconds after it went out (stops at the ping's reach).
static func front_radius(age_seconds: float) -> float:
	return minf(PING_RADIUS_HEXES, maxf(0.0, age_seconds) * LIGHT_HEXES_PER_S)


# Seconds from emission until the echo off a ship this far away gets back to the emitter (out and back).
static func echo_seconds(distance_hexes: float) -> float:
	return 2.0 * lag_seconds(distance_hexes)
