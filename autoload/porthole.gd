extends Node

signal shut()

const ANDROID_HELPER: String = "com.captaincooksthegame.game.WebviewHelper"
const IOS_SINGLETON: String = "CaptainCooksWebview"

var _android_runtime: Object = null
var _android_helper: Variant = null
var _ios_singleton: Object = null

var _is_open: bool = false
var _confirmed_open: bool = false
var _back_quits_before_open: bool = true


func _ready() -> void:
	if Engine.has_singleton("AndroidRuntime"):
		_android_runtime = Engine.get_singleton("AndroidRuntime")
		var wrapped: Variant = JavaClassWrapper.wrap(ANDROID_HELPER)
		if wrapped != null:
			wrapped.isOpen()
			if JavaClassWrapper.get_exception() == null:
				_android_helper = wrapped
	elif Engine.has_singleton(IOS_SINGLETON):
		_ios_singleton = Engine.get_singleton(IOS_SINGLETON)


func is_native() -> bool:
	return _android_helper != null or _ios_singleton != null


func is_open() -> bool:
	return _is_open


func show_page(url: String) -> void:
	if not is_native():
		OS.shell_open(url)
		return
	if _is_open:
		return

	if _ios_singleton != null:
		_is_open = true
		_confirmed_open = false
		_ios_singleton.open(url)
		return

	var activity: Variant = _android_runtime.getActivity()
	if activity == null:
		OS.shell_open(url)
		return

	_back_quits_before_open = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	_is_open = true
	_confirmed_open = false
	_android_helper.open(activity, url)


func shut_page() -> void:
	if not _is_open:
		return
	if _ios_singleton != null:
		_ios_singleton.close()
	elif _android_helper != null and _android_runtime != null:
		_android_helper.close(_android_runtime.getActivity())


func _notification(what: int) -> void:
	var back_pressed: bool = what == NOTIFICATION_WM_GO_BACK_REQUEST
	if back_pressed and _is_open and _android_helper != null and _android_runtime != null:
		_android_helper.onBackPressed(_android_runtime.getActivity())


func _process(_delta: float) -> void:
	if not _is_open:
		return

	var still_open: bool = false
	if _ios_singleton != null:
		still_open = bool(_ios_singleton.is_open())
	elif _android_helper != null:
		still_open = bool(_android_helper.isOpen())
	else:
		return

	if still_open:
		_confirmed_open = true
		return

	if not _confirmed_open:
		return

	_is_open = false
	_confirmed_open = false
	if _android_helper != null:
		get_tree().quit_on_go_back = _back_quits_before_open
	shut.emit()
