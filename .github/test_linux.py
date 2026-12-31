"""Run against the extracted release under xvfb-run, never on a user's display."""

import time
from unittest.mock import patch

from PIL import Image
from Xlib import X, display
from Xlib.ext import xtest

import CtrlWheel as cw

with Image.open(cw.ROOT / "assets" / "ctrlwheel.png") as icon:
    icon.verify()
with patch.object(cw.App, "tray"):
    app = cw.App()

client = display.Display()
window = client.screen().root.create_window(0, 0, 640, 480, 0, X.CopyFromParent,
                                            event_mask=X.KeyPressMask)
window.map()
window.set_input_focus(X.RevertToParent, X.CurrentTime)
client.sync()


def send(code, kind):
    xtest.fake_input(client, kind, code)
    client.sync()


def pump(seconds):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        app.tk.update()
        time.sleep(0.005)


cw.clip_set("one\ntwo")
send(app.ctrl_code, X.KeyPress)
send(app.v_code, X.KeyPress)
pump(0.10)
assert app.pending and not app.open
send(app.v_code, X.KeyRelease)
send(app.ctrl_code, X.KeyRelease)
pump(0.20)
events = [client.next_event() for _ in range(client.pending_events())]
assert sum(e.type == X.KeyPress and e.detail == app.v_code for e in events) == 1
assert not app.pending and not app.open

send(app.ctrl_code, X.KeyPress)
send(app.v_code, X.KeyPress)
pump(0.55)
assert app.open and app.wheel.win.winfo_ismapped()
assert ("list", "As a list", "• one\n• two") in app.sections
send(app.esc, X.KeyPress)
send(app.esc, X.KeyRelease)
pump(0.10)
assert not app.open
send(app.v_code, X.KeyRelease)
send(app.ctrl_code, X.KeyRelease)
app.tk.destroy()
client.close()
app.display.close()
