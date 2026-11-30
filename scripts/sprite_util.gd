class_name SpriteUtil


static func build_frames(sheet: Texture2D, cell: Vector2i, anims: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var cols := maxi(1, int(sheet.get_width()) / cell.x)
	for anim_name in anims:
		var data: Dictionary = anims[anim_name]
		var key := StringName(anim_name)
		frames.add_animation(key)
		frames.set_animation_speed(key, float(data.get("fps", 8.0)))
		frames.set_animation_loop(key, bool(data.get("loop", true)))
		for idx in data["frames"]:
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2((int(idx) % cols) * cell.x, (int(idx) / cols) * cell.y, cell.x, cell.y)
			frames.add_frame(key, at)
	return frames
