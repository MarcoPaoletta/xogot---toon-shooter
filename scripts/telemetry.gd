class_name Telemetry
## Optional bridge to the Sentry addon (addons/sentry, settings under [sentry] in project.godot).
##
## The addon is a native GDExtension. It loads in desktop Godot and in exported builds, but not where native
## extensions can't load (Xogot). No game script names SentrySDK directly, so the game parses and runs the
## same everywhere: when the SDK is missing, every call here does nothing (with_span still runs the work).
##
## Errors need no code: the SDK captures GDScript runtime errors and push_error() on its own.


## The SentrySDK singleton, or null when the addon isn't loaded.
static func sdk() -> Object:
	if Engine.has_singleton("SentrySDK"):
		return Engine.get_singleton("SentrySDK")
	return null


## Runs `work` inside a performance span named `op_name` and returns its result.
static func with_span(op_name: String, attributes: Dictionary, work: Callable) -> Variant:
	var s := sdk()
	if s == null:
		return work.call()
	return s.with_span(op_name, func(span: Object) -> Variant:
		span.set_attributes(attributes)
		return work.call())


## A searchable structured log line (Sentry > Explore > Logs).
static func info(message: String, attributes: Dictionary = {}) -> void:
	var s := sdk()
	if s != null:
		s.logger.info(message, [], attributes)


static func count(metric: String, value: int = 1, attributes: Dictionary = {}) -> void:
	var s := sdk()
	if s != null:
		s.metrics.count(metric, value, attributes)


static func distribution(metric: String, value: float, attributes: Dictionary = {}, unit := "") -> void:
	var s := sdk()
	if s != null:
		s.metrics.distribution(metric, value, unit, attributes)
