import math
import random
import sys
import tkinter as tk

_KEY = "#ff00fe"


class SnowOverlay:
    def __init__(self, master):
        self.master = master
        self.win = None
        self.canvas = None
        self.items = []
        self.flakes = []
        self._job = None
        self._w = 0
        self._h = 0
        self.active = False

    def start(self):
        if self.active or sys.platform != "win32":
            return
        try:
            win = tk.Toplevel(self.master)
            win.overrideredirect(True)
            win.attributes("-topmost", True)
            win.attributes("-transparentcolor", _KEY)
            win.configure(bg=_KEY)
            canvas = tk.Canvas(win, bg=_KEY, highlightthickness=0, bd=0)
            canvas.pack(fill="both", expand=True)
            self.win = win
            self.canvas = canvas
            self.active = True
            win.update_idletasks()
            self._click_through()
            self.master.bind("<Configure>", self._on_configure, add="+")
            self.master.bind("<Unmap>", lambda e: self._hide(), add="+")
            self.master.bind("<Map>", lambda e: self._show(), add="+")
            self.master.bind("<Activate>", lambda e: self._show(), add="+")
            self.master.bind("<Deactivate>", lambda e: self._hide(), add="+")
            self._reposition()
            self._animate()
        except Exception:
            self.stop()

    def _click_through(self):
        try:
            import ctypes

            hwnd = self.win.winfo_id()
            gwl_exstyle = -20
            ws_ex_layered = 0x00080000
            ws_ex_transparent = 0x00000020
            user32 = ctypes.windll.user32
            style = user32.GetWindowLongW(hwnd, gwl_exstyle)
            user32.SetWindowLongW(hwnd, gwl_exstyle, style | ws_ex_layered | ws_ex_transparent)
        except Exception:
            pass

    def _hide(self):
        if self.win is not None:
            try:
                self.win.withdraw()
            except Exception:
                pass

    def _show(self):
        if self.active and self.win is not None:
            try:
                self.win.deiconify()
                self.win.lift()
                self._reposition()
            except Exception:
                pass

    def _on_configure(self, event=None):
        self._reposition()

    def _reposition(self):
        if not self.active or self.win is None:
            return
        try:
            master = self.master
            if master.state() in ("iconic", "withdrawn"):
                self.win.withdraw()
                return
            x, y = master.winfo_rootx(), master.winfo_rooty()
            w, h = master.winfo_width(), master.winfo_height()
            if w < 20 or h < 20:
                return
            self.win.geometry(f"{w}x{h}+{x}+{y}")
            if (w, h) != (self._w, self._h):
                self._w, self._h = w, h
                self._build_flakes()
        except Exception:
            pass

    def _build_flakes(self):
        if self.canvas is None:
            return
        self.canvas.delete("all")
        self.flakes = []
        self.items = []
        count = max(30, self._w // 20)
        for _ in range(count):
            x = random.uniform(0, self._w)
            y = random.uniform(0, self._h)
            r = random.uniform(1.3, 3.4)
            self.flakes.append([x, y, r, random.uniform(0.7, 2.0),
                                random.uniform(-0.5, 0.5), random.uniform(0, 6.28)])
            self.items.append(self.canvas.create_oval(x - r, y - r, x + r, y + r,
                                                      fill="#ffffff", outline=""))

    def _animate(self):
        if not self.active or self.canvas is None:
            return
        try:
            w, h = self._w, self._h
            for i, flake in enumerate(self.flakes):
                flake[5] += 0.02
                flake[1] += flake[3]
                flake[0] += flake[4] + 0.5 * math.sin(flake[5])
                if flake[1] > h + 5:
                    flake[1] = -5
                    flake[0] = random.uniform(0, w)
                if flake[0] < -5:
                    flake[0] = w + 5
                elif flake[0] > w + 5:
                    flake[0] = -5
                r = flake[2]
                self.canvas.coords(self.items[i], flake[0] - r, flake[1] - r,
                                   flake[0] + r, flake[1] + r)
            self._job = self.master.after(45, self._animate)
        except Exception:
            self.stop()

    def stop(self):
        self.active = False
        if self._job is not None:
            try:
                self.master.after_cancel(self._job)
            except Exception:
                pass
            self._job = None
        if self.win is not None:
            try:
                self.win.destroy()
            except Exception:
                pass
        self.win = None
        self.canvas = None
        self.flakes = []
        self.items = []
