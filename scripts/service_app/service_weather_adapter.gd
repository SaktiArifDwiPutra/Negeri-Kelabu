class_name ServiceWeatherAdapter
extends RefCounted
## Read-only Weather adapter for Jasa Warga discovery filtering.
## Never fabricates a fake CLEAR fallback when no Weather System exists.

enum WeatherRequirement {
	ANY,
	CLEAR,
	RAINY,
}

var _provider: Variant = null


func _init(provider: Variant = null) -> void:
	_provider = provider


func set_provider(provider: Variant) -> void:
	_provider = provider


func is_weather_system_available() -> bool:
	if _provider == null:
		return false
	if _provider is Callable:
		var fn: Callable = _provider as Callable
		if not fn.is_valid():
			return false
		var res: Variant = fn.call()
		if res is Dictionary:
			return bool((res as Dictionary).get("available", false))
		return false
	if _provider is Object and (_provider as Object).has_method("is_weather_system_available"):
		return bool((_provider as Object).call("is_weather_system_available"))
	return false


func get_weather_state() -> Dictionary:
	if not is_weather_system_available():
		return {
			"available": false,
			"condition": null,
		}
	if _provider is Callable:
		var res: Variant = (_provider as Callable).call()
		if res is Dictionary:
			var d: Dictionary = res as Dictionary
			return {
				"available": bool(d.get("available", false)),
				"condition": d.get("condition", null),
			}
	if _provider is Object and (_provider as Object).has_method("get_weather_state"):
		var res_obj: Variant = (_provider as Object).call("get_weather_state")
		if res_obj is Dictionary:
			return (res_obj as Dictionary).duplicate(true)
	return {
		"available": false,
		"condition": null,
	}


func does_request_match_weather(requirement: WeatherRequirement) -> bool:
	if requirement == WeatherRequirement.ANY:
		return true
	var state: Dictionary = get_weather_state()
	if not bool(state.get("available", false)):
		return false
	var current_cond: Variant = state.get("condition", null)
	if current_cond == null:
		return false
	return int(current_cond) == int(requirement)

