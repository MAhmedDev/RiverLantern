class_name TabGuard
## Browser version: keeps a key pressed by mistake from closing the match along with its tab. Does nothing anywhere else.
##
## A page may not refuse Ctrl + W, Ctrl + T or Ctrl + N in an ordinary window. So from Play until the menu is back:
## - the game fills the screen, where Chrome and Edge hand it these keys (holding Esc always leads out; Alt + Tab is left alone),
## - anywhere else (left full screen, Firefox, Safari) the browser asks first, unless the pointer is up at its own buttons: a click there closes at once,
## - Shift learns abilities as well as Ctrl, so that nobody has to press Ctrl + W.
static var web := OS.has_feature("web")
static var learn := "Shift" if web else "Ctrl"      # what the texts tell the player to hold

const PAGE := """
window.tabGuard = window.tabGuard || (() => {
	let on = false, mine = false, held = false, outside = false;
	const keys = ['Escape'];
	for (const c of 'ABCDEFGHIJKLMNOPQRSTUVWXYZ') keys.push('Key' + c);
	for (let i = 0; i < 10; i++) keys.push('Digit' + i);
	for (let i = 1; i < 13; i++) keys.push('F' + i);
	const canvas = () => document.querySelector('canvas');
	const lockable = () => !!(navigator.keyboard && navigator.keyboard.lock);
	const lock = () => { if (on && document.fullscreenElement && lockable()) navigator.keyboard.lock(keys).catch(() => {}); };
	const fill = () => canvas().requestFullscreen().then(() => { canvas().focus(); return true; }, () => false);
	const see = e => { held = e.ctrlKey || e.metaKey || e.altKey; };
	const key = e => { see(e); if (on) { e.preventDefault(); if (document.activeElement !== canvas()) canvas().focus(); } };
	const mouse = e => { see(e); outside = false; if (on && (e.button === 3 || e.button === 4)) e.preventDefault(); };
	addEventListener('keydown', key, true);
	addEventListener('keyup', key, true);
	for (const n of ['mousemove', 'mousedown', 'mouseup', 'auxclick']) addEventListener(n, mouse, true);
	document.documentElement.addEventListener('mouseleave', () => { outside = true; });
	addEventListener('blur', () => { held = false; });
	document.addEventListener('fullscreenchange', () => { if (document.fullscreenElement) lock(); else mine = false; });
	addEventListener('beforeunload', e => { if (on && (held || !outside)) { e.preventDefault(); e.returnValue = ''; } });
	return {
		hold(full) {
			on = true;
			if (document.fullscreenElement) lock();
			else if (full && lockable()) fill().then(ok => { if (ok) { if (on) mine = true; else document.exitFullscreen(); } });
		},
		release() {
			on = false;
			if (lockable()) navigator.keyboard.unlock();
			if (mine && document.fullscreenElement) document.exitFullscreen();
			mine = false;
		},
		toggle() { if (document.fullscreenElement) document.exitFullscreen(); else fill(); },
		get state() { return { on, mine, held, outside, full: !!document.fullscreenElement, lockable: lockable() }; }
	};
})();
"""

static func _do(what: String) -> void:
	if web:
		JavaScriptBridge.eval(PAGE + "window.tabGuard." + what + ";", true)

## A match begins. `full`: the player has just clicked, so the browser allows full screen.
static func hold(full: bool) -> void:
	_do("hold(%s)" % full)

## Back at the menu: the tab closes like any other.
static func release() -> void:
	_do("release()")

static func toggle_fullscreen() -> void:
	_do("toggle()")
