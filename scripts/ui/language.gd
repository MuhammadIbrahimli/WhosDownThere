extends Button


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load("user://language.cfg") == OK:
		var locale: String = config.get_value("ui", "locale", "ru")
		if locale in ["ru", "en"]:
			TranslationServer.set_locale(locale)
	pressed.connect(_switch_language)


func _switch_language() -> void:
	var locale := "en" if TranslationServer.get_locale().begins_with("ru") else "ru"
	TranslationServer.set_locale(locale)
	var config := ConfigFile.new()
	config.set_value("ui", "locale", locale)
	config.save("user://language.cfg")
	release_focus()
