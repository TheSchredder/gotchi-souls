extends Node
## Benachrichtigungen (Autoload "Notifier").
##
## Im Browser: zeigt eine System-Benachrichtigung, wenn das Spiel im Hintergrund
## offen ist und der Spieler es erlaubt hat. Ist der Tab ganz zu, geht das im
## Browser nicht. Echte Push-Nachrichten (auch wenn das Spiel zu ist) kommen mit
## der Android-App: Dort plant man lokale Benachrichtigungen, z.B. für den Boss um 21 Uhr.

var enabled := true


func is_supported() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("typeof Notification !== 'undefined'", true))


func permission() -> String:
	if not is_supported():
		return "unsupported"
	return str(JavaScriptBridge.eval("Notification.permission", true))


## Muss durch einen Knopfdruck ausgelöst werden (Browser-Regel).
func request_permission() -> void:
	if is_supported():
		JavaScriptBridge.eval("Notification.requestPermission()", true)


func notify(title: String, text: String, important := false) -> void:
	if not enabled or not is_supported():
		return
	if permission() != "granted":
		return
	# Nur benachrichtigen, wenn der Spieler gerade nicht hinschaut
	if not bool(JavaScriptBridge.eval("document.hidden", true)):
		return
	var tag := "'boss'" if important else "undefined"
	var js := "new Notification(%s, {body: %s, icon: 'index.icon.png', tag: %s, requireInteraction: %s})" % [
		JSON.stringify(title), JSON.stringify(text), tag, "true" if important else "false"]
	JavaScriptBridge.eval(js, true)
