extends SceneTree
## Renders a scene at 240x160 and saves it. Started by tools/screenshot.sh.

const FRAMES := 10


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var packed: PackedScene = load(args[0])
	if packed == null:
		quit(1)
		return
	root.add_child(packed.instantiate())
	for i in FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	quit(0 if root.get_texture().get_image().save_png(args[1]) == OK else 1)
