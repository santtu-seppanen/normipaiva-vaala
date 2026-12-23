extends "res://scripts/tynnyri_loyly_game.gd"
## Neittävän Openin iltasauna Keskimmäisen tynnyrisaunassa (rikos/porukka_open.gd): sama huone, istujat ja asu (alasti) kuin
## löylykisassa, mutta kukaan ei kisaa. Repliikit etenevät itsestään tai E:llä, Kalle heittää löylyt pokaalin vedestä, ja lopuksi hiljaisuus.
## vuorot = [[istuja 0–3, teksti], ...]; "loyly" istujana = löylynheitto.

const Mallit := preload("res://scripts/golf_mallit.gd")

var vuorot: Array = []
var _i := -1
var _odotus := 1.2
var _hiljaa := 0.0


func _ready() -> void:
	super()
	_phase = "ilta"
	_story = ""
	_bubbles = ["", "", "", ""]
	_bubble_t = [0.0, 0.0, 0.0, 0.0]


func _build() -> void:
	super()
	var p := Mallit.pokaali()  # alalauteella Kallen vieressä oven puolella
	_room.add_child(p)
	p.position = Vector3(0.60, 1.1, 0.12)
	p.rotation.y = -2.2
	_set_layers(p)


func _process(delta: float) -> void:
	super(delta)
	if _phase != "ilta":
		return
	_odotus -= delta
	if _i >= vuorot.size():
		_hiljaa += delta
		if _hiljaa > 2.6 or _pressed():
			_finish({"luovutti": false})
		return
	if _odotus <= 0.0 or (_i >= 0 and _pressed()):
		_seuraava()


func _seuraava() -> void:
	_i += 1
	for s in 4:
		_bubbles[s] = ""
	if _i >= vuorot.size():
		return
	var v: Array = vuorot[_i]
	if v[0] is String:
		_throw_anim = 0.0
		_odotus = 2.6
		_heat += 1
		get_tree().create_timer(0.75).timeout.connect(func() -> void:
			if is_instance_valid(_steam):
				_steam.restart()
				Sfx.play("loyly", -5.0))
		return
	_say(int(v[0]), v[1])
	_odotus = maxf(2.4, 1.0 + String(v[1]).length() * 0.055)
	_bubble_t[int(v[0])] = _odotus + 0.3


func _finish(r: Dictionary) -> void:
	r["luovutti"] = false
	super(r)


func _update_keys() -> void:
	_keys.set_text("%s jatka   %s ulos vilvoittelemaan" % [Settings.cap("interact"), Settings.cap("mount")])


func _draw_ui() -> void:
	for s in 4:
		Room.bubble(_ui, _cam, _chars[s], _bubbles[s], 64.0, 170.0)
