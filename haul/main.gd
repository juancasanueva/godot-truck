extends Node
## The game: menus, the haul being driven, and what happens at its end.

enum {MENU, READY, RUN, DONE, PAUSED, REPLAY, HOME}

const SAVE := "user://rind.cfg"
## Pictures are worked out at about this many million pixels, then sharpened up to the window.
const PIXELS := [0.75, 1.25, 4.0]
const QUALITIES := ["Light", "Balanced", "Full"]
## The paint on the signs of each region, from easy to hard.
const GRADES := [0, 1, 1, 1, 2, 2, 2]
## Older versions remembered the last haul by its place in a list of three.
const FIRST_THREE := ["Hayloft Run", "Sawmill Cut", "Scree Pass"]
## How tall signs without a second line are on a touch screen.
const THUMB := 62.0
## Asks for the closing scene instead of one of the hauls.
const HOMEWARD := -1

var state := MENU
var haul: Haul
var noise: Racket
var band := Band.new()
var hud := Hud.new()
var post := Post.new()
var slip := Slip.new()
var after := Post.new()
var board := Board.new()
var prize := Prize.new()
var film := Film.new()
var farewell := Farewell.new()
## The controls on the glass; there are none on a desktop.
var thumbs: Thumbs
## Whether the game is played by touch.
var fingers := Thumbs.at_hand()
var homeward: Homeward
var rumble := Rumble.new()
var curtain := ColorRect.new()
var waiting := Label.new()
var music := AudioStreamPlayer.new()
var saved := ConfigFile.new()
var book := Logbook.new(saved)
var badges := Badges.new(saved, book)
var lessons := Lessons.new(saved)
## Badges that no delivery note has told about yet.
var _fresh := []
## Where medals and settings are kept; tests use a file of their own.
var file := SAVE
var quality := 1
var view := Eye.SIDE
var region := 0
## The best run of this haul, and whether it drives along.
var best: Track
var ghostly := true
## Whether hard knocks shake the picture and the gamepad.
var shaking := true
## Whether there is music, on the road and by the signs.
var musical := true
## Opens a page outside the game; tests put something else here.
var browse: Callable = OS.shell_open
var _busy := false
## The part of the screen that is free of notches, as it was when everything was last put in its place.
var _clear := Rect2()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	saved.load(file)
	quality = clampi(saved.get_value("game", "quality", 1), 0, 2)
	view = saved.get_value("game", "camera", Eye.SIDE)
	ghostly = saved.get_value("game", "ghost", true)
	shaking = saved.get_value("game", "shaking", true)
	musical = saved.get_value("game", "music", true)
	AudioServer.set_bus_mute(0, saved.get_value("game", "muted", false))
	Keys.bind()
	var layer := CanvasLayer.new()
	add_child(layer)
	for c: Control in [hud, farewell, film, post, board, slip, prize, after, curtain]:
		layer.add_child(c)
	if fingers:
		_put_on_glass(layer)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	farewell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.color = Color(0.055, 0.065, 0.075)
	waiting.add_theme_font_override("font", Ink.bold)
	waiting.add_theme_font_size_override("font_size", 64)
	waiting.add_theme_color_override("font_color", Ink.CREAM)
	waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	waiting.offset_left = 90
	curtain.add_child(waiting)
	add_child(music)
	music.stream = load("res://sound/call.ogg")
	music.stream.loop = true
	music.volume_db = -11.0
	noise = Racket.new()
	add_child(noise)
	add_child(band)
	band.on = musical
	add_child(rumble)
	rumble.on = shaking
	_recover()
	lessons.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(lessons)
	lessons.begin(Hauls.ALL.any(func(h: Dictionary) -> bool: return _medal(h) > 0) or book.sum("delivered") > 0)
	lessons.learnt.connect(func(_key: String) -> void: saved.save(file))
	hud.lessons = lessons
	slip.stamped.connect(func() -> void: noise.hit("wood0", 0.9, 0.8))
	prize.landed.connect(func() -> void: noise.hit("clank1", 0.6, 1.25))
	farewell.pinned.connect(func() -> void: noise.hit("clank1", 0.22, 1.35))
	get_viewport().size_changed.connect(_fit)
	_fit()
	hud.hide()
	slip.hide()
	prize.hide()
	after.hide()
	post.hide()
	board.hide()
	var last: Variant = saved.get_value("game", "last", "")
	await _load(Hauls.index_of(FIRST_THREE[clampi(last, 0, 2)] if last is int else str(last)))
	_menu()


func _put_on_glass(layer: CanvasLayer) -> void:
	thumbs = Thumbs.new()
	layer.add_child(thumbs)
	layer.move_child(thumbs, curtain.get_index())
	thumbs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.thumbs = thumbs
	board.fingers = true
	thumbs.asked.connect(func(action: String) -> void:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		_unhandled_input(e))


func _process(_dt: float) -> void:
	if thumbs == null:
		return
	var mode := Thumbs.NONE
	if state in [READY, RUN] and not _busy:
		mode = Thumbs.DRIVE
	elif state in [REPLAY, HOME] and not _busy:
		mode = Thumbs.FILM
	thumbs.hints = hud.help()
	thumbs.offer(mode, best != null)
	rumble.hand = thumbs.used
	film.hand = hud.hand()
	board.by_hand = thumbs.used
	if haul:
		haul.eye.raised = _raised()
	# iOS may tell only after the start where the notch is.
	if Margins.of(get_viewport()) != _clear:
		_fit()


## On a phone the pedals lie where the road is, so all of it moves up.
func _raised() -> float:
	return 0.10 if thumbs and thumbs.used and Thumbs.phone(get_viewport().get_visible_rect().size) else 0.0


func _fit() -> void:
	var v := get_viewport()
	var window := Vector2(v.size)
	var share := sqrt(PIXELS[quality] * 1e6 / maxf(window.x * window.y, 1.0))
	v.scaling_3d_scale = clampf(share, 0.4, 1.0)
	var sharpen := Viewport.SCALING_3D_MODE_METALFX_SPATIAL if World.simple() else Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_mode = sharpen if share < 0.97 else Viewport.SCALING_3D_MODE_BILINEAR
	v.use_taa = not World.simple()
	v.msaa_3d = Viewport.MSAA_2X if World.simple() else Viewport.MSAA_DISABLED
	v.fsr_sharpness = 0.2
	var size := v.get_visible_rect().size
	var safe := Margins.of(v)
	_clear = safe
	hud.safe = safe
	film.safe = safe
	farewell.left = maxf(Farewell.LEFT, safe.position.x + 40)
	waiting.offset_left = maxf(90, safe.position.x + 40)
	post.position = Vector2(86, 74)
	slip.position = Vector2(size.x - Slip.PAPER.x - maxf(110, size.x - safe.end.x + 40), (size.y - Slip.PAPER.y) * 0.5 - 30)
	prize.position = Vector2(slip.position.x - Prize.CARD.x - 44, size.y - prize.size.y - 60)
	if thumbs:
		_enlarge(size, safe)
	else:
		board.hang(size.x - 80, 0.0, size.y)
	after.position = post.position


## Signs and paper as large as thumbs and small screens need them, and clear of the edges.
func _enlarge(size: Vector2, safe: Rect2) -> void:
	var phone := Thumbs.phone(size)
	post.position = Vector2(maxf(86, safe.position.x + 24), safe.position.y + (30 if phone else 60))
	post.scale = Vector2.ONE * (1.45 if phone else 1.2)
	_make_room()
	var room := Vector2(safe.end.x - 24.0 - post.position.x - (post.wide() + 24.0) * post.scale.x, safe.size.y - 36.0)
	var big := minf(1.25 if phone else 1.2, room.x / board.size.x)
	# The licenses move inside their sheet, so all of it has to be on the screen.
	board.scale = Vector2.ONE * (minf(big, room.y / board.size.y) if board.reading else big)
	board.hang(safe.end.x - 24.0, safe.position.y + 18.0, safe.end.y - 18.0)


## The signs after a haul are as large as the others, unless paper lies beside them: the delivery note,
## and between the two the cards with new badges.
func _make_room() -> void:
	if thumbs == null:
		return
	var room := INF
	if prize.visible:
		room = prize.position.x
	elif slip.visible:
		room = slip.position.x
	after.scale = Vector2.ONE * minf(post.scale.x, (room - 30.0 - post.position.x) / 400.0)


## Builds a haul behind the curtain, which names it only when the player picked it.
func _load(index: int, words := "Loading…") -> void:
	_busy = true
	waiting.text = words
	curtain.modulate.a = 1.0
	curtain.show()
	for i in 3:
		await get_tree().process_frame
	if haul:
		lessons.follow(null)
		haul.queue_free()
		noise.haul = null
		band.haul = null
		await get_tree().process_frame
	haul = Haul.new()
	haul.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(haul)
	if index == HOMEWARD:
		haul.build_from(Hauls.HOME, quality)
	else:
		haul.build(index, quality)
		haul.ended.connect(_on_ended)
	haul.replay.heard.connect(noise.hit)
	haul.eye.steady = not shaking
	haul.eye.generous = thumbs != null
	haul.eye.raised = _raised()
	best = Track.read(_run_file(), Hauls.mark(haul.info))
	hud.watch(haul)
	_rewire()
	if index != HOMEWARD:
		saved.set_value("game", "last", Hauls.ALL[index].name)
		region = index / Hauls.PER_REGION
	for i in 4:
		await get_tree().process_frame
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 0.7)
	fade.tween_callback(curtain.hide)
	_busy = false


## Best runs live beside the file with the medals.
func _run_file() -> String:
	return "%s_runs/%s.run" % [file.get_basename(), str(haul.info.name).to_snake_case()]


func _sign(title: String, note: String, side: String, wide: float, act: Callable) -> Sign:
	var s := Sign.make(title, note, side, wide)
	s.pressed.connect(func() -> void:
		if not _busy:
			noise.hit("click", 0.7)
			act.call())
	s.focus_entered.connect(func() -> void: noise.hit("click", 0.25, 1.35))
	if note == "":
		s.paint = Color(0.93, 0.925, 0.90)
		if thumbs:
			s.custom_minimum_size.y = THUMB
			s.size.y = THUMB
	return s


func _menu() -> void:
	state = MENU
	get_tree().paused = false
	hud.hide()
	slip.hide()
	prize.hide()
	after.hide()
	board.hide()
	_book()
	haul.reset()
	_rewire()
	haul.eye.mode = Eye.SHOW
	haul.eye.snap()
	_call()
	region = haul.index / Hauls.PER_REGION
	_hang(1 + haul.index % Hauls.PER_REGION)


## Hangs up the signs of one region, with the focus on the given one.
func _hang(chosen: int) -> void:
	var signs: Array[Sign] = []
	var top := _sign(Hauls.REGIONS[region], "", "%d of %d" % [region + 1, Hauls.REGIONS.size()], 500, func() -> void: _turn((post.get_child(0) as Sign).way(), 0))
	signs.append(top)
	for i in range(region * Hauls.PER_REGION, (region + 1) * Hauls.PER_REGION):
		var h: Dictionary = Hauls.ALL[i]
		var s := _sign(h.name, h.place, "%d m" % int(RouteProfile.of(h).length), 500, _go.bind(i))
		s.medal = _medal(h)
		s.grade = GRADES[region]
		top.dots.append(s.medal)
		signs.append(s)
	for i in signs.size():
		signs[i].turned.connect(_turn.bind(i))
	# Side by side there is room for large ones.
	var wide := 290.0 if thumbs == null else (500.0 - Post.GAP * 2.0) / 3.0
	for way: Array in [["Logbook", _logbook], ["Settings", _settings], ["About", _about]]:
		signs.append(_sign(way[0], "", "", wide, way[1]))
		signs[-1].beside = thumbs != null and way[0] != "Logbook"
	# Apps on a phone are left, not quit.
	if thumbs == null:
		signs.append(_sign("Quit", "", "", 290, func() -> void: get_tree().quit()))
	post.fill("Runaway Rind", signs)
	post.show()
	signs[chosen].grab_focus()


## Shows the region before or after this one.
func _turn(way: int, chosen: int) -> void:
	if _busy:
		return
	noise.hit("click", 0.5, 1.15)
	region = posmod(region + way, Hauls.REGIONS.size())
	_hang(chosen)


func _settings(chosen := 0) -> void:
	var signs: Array[Sign] = [
		_sign("Picture: " + QUALITIES[quality], "", "", 400, _change_quality),
		_sign("Sound: " + _word(not AudioServer.is_bus_mute(0)), "", "", 400, _change_sound),
		_sign("Music: " + _word(musical), "", "", 400, _change_music),
		_sign("Shaking: " + _word(shaking), "", "", 400, _change_shaking),
		_sign("Tips: " + _word(lessons.active()), "", "", 400, _change_tips),
		_sign("Back", "", "", 290, _menu),
	]
	post.fill("Settings", signs)
	post.show()
	signs[chosen].grab_focus()


## What all hauls together came to, on a sheet of paper beside the signs.
func _logbook() -> void:
	# Medals from before there were any badges may be worth one.
	if badges.award():
		saved.save(file)
	var signs: Array[Sign] = [
		_sign("Badges", "", "%d of %d" % [badges.count(), Badges.ALL.size()], 290, _pins),
		_sign("Back", "", "", 290, _menu),
	]
	if _medal(Hauls.ALL[-1]) > 0:
		signs.insert(1, _sign(Hauls.HOME.name, "", "", 290, _go_home))
	post.fill("Logbook", signs)
	board.open(book)
	_fit()
	signs[0].grab_focus()


func _pins() -> void:
	var signs: Array[Sign] = [_sign("Back", "", "", 290, _logbook)]
	post.fill("Badges", signs)
	board.pin_up(badges)
	_fit()
	signs[0].grab_focus()


func _medal(info: Dictionary) -> int:
	return saved.get_value(info.name, "medal", 0)


## What follows the last haul: the truck rolls home, and everything passes by once more.
func _go_home() -> void:
	var back := haul.index
	state = HOME
	music.stop()
	for c: Control in [hud, post, board, slip, prize, after]:
		c.hide()
	await _load(HOMEWARD, Hauls.HOME.name)
	farewell.open(book, badges, Array(Hauls.ALL.map(_medal), TYPE_INT, "", null))
	film.roll("", hud.hand())
	homeward = Homeward.new(haul, farewell, musical)
	add_child(homeward)
	await homeward.done
	homeward.queue_free()
	homeward = null
	await _load(back)
	farewell.hide()
	film.hide()
	_menu()


## Writes this run into the logbook, once: when it ends, or when the driver gives it up.
func _book() -> void:
	if haul == null or haul.time == 0.0 or haul.booked:
		return
	haul.booked = true
	_enter(haul.account())


func _enter(run: Dictionary) -> void:
	if saved.has_section_key("game", "open"):
		saved.erase_section_key("game", "open")
	book.add(run)
	_fresh.append_array(badges.award(run))
	saved.save(file)


## A phone may end an app that nobody looks at, without a word. So the run is written down when the app is
## left, and only gets into the logbook at the next start if it never went on.
func _put_aside() -> void:
	if haul == null or haul.time == 0.0 or haul.booked or state not in [READY, RUN, PAUSED]:
		return
	saved.set_value("game", "open", haul.account())
	saved.save(file)


func _recover() -> void:
	if saved.has_section_key("game", "open"):
		_enter(saved.get_value("game", "open"))


func _notification(what: int) -> void:
	# On a desktop the game goes on behind other windows.
	if thumbs == null or what not in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		return
	thumbs.let_go()
	if state in [READY, RUN] and not _busy:
		_pause()
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_put_aside()


## Closing the window in the middle of a haul is giving it up too.
func _exit_tree() -> void:
	_book()


## What the game is and who made what, on a sheet of paper beside the signs.
func _about(chosen := 0) -> void:
	var signs: Array[Sign] = [
		_sign("The game's page", Board.PAGE.trim_prefix("https://"), "", 416, func() -> void: browse.call(Board.PAGE)),
		_sign("Privacy policy", Board.PRIVACY.trim_prefix("https://"), "", 416, func() -> void: browse.call(Board.PRIVACY)),
		_sign("Licenses", "", "", 290, _licenses),
		_sign("Back", "", "", 290, _menu),
	]
	post.fill("About", signs)
	post.show()
	board.tell()
	_fit()
	signs[chosen].grab_focus()


func _licenses() -> void:
	var signs: Array[Sign] = [_sign("Back", "", "", 290, _about.bind(2))]
	post.fill("Licenses", signs)
	board.read_licenses()
	_fit()
	signs[0].grab_focus()


static func _word(on: bool) -> String:
	return "on" if on else "off"


## The horn that calls between the hauls.
func _call() -> void:
	if musical and not music.playing:
		music.play()
	elif not musical:
		music.stop()


func _change_music() -> void:
	musical = not musical
	band.on = musical
	_call()
	_store("music", musical)
	_retitle("Music", _word(musical))


func _change_shaking() -> void:
	shaking = not shaking
	rumble.on = shaking
	haul.eye.steady = not shaking
	haul.eye.thump(0.7)
	_store("shaking", shaking)
	_retitle("Shaking", _word(shaking))


## Tips for a new driver, from the beginning or never again.
func _change_tips() -> void:
	lessons.want(not lessons.active())
	saved.save(file)
	_retitle("Tips", _word(lessons.active()))


func _change_quality() -> void:
	quality = (quality + 1) % 3
	_store("quality", quality)
	_fit()
	post.hide()
	await _load(haul.index)
	_menu()
	_settings()


func _change_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_store("muted", AudioServer.is_bus_mute(0))
	_retitle("Sound", _word(not AudioServer.is_bus_mute(0)))


## Writes the new choice on the sign, wherever it hangs.
func _retitle(what: String, choice: String) -> void:
	for c in post.get_children() + after.get_children():
		if c is Sign and c.title.begins_with(what + ":"):
			c.title = what + ": " + choice
			c.queue_redraw()


func _store(key: String, value: Variant) -> void:
	saved.set_value("game", key, value)
	saved.save(file)


func _go(index: int) -> void:
	post.hide()
	if index != haul.index:
		await _load(index, Hauls.ALL[index].name)
	_line_up(false)


## Puts the truck at the start; the clock waits for the first touch of the pedal.
func _line_up(again: bool) -> void:
	get_tree().paused = false
	state = READY
	music.stop()
	slip.hide()
	prize.hide()
	after.hide()
	post.hide()
	if again:
		haul.eye.mode = view
	_book()
	haul.reset()
	_rewire()
	haul.eye.mode = view
	haul.race(best if ghostly else null)
	hud.watch(haul)
	hud.best = best
	# One thing at a time.
	hud.hints = 0.0 if lessons.active() else 1.0
	hud.show()


## A reset makes a new truck and load, so the sounds have to listen to those.
func _rewire() -> void:
	noise.follow(haul)
	# The way home has a tune of its own.
	if state != HOME:
		band.follow(haul)
	lessons.follow(haul if state != HOME else null)
	rumble.follow(haul)


func _on_ended(delivered: bool, why: String) -> void:
	state = DONE
	var info := haul.info
	var medal := haul.cargo.manifest.medal(haul.time, info.par) if delivered else 0
	var score := haul.cargo.manifest.score(haul.time, info.par) if delivered else 0
	var mark := Hauls.mark(info)
	# What an older version of this road or load paid says nothing about this one.
	var before: int = saved.get_value(info.name, "score", 0) if saved.get_value(info.name, "mark", mark) == mark else 0
	var record: bool = delivered and score > before
	if record:
		saved.set_value(info.name, "score", score)
		saved.set_value(info.name, "mark", mark)
	if delivered and haul.track.whole and haul.track.beats(best):
		record = record or (best != null and score == before)
		best = haul.track
		var failed := best.write(_run_file(), mark)
		if failed != OK:
			push_warning("The best run could not be saved: " + error_string(failed))
	if medal > int(saved.get_value(info.name, "medal", 0)):
		saved.set_value(info.name, "medal", medal)
	saved.save(file)
	_book()
	noise.hit("delivered" if medal > 0 else "lost", 0.75)
	await get_tree().create_timer(1.1 if delivered else 1.6).timeout
	if state != DONE:
		return
	if haul.worth():
		await _show_again()
		if state != DONE:
			return
	hud.hide()
	haul.eye.mode = Eye.END
	slip.show_note(haul, delivered, why, record)
	prize.give(_fresh)
	_fresh = []
	_fit()
	var signs: Array[Sign] = []
	if delivered and medal > 0 and haul.index + 1 == Hauls.ALL.size():
		signs.append(_sign(Hauls.HOME.name, Hauls.HOME.place, "", 400, _go_home))
	elif delivered and medal > 0:
		var next := haul.index + 1
		var name_: String = Hauls.ALL[next].name
		if next % Hauls.PER_REGION == 0:
			name_ += ", " + Hauls.REGIONS[next / Hauls.PER_REGION]
		signs.append(_sign("Next haul", name_, "", 400, _go.bind(next)))
	signs.append(_sign("Haul it again", haul.info.name, "", 400, _line_up.bind(true)))
	if not haul.moment().is_empty():
		signs.append(_sign("Watch it again", "", "", 290, _watch))
	signs.append(_sign("All hauls", "", "", 290, _menu))
	after.fill("Delivered" if delivered else "Lost", signs)
	after.show()
	signs[0].grab_focus()


## The film of what went wrong. Whoever starts again meanwhile is no longer in the state DONE.
func _show_again() -> void:
	var moment := haul.moment()
	var crash: bool = haul.why != "" and haul.cargo.manifest.aboard() > 0
	state = REPLAY
	hud.hide()
	film.roll(haul.why if crash else haul.cargo.manifest.tell(moment.items.size(), haul.cargo.manifest.total) + " lost here", hud.hand())
	haul.replay.roll(moment)
	await haul.replay.done
	film.close()
	if state == REPLAY:
		state = DONE
		haul.eye.mode = Eye.END
		haul.eye.snap()


func _watch() -> void:
	var from := get_viewport().gui_get_focus_owner()
	slip.hide()
	prize.hide()
	after.hide()
	await _show_again()
	if state == DONE:
		slip.show()
		prize.visible = not prize.keys.is_empty()
		_make_room()
		after.show()
		if from:
			from.grab_focus()


func _pause() -> void:
	if state == PAUSED:
		get_tree().paused = false
		hud.queue_redraw()
		state = RUN if haul.running else READY
		after.hide()
		hud.show()
		return
	state = PAUSED
	get_tree().paused = true
	if thumbs:
		thumbs.let_go()
	hud.queue_redraw()
	var signs: Array[Sign] = [
		_sign("Carry on", haul.info.name, "", 400, _pause),
		_sign("Start again", "", "", 290, _line_up.bind(true)),
		_sign("Sound: " + _word(not AudioServer.is_bus_mute(0)), "", "", 290, _change_sound),
		_sign("All hauls", "", "", 290, _menu),
	]
	after.fill("Paused", signs)
	_make_room()
	after.show()
	signs[0].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or haul == null:
		return
	if event.is_action_pressed("full"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("mute"):
		_change_sound()
	elif event.is_action_pressed("back"):
		if state in [READY, RUN, PAUSED]:
			_pause()
		elif state == REPLAY:
			haul.replay.stop()
		elif state == HOME:
			homeward.stop()
		elif state == MENU and post.heading == "Licenses":
			_about(2)
		elif state == MENU and post.heading == "Badges":
			_logbook()
		elif state == DONE or (state == MENU and post.heading in ["Logbook", "Settings", "About"]):
			_menu()
	elif event.is_action_pressed("ui_accept") and state == REPLAY:
		haul.replay.stop()
	elif event.is_action_pressed("ui_accept") and state == HOME:
		homeward.stop()
	elif event.is_action_pressed("again") and state in [READY, RUN, DONE, REPLAY]:
		_line_up(true)
	elif event.is_action_pressed("camera") and state in [READY, RUN]:
		view = Eye.CHASE if view == Eye.SIDE else Eye.SIDE
		haul.eye.mode = view
		_store("camera", view)
	elif event.is_action_pressed("horn") and state in [READY, RUN]:
		haul.honk()
	elif event.is_action_pressed("ghost") and state in [READY, RUN] and best:
		ghostly = not ghostly
		haul.race(best if ghostly else null)
		_store("ghost", ghostly)


func _physics_process(dt: float) -> void:
	if haul == null or _busy or state not in [READY, RUN]:
		return
	var pedal := Input.get_action_strength("drive") - Input.get_action_strength("brake")
	if state == READY and pedal > 0.1:
		state = RUN
		haul.start()
	if state == RUN:
		hud.hints = maxf(hud.hints - dt * 0.35, 0.0)
	haul.steer(pedal, Input.get_action_strength("lean_back") - Input.get_action_strength("lean_front"))
