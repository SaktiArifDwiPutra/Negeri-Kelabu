class_name ServiceRngProvider
extends RefCounted
## Injectable RNG abstraction supporting runtime entropy, seeded RNG, and scripted test rolls.

enum Mode {
	RANDOM,
	SEEDED,
	SCRIPTED,
}

var _mode: Mode = Mode.RANDOM
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _scripted_rolls: Array[float] = []
var _script_cursor: int = 0
var _roll_count: int = 0


static func create_random() -> ServiceRngProvider:
	var inst: ServiceRngProvider = new()
	inst._mode = Mode.RANDOM
	inst._rng.randomize()
	return inst


static func create_seeded(seed_value: int) -> ServiceRngProvider:
	var inst: ServiceRngProvider = new()
	inst._mode = Mode.SEEDED
	inst._rng.seed = seed_value
	return inst


static func create_scripted(rolls: Array[float]) -> ServiceRngProvider:
	var inst: ServiceRngProvider = new()
	inst._mode = Mode.SCRIPTED
	inst._rng.randomize()
	inst._scripted_rolls = rolls.duplicate()
	inst._script_cursor = 0
	return inst


func get_roll_count() -> int:
	return _roll_count


func roll_unit_float() -> float:
	_roll_count += 1
	var raw_value: float = 0.999999
	if _mode == Mode.SCRIPTED and not _scripted_rolls.is_empty():
		var idx: int = mini(_script_cursor, _scripted_rolls.size() - 1)
		raw_value = _scripted_rolls[idx]
		_script_cursor += 1
	else:
		raw_value = _rng.randf()

	if is_nan(raw_value) or is_inf(raw_value):
		return 0.999999
	return clampf(raw_value, 0.0, 0.999999)
