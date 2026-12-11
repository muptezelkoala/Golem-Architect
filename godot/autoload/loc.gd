extends Node
## Loc autoload: language (R23). English is the main language, Turkish second; every visible text goes through tr("key").
## Strings: res://data/loc/strings.csv (keys + en + tr), imported as translations (project setting).

const LANGS: PackedStringArray = ["en", "tr"]


func _ready() -> void:
	set_lang("en")


func set_lang(code: String) -> void:
	TranslationServer.set_locale(code if code in LANGS else "en")


func lang() -> String:
	return TranslationServer.get_locale().substr(0, 2)
