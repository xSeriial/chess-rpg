class_name WebUpdate
extends Node
## Loads the newest version of the web build. Browsers keep the old one until then. Only on the
## title screen, because the page reloads.


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.pwa_update_available.connect(JavaScriptBridge.pwa_update)
	if JavaScriptBridge.pwa_needs_update():
		JavaScriptBridge.pwa_update()
