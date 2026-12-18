extends Node
## Progression du joueur (chargée automatiquement : « Progress » dans project.godot).
##
## - Toujours gardée sur l'appareil (fichier user://progression.json).
## - Dans la version web, passe aussi par le « Compte ManiGames » (compte.js) :
##   sans compte, elle reste dans le navigateur ; avec un compte, elle est
##   sauvegardée en ligne et se retrouve sur tous les appareils.

const FILE := "user://progression.json"

var data := {
	"nuits_jouees": 0,
	"nuits_gagnees": 0,
	"bateaux_sauves": 0,   # total, toutes nuits confondues
	"record": 0,           # meilleur nombre de bateaux sauvés en une nuit
}

## Connecté à un compte ManiGames (version web) ; mis à jour chaque seconde
var logged_in := false

var _web := OS.has_feature("web")
var _rev := -1
var _poll := 0.0


func _ready() -> void:
	_load_file()


func _process(delta: float) -> void:
	if not _web:
		return
	# Le compte peut changer la sauvegarde (connexion, autre appareil) : on regarde chaque seconde.
	_poll += delta
	if _poll < 1.0:
		return
	_poll = 0.0
	logged_in = bool(JavaScriptBridge.eval("!!(window.ManiGames && ManiGames.account)", true))
	var rev = JavaScriptBridge.eval("window.ManiGames ? ManiGames.rev : -1", true)
	if rev == null or int(rev) == _rev or int(rev) < 0:
		return
	_rev = int(rev)
	var raw = JavaScriptBridge.eval("JSON.stringify(ManiGames.load())", true)
	var parsed = JSON.parse_string(str(raw)) if raw != null else null
	if parsed is Dictionary:
		_apply(parsed)
		_save_file()
	else:
		# Première visite avec le compte : on lui confie ce que l'appareil avait déjà.
		_push_web()


## À appeler à la fin d'une nuit.
func record_night(saved: int, won: bool) -> void:
	data.nuits_jouees += 1
	if won:
		data.nuits_gagnees += 1
	data.bateaux_sauves += saved
	data.record = maxi(int(data.record), saved)
	_save_file()
	_push_web()


func _apply(d: Dictionary) -> void:
	for k in data.keys():
		if d.has(k):
			data[k] = int(d[k])


func _push_web() -> void:
	if _web:
		JavaScriptBridge.eval("window.ManiGames && ManiGames.save(%s)" % JSON.stringify(data), true)


func _load_file() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if parsed is Dictionary:
		_apply(parsed)


func _save_file() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
