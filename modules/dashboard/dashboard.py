import math
import random
import threading
import tkinter as tk
from datetime import datetime, timezone

import customtkinter as ctk

from app.core import festive, settings
from app.core.currency import currency
from app.core.i18n import t
from app.ui.theme import COLORS, font
from app.ui.widgets import SectionTitle, StatCard
from app.utils.format import SOL_UNITS, format_btcz, format_hashrate
from app.utils.mining_calc import profitability
from modules.base_module import BaseModule
from modules.mining_tracker.tracker import load_addresses

SHORTCUTS = [("tracker", "⛏️", "nav.tracker"), ("profitability", "💰", "nav.profitability"),
             ("pools", "🌊", "nav.pools"), ("network", "🌐", "nav.network")]


class DashboardModule(BaseModule):
    key = "dashboard"
    name_key = "nav.dashboard"
    icon = "📊"

    def build(self):
        self.grid_columnconfigure(0, weight=1)
        self.grid_rowconfigure(2, weight=1)
        self._fest_job = None

        header = ctk.CTkFrame(self, fg_color="transparent")
        header.grid(row=0, column=0, padx=24, pady=(18, 4), sticky="ew")
        header.grid_columnconfigure(0, weight=1)
        header.grid_columnconfigure(2, weight=1)
        ctk.CTkLabel(header, text="BTCZ Tools", font=font(26, "bold")).grid(row=0, column=0, sticky="w")

        self.emis_chip = ctk.CTkFrame(header, corner_radius=20, fg_color=COLORS["card"],
                                      border_width=1, border_color=COLORS["accent_dark"])
        self.emis_chip.grid(row=0, column=1, padx=12)
        ctk.CTkLabel(self.emis_chip, text="⛏️", font=font(18)).pack(side="left", padx=(14, 6), pady=7)
        self.emis_chip_val = ctk.CTkLabel(self.emis_chip, text="-- BTCZ", font=font(16, "bold"),
                                          text_color=COLORS["accent"])
        self.emis_chip_val.pack(side="left")
        self.emis_chip_lbl = ctk.CTkLabel(self.emis_chip, text=t("dash.emis_today"), font=font(11),
                                          text_color=COLORS["muted"])
        self.emis_chip_lbl.pack(side="left", padx=(8, 6))
        self.emis_chip_sub = ctk.CTkLabel(self.emis_chip, text="", font=font(11), text_color=COLORS["muted"])
        self.emis_chip_sub.pack(side="left", padx=(0, 14))

        self.refresh_btn = ctk.CTkButton(header, text=t("common.refresh"), width=110, command=self.refresh)
        self.refresh_btn.grid(row=0, column=2, sticky="e")

        self._build_festive()

        self.body = ctk.CTkScrollableFrame(self, fg_color="transparent")
        self.body.grid(row=2, column=0, padx=20, pady=(6, 6), sticky="nsew")
        self.body.grid_columnconfigure(0, weight=1)

        self.sections = {}
        self.cards = {}
        self._section("sec.network", ["c.block_height", "c.difficulty", "c.net_hashrate", "c.block_reward"], 0)
        self._section("sec.your_mining", ["dash.today", "dash.d7", "dash.d30"], 2)
        self.mining_hint = ctk.CTkLabel(self.body, text="", font=font(11), text_color=COLORS["warn"], anchor="w")
        self.mining_hint.grid(row=4, column=0, padx=4, sticky="w")
        self._section("prof.results", ["prof.revenue", "prof.electricity", "prof.profit"], 5)
        self.profit_hint = ctk.CTkLabel(self.body, text="", font=font(11), text_color=COLORS["warn"], anchor="w")
        self.profit_hint.grid(row=7, column=0, padx=4, sticky="w")
        self._section("sec.market", ["c.price_eur", "c.price_usd", "c.change_24h", "c.market_cap"], 8)

        self.sec_quick = SectionTitle(self.body, text=t("sec.quick"))
        self.sec_quick.grid(row=10, column=0, padx=4, pady=(18, 6), sticky="w")
        quick = ctk.CTkFrame(self.body, fg_color="transparent")
        quick.grid(row=11, column=0, sticky="ew")
        self.shortcut_btns = {}
        for i, (key, icon, name_key) in enumerate(SHORTCUTS):
            quick.grid_columnconfigure(i, weight=1, uniform="q")
            btn = ctk.CTkButton(quick, text=f"{icon}  {t(name_key)}", height=46, fg_color=COLORS["card"],
                                hover_color=COLORS["card_hover"], command=lambda k=key: self._go(k))
            btn.grid(row=0, column=i, padx=6, pady=6, sticky="ew")
            self.shortcut_btns[name_key] = (btn, icon)

        self.status = ctk.CTkLabel(self, text="", font=font(11), text_color=COLORS["muted"], anchor="w")
        self.status.grid(row=3, column=0, padx=26, pady=(4, 12), sticky="ew")

        self.apply_festive()

    def _build_festive(self):
        self.festive = ctk.CTkFrame(self, corner_radius=14, fg_color=COLORS["card"],
                                    border_width=1, border_color=COLORS["xmas_red"])
        self.festive.grid(row=1, column=0, padx=24, pady=(8, 2), sticky="ew")
        self.festive.grid_columnconfigure(0, weight=1)

        self.fest_h = 96
        self.fest_canvas = tk.Canvas(self.festive, height=self.fest_h, bd=0,
                                     highlightthickness=0, bg=COLORS["card"])
        self.fest_canvas.grid(row=0, column=0, sticky="ew", padx=3, pady=3)
        self.fest_canvas.bind("<Configure>", self._fest_on_resize)

        self._fest_w = 0
        self._fest_phase = None
        self._fest_items = {}
        self._fest_bg_photo = None
        self._fest_bg_src = None
        self._snow = []
        self._snow_items = []
        self._snow_job = None
        try:
            from app.core.paths import ASSETS_DIR
            path = ASSETS_DIR / "festive_banner.png"
            if path.exists():
                from PIL import Image
                self._fest_bg_src = Image.open(path).convert("RGBA")
        except Exception:
            self._fest_bg_src = None

    def _round_rect(self, x1, y1, x2, y2, r, **kw):
        pts = [x1 + r, y1, x2 - r, y1, x2, y1, x2, y1 + r, x2, y2 - r, x2, y2,
               x2 - r, y2, x1 + r, y2, x1, y2, x1, y2 - r, x1, y1 + r, x1, y1]
        return self.fest_canvas.create_polygon(pts, smooth=True, **kw)

    def _draw_fest_bg(self, w, h):
        from PIL import Image, ImageDraw, ImageOps, ImageTk
        card = (20, 31, 28)
        if self._fest_bg_src is not None:
            img = ImageOps.fit(self._fest_bg_src, (w, h), Image.Resampling.LANCZOS,
                               centering=(0.5, 0.0)).convert("RGBA")
            img = Image.alpha_composite(img, Image.new("RGBA", (w, h), (8, 14, 11, 172)))
        else:
            img = Image.new("RGBA", (w, h), card + (255,))
        mask = Image.new("L", (w, h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=12, fill=255)
        base = Image.new("RGBA", (w, h), card + (255,))
        base.paste(img, (0, 0), mask)
        self._fest_bg_photo = ImageTk.PhotoImage(base)
        self.fest_canvas.create_image(0, 0, image=self._fest_bg_photo, anchor="nw")

    def _draw_festive(self, state):
        c = self.fest_canvas
        w, h = self._fest_w, self.fest_h
        c.delete("all")
        self._fest_items = {}
        try:
            self._draw_fest_bg(w, h)
        except Exception:
            c.create_rectangle(0, 0, w, h, fill=COLORS["card"], outline="")
        if state["phase"] == "happy":
            c.create_text(w // 2, h // 2, text=t("festive.happy", y=state["year"]),
                          fill=COLORS["xmas_gold"], font=("Segoe UI", 18, "bold"),
                          width=max(80, w - 48), justify="center")
            self._make_snow(w, h)
            return
        bw = bh = 56
        gap, bx = 8, 18
        by = (h - bh) // 2
        units = [("d", "festive.u_days"), ("h", "festive.u_hours"),
                 ("m", "festive.u_min"), ("s", "festive.u_sec")]
        for i, (key, lbl_key) in enumerate(units):
            x = bx + i * (bw + gap)
            self._round_rect(x, by, x + bw, by + bh, 9, fill="#0b1210", outline="#2a3a32")
            num = c.create_text(x + bw / 2, by + bh / 2 - 7, text="0",
                                fill=COLORS["xmas_gold"], font=("Segoe UI", 20, "bold"))
            c.create_text(x + bw / 2, by + bh / 2 + 16, text=t(lbl_key),
                          fill=COLORS["muted"], font=("Segoe UI", 8))
            self._fest_items[key] = num
        tx = bx + 4 * (bw + gap) + 16
        if state["phase"] == "xmas":
            head, sub = t("festive.xmas"), t("festive.xmas_sub")
        else:
            head, sub = t("festive.newyear"), t("festive.newyear_sub", y=state["year"])
        c.create_text(tx, h / 2 - 11, text=head, fill="#eef5f0", anchor="w",
                      font=("Segoe UI", 16, "bold"), width=max(60, w - tx - 20))
        c.create_text(tx, h / 2 + 13, text=sub, fill="#c7d4cd", anchor="w",
                      font=("Segoe UI", 11), width=max(60, w - tx - 20))
        self._make_snow(w, h)

    def _make_snow(self, w, h):
        self._snow = []
        self._snow_items = []
        if w < 20:
            return
        count = max(8, w // 55)
        for _ in range(count):
            x = random.uniform(0, w)
            y = random.uniform(0, h)
            r = random.uniform(1.0, 2.4)
            self._snow.append([x, y, r, random.uniform(0.35, 1.0), random.uniform(0, 6.28)])
            self._snow_items.append(self.fest_canvas.create_oval(
                x - r, y - r, x + r, y + r, fill="#eef6ff", outline=""))

    def _snow_anim(self):
        if not festive.enabled():
            self._snow_job = None
            return
        if self._fest_w >= 20 and self._snow_items:
            w, h = self._fest_w, self.fest_h
            for i, flake in enumerate(self._snow):
                flake[4] += 0.03
                flake[1] += flake[3]
                flake[0] += 0.4 * math.sin(flake[4])
                if flake[1] > h + 3:
                    flake[1] = -3
                    flake[0] = random.uniform(0, w)
                r = flake[2]
                try:
                    self.fest_canvas.coords(self._snow_items[i], flake[0] - r, flake[1] - r,
                                            flake[0] + r, flake[1] + r)
                except Exception:
                    pass
        self._snow_job = self.after(80, self._snow_anim)

    def _fest_on_resize(self, event):
        if event.width == self._fest_w:
            return
        self._fest_w = event.width
        self._fest_phase = None
        if festive.enabled():
            self._update_festive_text()

    def apply_festive(self):
        if festive.enabled():
            self.festive.grid()
            if self._fest_job is None:
                self._tick_festive()
            if self._snow_job is None:
                self._snow_anim()
        else:
            self.festive.grid_remove()
            for attr in ("_fest_job", "_snow_job"):
                job = getattr(self, attr)
                if job is not None:
                    try:
                        self.after_cancel(job)
                    except Exception:
                        pass
                    setattr(self, attr, None)

    def _tick_festive(self):
        if not festive.enabled():
            self.festive.grid_remove()
            self._fest_job = None
            return
        self._update_festive_text()
        self._fest_job = self.after(1000, self._tick_festive)

    def _update_festive_text(self):
        if self._fest_w < 20:
            return
        state = festive.banner_state()
        phase = state["phase"]
        if phase != self._fest_phase:
            self._fest_phase = phase
            self._draw_festive(state)
        if phase != "happy":
            days, hours, mins, secs = festive.countdown(state["target"])
            vals = {"d": str(days), "h": f"{hours:02d}", "m": f"{mins:02d}", "s": f"{secs:02d}"}
            for key, item in self._fest_items.items():
                try:
                    self.fest_canvas.itemconfigure(item, text=vals[key])
                except Exception:
                    pass

    def _section(self, title_key, card_keys, row):
        self.sections[title_key] = SectionTitle(self.body, text=t(title_key))
        self.sections[title_key].grid(row=row, column=0, padx=4, pady=(14, 6), sticky="w")
        frame = ctk.CTkFrame(self.body, fg_color="transparent")
        frame.grid(row=row + 1, column=0, sticky="ew")
        for i, key in enumerate(card_keys):
            frame.grid_columnconfigure(i, weight=1, uniform=title_key)
            card = StatCard(frame, t(key))
            card.grid(row=0, column=i, padx=6, pady=6, sticky="ew")
            self.cards[key] = card

    def _go(self, key):
        if callable(self.navigate):
            self.navigate(key)

    def retranslate(self):
        if not self.built:
            return
        self.refresh_btn.configure(text=t("common.refresh"))
        self.emis_chip_lbl.configure(text=t("dash.emis_today"))
        for key, lbl in self.sections.items():
            lbl.configure(text=t(key))
        for key, card in self.cards.items():
            card.set_title(t(key))
        self.sec_quick.configure(text=t("sec.quick"))
        for name_key, (btn, icon) in self.shortcut_btns.items():
            btn.configure(text=f"{icon}  {t(name_key)}")
        self._fest_phase = None
        if festive.enabled():
            self._update_festive_text()
        self.refresh()

    def refresh(self):
        self.status.configure(text=t("st.loading"))
        threading.Thread(target=self._load, daemon=True).start()

    def _load(self):
        net = None
        try:
            net = self.datalayer.get_network_stats()
            self.cards["c.block_height"].update_value(f"{net.height:,}")
            self.cards["c.difficulty"].update_value(f"{net.difficulty:,.2f}")
            self.cards["c.net_hashrate"].update_value(format_hashrate(net.network_hashps()), subtitle=t("sub.hashrate_est"))
            self.cards["c.block_reward"].update_value(
                f"{format_btcz(net.block_reward, 0)} BTCZ",
                subtitle=t("sub.to_miner", v=format_btcz(net.miner_reward, 0)), accent=COLORS["accent"])
        except Exception as exc:
            self.status.configure(text=t("st.net_unavailable", e=exc))

        market = None
        try:
            market = self.datalayer.get_market()
            self.cards["c.price_eur"].update_value(format_btcz(market.price_eur, 8))
            self.cards["c.price_usd"].update_value(format_btcz(market.price_usd, 8))
            color = COLORS["ok"] if market.change_24h >= 0 else COLORS["err"]
            arrow = "+" if market.change_24h >= 0 else ""
            self.cards["c.change_24h"].update_value(f"{arrow}{market.change_24h:.2f} %", accent=color)
            self.cards["c.market_cap"].update_value(
                f"{format_btcz(currency.value(market.market_cap_eur, market.market_cap_usd), 0)} {currency.symbol()}")
            self.status.configure(text=t("st.sources", s=net.source if net else "btcz.rocks"))
        except Exception as exc:
            self.status.configure(text=t("st.price_unavailable", e=exc))

        try:
            em = self.datalayer.get_miner_emission_today()
            self.emis_chip_val.configure(text=f"{format_btcz(em['emitted'], 0)} BTCZ")
            self.emis_chip_sub.configure(text=t("dash.emis_blocks", n=f"{em['count']:,}"))
        except Exception:
            pass

        self._load_mining()
        self._load_profit(net, market)

    def _load_mining(self):
        addresses = load_addresses()
        if not addresses:
            self.mining_hint.configure(text=t("dash.set_address"))
            for key in ["dash.today", "dash.d7", "dash.d30"]:
                self.cards[key].update_value("--", subtitle="")
            return
        self.mining_hint.configure(text="")
        try:
            txs = self.datalayer.get_address_transactions(addresses[0], False)
        except Exception:
            return
        now = datetime.now(timezone.utc).timestamp()
        for key, days in [("dash.today", 1), ("dash.d7", 7), ("dash.d30", 30)]:
            cutoff = now - days * 86400
            total = sum(tx.value for tx in txs if tx.is_mining and tx.time >= cutoff)
            self.cards[key].update_value(f"{format_btcz(total, 2)}", subtitle="BTCZ", accent=COLORS["accent"])

    def _load_profit(self, net, market):
        saved = settings.get("profitability", {}) or {}
        try:
            hashrate = float(str(saved.get("hashrate", "")).replace(",", ".") or 0)
        except ValueError:
            hashrate = 0.0
        if hashrate <= 0 or net is None or market is None:
            self.profit_hint.configure(text=t("dash.set_profit"))
            for key in ["prof.revenue", "prof.electricity", "prof.profit"]:
                self.cards[key].update_value("--", subtitle="")
            return
        self.profit_hint.configure(text="")

        def num(k, d=0.0):
            try:
                return float(str(saved.get(k, "")).replace(",", ".") or d)
            except ValueError:
                return d

        hashrate_solps = hashrate * SOL_UNITS.get(saved.get("unit", "KSol/s"), 1)
        price = currency.value(market.price_eur, market.price_usd)
        unit_txt = f"{currency.symbol()}/day"
        res = profitability(hashrate_solps, num("power"), num("elec"), num("pool_fee"),
                            price, net.network_hashps(), net.block_time, net.miner_reward)
        self.cards["prof.revenue"].update_value(f"{res['revenue']:.4f}", subtitle=unit_txt)
        self.cards["prof.electricity"].update_value(f"-{res['electricity']:.4f}", subtitle=unit_txt, accent=COLORS["err"])
        color = COLORS["ok"] if res["profit"] >= 0 else COLORS["err"]
        sign = "+" if res["profit"] >= 0 else ""
        self.cards["prof.profit"].update_value(f"{sign}{res['profit']:.4f}", subtitle=unit_txt, accent=color)
