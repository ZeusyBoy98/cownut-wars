class_name WaveGenerator
extends RefCounted

## Builds waves from a plan so they never have to be entered by hand.
##
## Waves are grouped into acts by rhino colour:
##   1-15  base   16-30 blue   31-45 pink   46-60 red
##   61-75 white  76-90 black  91-100 gold   101+ endless gold
## Acts 2-6 share one 15-wave shape: the new colour's basic, runner, jacked
## and pistol each get an intro wave, plus rushes, a boss (10th) and a finale (15th).
## Wave numbers here are 1-based (wave 1 is the first wave).

const COLOURS = ["base", "blue", "pink", "red", "white", "black", "gold"]

## Crowds grow by this much per act, on top of each colour's own stat jump.
const CROWD_GROWTH = 0.12
## Endless waves after 100 grow by this factor each wave.
const ENDLESS_GROWTH = 1.1


static func make(number: int) -> Wave:
	var wave = Wave.new()
	var sections: Array[WaveSection] = []
	sections.assign(_sections(number))
	wave.sections = sections
	return wave


static func rhino(kind: String, colour: String) -> RhinoLevel:
	var file = kind if colour == "base" else colour
	return load("res://rhinos/%s/%s.tres" % [kind, file])


## One group of identical rhinos. `count` is rounded; slow rhinos (speed 100
## or less) are kept at least 0.5s apart so they don't stack into one blob.
static func section(count: float, kind: String, colour: String, interval: float, after := 2.0) -> WaveSection:
	var s = WaveSection.new()
	s.rhino = rhino(kind, colour)
	s.amount = maxi(1, roundi(count))
	if s.rhino.speed <= 100:
		interval = maxf(interval, 0.5)
	s.interval = interval
	s.after = after
	return s


static func _sections(n: int) -> Array:
	if n <= 15:
		return _act_one(n)
	if n <= 90:
		return _colour_act(1 + (n - 16) / 15, 1 + (n - 16) % 15)
	if n <= 100:
		return _gold_act(n - 90)
	return _endless(n)


static func _act_one(r: int) -> Array:
	var b = "base"
	match r:
		1: return [section(6, "basic", b, 2.5)]
		2: return [section(10, "basic", b, 2.0)]
		3: return [section(14, "basic", b, 1.5)]
		4: return [section(8, "runner", b, 1.0), section(6, "basic", b, 2.0)]
		5: return [section(15, "basic", b, 1.0), section(10, "runner", b, 0.5)]
		6: return [section(20, "runner", b, 0.4)]
		7: return [section(15, "basic", b, 0.8), section(15, "runner", b, 0.4)]
		8: return [section(1, "jacked", b, 2.0), section(10, "basic", b, 1.5)]
		9: return [section(3, "jacked", b, 4.0), section(20, "runner", b, 0.3)]
		10: return [section(6, "jacked", b, 3.0), section(20, "basic", b, 0.5)]
		11: return [section(2, "pistol", b, 3.0), section(10, "basic", b, 1.0)]
		12: return [section(5, "pistol", b, 2.0), section(15, "runner", b, 0.3)]
		13: return [section(25, "basic", b, 0.5), section(5, "jacked", b, 2.0)]
		14: return [section(8, "pistol", b, 1.5), section(4, "jacked", b, 3.0), section(25, "runner", b, 0.25)]
		_: return [section(30, "basic", b, 0.5), section(30, "runner", b, 0.25), section(8, "jacked", b, 2.0), section(8, "pistol", b, 1.5)]


## Act k (1 = blue ... 5 = black), wave r of 15 within the act.
static func _colour_act(k: int, r: int) -> Array:
	var cur = COLOURS[k]
	var prev = COLOURS[k - 1]
	var m = 1.0 + CROWD_GROWTH * (k - 1)
	match r:
		1: return [section(5, "basic", cur, 2.5), section(20 * m, "basic", prev, 0.6)]
		2: return [section(25 * m, "runner", prev, 0.25), section(10 * m, "basic", cur, 1.2)]
		3: return [section(12 * m, "runner", cur, 0.6), section(15 * m, "basic", prev, 0.6)]
		4: return [section(20 * m, "basic", cur, 0.8), section(20 * m, "runner", cur, 0.4)]
		5: return [section(6 * m, "jacked", prev, 2.0), section(25 * m, "basic", cur, 0.5), section(30 * m, "runner", cur, 0.2)]
		6: return [section(2, "jacked", cur, 5.0), section(20 * m, "basic", cur, 0.8)]
		7: return [section(50 * m, "runner", cur, 0.15)]
		8: return [section(3, "pistol", cur, 3.0), section(6 * m, "pistol", prev, 1.5), section(20 * m, "basic", cur, 0.6)]
		9: return [section(6 * m, "pistol", cur, 1.5), section(4 * m, "jacked", cur, 3.0), section(30 * m, "runner", cur, 0.2)]
		10: return [section(10 * m, "jacked", cur, 2.0), section(8 * m, "pistol", prev, 1.0), section(30 * m, "basic", cur, 0.5)]
		11: return [section(40 * m, "basic", cur, 0.5)]
		12: return [section(60 * m, "runner", cur, 0.12), section(10 * m, "pistol", cur, 1.0)]
		13: return [section(8 * m, "jacked", cur, 2.0), section(12 * m, "pistol", cur, 1.0)]
		14: return [section(30 * m, "basic", cur, 0.5), section(40 * m, "runner", cur, 0.15), section(8 * m, "jacked", cur, 2.0), section(10 * m, "pistol", cur, 1.0)]
		_: return [section(40 * m, "basic", cur, 0.5), section(50 * m, "runner", cur, 0.12), section(12 * m, "jacked", cur, 1.5), section(15 * m, "pistol", cur, 0.8)]


static func _gold_act(r: int) -> Array:
	var g = "gold"
	var bk = "black"
	match r:
		1: return [section(5, "basic", g, 3.0), section(40, "basic", bk, 0.5)]
		2: return [section(15, "runner", g, 0.5), section(50, "runner", bk, 0.12)]
		3: return [section(3, "jacked", g, 5.0), section(20, "basic", g, 0.8)]
		4: return [section(5, "pistol", g, 3.0), section(15, "pistol", bk, 0.8)]
		5: return [section(30, "basic", g, 0.5), section(30, "runner", g, 0.25), section(10, "jacked", bk, 1.5)]
		6: return [section(80, "runner", g, 0.1)]
		7: return [section(10, "pistol", g, 1.0), section(10, "jacked", g, 2.0)]
		8: return [section(50, "basic", g, 0.5), section(15, "pistol", g, 0.8)]
		9: return [section(20, "jacked", g, 1.0), section(60, "runner", g, 0.12)]
		_: return [section(40, "basic", g, 0.5), section(60, "runner", g, 0.1), section(25, "jacked", g, 1.0), section(25, "pistol", g, 0.6)]


## After wave 100: the final gold army, a bit bigger every wave.
static func _endless(n: int) -> Array:
	var m = pow(ENDLESS_GROWTH, n - 100)
	var g = "gold"
	return [section(40 * m, "basic", g, 0.5), section(60 * m, "runner", g, 0.1), section(25 * m, "jacked", g, 1.0), section(25 * m, "pistol", g, 0.6)]
