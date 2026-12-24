extends SceneTree


func _initialize() -> void:
	var resources := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0]).hex_encode()
	var source := Image.new()
	if source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/icon.png")) != OK:
		quit(1)
		return
	var required := [16, 32, 48, 64, 128, 256]
	for chunk in resources.split("89504e470d0a1a0a").slice(1):
		var end := chunk.find("49454e44ae426082")
		if end < 0:
			continue
		var icon := Image.new()
		var png := ("89504e470d0a1a0a" + chunk.left(end + 16)).hex_decode()
		if icon.load_png_from_buffer(png) != OK:
			continue
		var size := icon.get_width()
		if size not in required or icon.get_height() != size:
			continue
		var expected := source.duplicate() as Image
		expected.resize(size, size, Image.INTERPOLATE_LANCZOS)
		# Allow minor differences in resampling and transparent edge pixels.
		if expected.compute_image_metrics(icon, false).mean < 2.0:
			required.erase(size)
	if not required.is_empty():
		push_error("Missing or incorrect Bloodbound icons: %s" % [required])
		quit(1)
		return
	print("Bloodbound Windows icons verified (16–256 px)")
	quit()
