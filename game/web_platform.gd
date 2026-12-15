extends RefCounted

signal mouse_released
signal microphone_ready
signal microphone_failed
signal focus_lost
signal focus_gained
signal ad_started
signal ad_finished

var callback: JavaScriptObject
var bridge: JavaScriptObject

func _init() -> void:
	callback = JavaScriptBridge.create_callback(_on_event)
	JavaScriptBridge.eval("""
	window.sixfoldPlatform = {
		callback: null,
		request: 0,
		wasLocked: false,
		async requestMicrophone() {
			const request = ++this.request;
			try {
				const stream = await navigator.mediaDevices.getUserMedia({audio: true});
				stream.getTracks().forEach(track => track.stop());
				if (request === this.request) this.callback('microphone_ready');
			} catch (error) {
				if (request === this.request) this.callback('microphone_failed');
			}
		},
		cancelMicrophone() { this.request++; }
	};
	document.addEventListener('pointerlockchange', () => {
		const bridge = window.sixfoldPlatform;
		const locked = document.pointerLockElement === document.getElementById('canvas');
		if (bridge.wasLocked && !locked) bridge.callback('mouse_released');
		bridge.wasLocked = locked;
	});
	window.addEventListener('blur', () => window.sixfoldPlatform.callback('focus_lost'));
	window.addEventListener('focus', () => {
		if (!document.hidden) window.sixfoldPlatform.callback('focus_gained');
	});
	document.addEventListener('visibilitychange', () => {
		window.sixfoldPlatform.callback(document.hidden ? 'focus_lost' : 'focus_gained');
	});
	""", true)
	bridge = JavaScriptBridge.get_interface("sixfoldPlatform")
	bridge.callback = callback

func request_microphone() -> void:
	bridge.requestMicrophone()

func cancel_microphone() -> void:
	bridge.cancelMicrophone()

func request_interstitial(placement: String) -> void:
	var sdk: JavaScriptObject=JavaScriptBridge.get_interface("sixfoldY8")
	if sdk!=null: sdk.requestInterstitial(placement)

func mark_ready() -> void:
	JavaScriptBridge.eval("window.sixfoldGameReady = true; window.dispatchEvent(new Event('sixfold.ready'));", true)

func _on_event(arguments: Array) -> void:
	match str(arguments[0]):
		"mouse_released": mouse_released.emit()
		"microphone_ready": microphone_ready.emit()
		"microphone_failed": microphone_failed.emit()
		"focus_lost": focus_lost.emit()
		"focus_gained": focus_gained.emit()
		"ad_started": ad_started.emit()
		"ad_finished": ad_finished.emit()
