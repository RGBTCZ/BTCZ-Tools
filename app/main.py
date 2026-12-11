import sys
import threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import customtkinter as ctk

from app.core import festive, settings
from app.core.currency import currency
from app.core.datalayer import BTCZDataLayer
from app.core.i18n import LANGUAGE_LABELS, LANGUAGES, i18n, t
from app.core.monitor import Monitor
from app.core.notifier import Notifier
from app.core.updater import check_for_update
from app.ui.theme import COLORS, FESTIVE_LIGHTS, apply_theme, font
from app.ui.update_dialog import UpdateDialog
from app.utils.assets import (
    LOGO_PNG,
    apply_window_icon,
    ensure_logo,
    load_logo_image,
    set_app_user_model_id,
)
from config.config import APP_NAME, APP_VERSION, UPDATE_CHECK_HOURS
from modules.assistant.assistant import AssistantModule
from modules.dashboard.dashboard import DashboardModule
from modules.halving.halving import HalvingModule
from modules.history.history import HistoryModule
from modules.holder.holder import HolderModule
from modules.mining_tracker.tracker import MiningTrackerModule
from modules.network_explorer.network_explorer import NetworkExplorerModule
from modules.notifications.notifications import NotificationsModule
from modules.pool_explorer.pool_explorer import PoolExplorerModule
from modules.profitability.profitability import ProfitabilityModule


class BTCZToolsApp(ctk.CTk):
    def __init__(self):
        super().__init__()
        apply_theme()
        ensure_logo()
        self.title(APP_NAME)
        self.geometry("1120x760")
        self.minsize(960, 680)
        self.configure(fg_color=COLORS["bg"])
        apply_window_icon(self)

        self.datalayer = BTCZDataLayer()
        self.notifier = Notifier(image_path=str(LOGO_PNG) if LOGO_PNG.exists() else None)
        self.notifier.attach(self)
        self.monitor = Monitor(self.datalayer, self.notifier)

        self.grid_columnconfigure(1, weight=1)
        self.grid_rowconfigure(0, weight=1)

        self.sidebar = ctk.CTkFrame(self, width=220, corner_radius=0, fg_color=COLORS["sidebar"])
        self.sidebar.grid(row=0, column=0, sticky="nsw")

        brand = ctk.CTkFrame(self.sidebar, fg_color="transparent")
        brand.grid(row=0, column=0, padx=18, pady=(24, 10), sticky="w")
        self.logo_label = ctk.CTkLabel(brand, text="")
        self.logo_label.pack(side="left", padx=(0, 12))
        self._apply_logo()
        ctk.CTkLabel(
            brand, text="BTCZ Tools", font=font(20, "bold"), text_color=COLORS["accent"]
        ).pack(side="left")

        self.garland = ctk.CTkFrame(self.sidebar, fg_color="transparent")
        self.garland.grid(row=1, column=0, padx=14, pady=(0, 8), sticky="ew")
        for i in range(10):
            ctk.CTkFrame(self.garland, width=9, height=9, corner_radius=5,
                         fg_color=FESTIVE_LIGHTS[i % len(FESTIVE_LIGHTS)]).pack(side="left", padx=4, expand=True)
        self._apply_garland()

        self.container = ctk.CTkFrame(self, fg_color=COLORS["bg"])
        self.container.grid(row=0, column=1, sticky="nsew")
        self.container.grid_columnconfigure(0, weight=1)
        self.container.grid_rowconfigure(0, weight=1)

        module_classes = [
            DashboardModule,
            MiningTrackerModule,
            ProfitabilityModule,
            PoolExplorerModule,
            NetworkExplorerModule,
            HistoryModule,
            HolderModule,
            HalvingModule,
            NotificationsModule,
            AssistantModule,
        ]

        self.modules = {}
        self.buttons = {}
        for index, cls in enumerate(module_classes, start=2):
            module = cls(self.container, self.datalayer)
            module.navigate = self.show
            if hasattr(module, "set_services"):
                module.set_services(self.notifier, self.monitor)
            module.grid(row=0, column=0, sticky="nsew")
            self.modules[cls.key] = module

            btn = ctk.CTkButton(
                self.sidebar,
                text=f"{cls.icon}  {t(cls.name_key)}",
                anchor="w",
                height=42,
                corner_radius=8,
                fg_color="transparent",
                hover_color=COLORS["card_hover"],
                text_color=COLORS["text"],
                font=font(14),
                command=lambda key=cls.key: self.show(key),
            )
            btn.grid(row=index, column=0, padx=12, pady=4, sticky="ew")
            self.buttons[cls.key] = (btn, cls)

        self._unread = 0
        alerts_btn = self.buttons["notifications"][0]
        self.alert_badge = ctk.CTkLabel(
            alerts_btn, text="", width=22, height=22, corner_radius=11,
            fg_color=COLORS["danger"], text_color="#ffffff", font=font(11, "bold"),
        )

        spacer_row = len(module_classes) + 2
        festive_row = spacer_row + 1
        currency_row = spacer_row + 2
        lang_row = spacer_row + 3
        version_row = spacer_row + 4
        self.sidebar.grid_rowconfigure(spacer_row, weight=1)

        self.festive_switch = ctk.CTkSwitch(
            self.sidebar, text=t("festive.toggle"), command=self.on_festive_toggle,
            progress_color=COLORS["xmas_red"], button_color=COLORS["snow"],
        )
        if festive.enabled():
            self.festive_switch.select()
        self.festive_switch.grid(row=festive_row, column=0, padx=16, pady=(4, 6), sticky="w")

        self.currency_btn = ctk.CTkSegmentedButton(
            self.sidebar,
            values=["€", "$"],
            command=self.on_currency_change,
            selected_color=COLORS["accent_dark"],
            selected_hover_color=COLORS["accent"],
        )
        self.currency_btn.set("€" if currency.code == "EUR" else "$")
        self.currency_btn.grid(row=currency_row, column=0, padx=12, pady=(4, 4), sticky="ew")

        self.lang_menu = ctk.CTkOptionMenu(
            self.sidebar,
            values=[LANGUAGE_LABELS[code] for code in LANGUAGES],
            command=self.on_language_change,
            fg_color=COLORS["card"],
            button_color=COLORS["accent_dark"],
            button_hover_color=COLORS["accent"],
        )
        self.lang_menu.set(LANGUAGE_LABELS[i18n.lang])
        self.lang_menu.grid(row=lang_row, column=0, padx=12, pady=(4, 8), sticky="ew")

        ctk.CTkLabel(
            self.sidebar, text=f"v{APP_VERSION}", font=font(11), text_color=COLORS["muted"]
        ).grid(row=version_row, column=0, padx=20, pady=(0, 16), sticky="w")

        i18n.add_listener(self.retranslate_all)
        currency.add_listener(self.retranslate_all)

        self.active = None
        self.show(DashboardModule.key)

        self.notifier.set_listener(self._on_notification)
        self.protocol("WM_DELETE_WINDOW", self.hide_to_tray)
        self.monitor.start()

        self._update_shown = False
        self._schedule_update_check()

    def _on_notification(self, title, message):
        self.after(0, self._notification_ui)

    def _notification_ui(self):
        module = self.modules.get("notifications")
        if module is not None and getattr(module, "built", False):
            module._render_history()
        if self.active != "notifications":
            self._unread += 1
            self._update_badge()

    def _update_badge(self):
        if self._unread > 0:
            self.alert_badge.configure(text=str(self._unread) if self._unread < 100 else "99+")
            self.alert_badge.place(relx=1.0, rely=0.5, x=-10, anchor="e")
        else:
            self.alert_badge.place_forget()

    def hide_to_tray(self):
        if not self.notifier.available():
            self.quit_app()
            return
        self.withdraw()
        if not settings.get("tray_notice_shown", False):
            self.notifier.notify(t("notif.tray_notice_title"), t("notif.tray_notice_body"))
            settings.set("tray_notice_shown", True)

    def restore_from_tray(self):
        self.deiconify()
        self.lift()
        self.focus_force()

    def quit_app(self):
        try:
            self.monitor.stop()
        except Exception:
            pass
        try:
            self.notifier.stop()
        except Exception:
            pass
        self.destroy()

    def _schedule_update_check(self):
        threading.Thread(target=self._check_update, daemon=True).start()
        interval_ms = max(1, int(UPDATE_CHECK_HOURS)) * 3600 * 1000
        try:
            self.after(interval_ms, self._schedule_update_check)
        except Exception:
            pass

    def _check_update(self):
        try:
            info = check_for_update()
        except Exception:
            info = None
        if info and not self._update_shown:
            self.after(0, lambda: self._show_update(info))

    def _show_update(self, info):
        if self._update_shown:
            return
        self._update_shown = True
        try:
            self.notifier.notify(t("update.title"), t("update.subtitle", v=info["latest"], c=info["current"]))
        except Exception:
            pass
        try:
            UpdateDialog(self, info)
        except Exception:
            pass

    def on_currency_change(self, value):
        currency.set("USD" if value == "$" else "EUR")

    def on_language_change(self, label):
        for code, text in LANGUAGE_LABELS.items():
            if text == label:
                i18n.set_language(code)
                break

    def _apply_logo(self):
        logo = load_logo_image((52, 52), festive=festive.enabled())
        if logo is not None:
            self.logo_ref = logo
            self.logo_label.configure(image=logo)

    def _apply_garland(self):
        if festive.enabled():
            self.garland.grid()
        else:
            self.garland.grid_remove()

    def on_festive_toggle(self):
        festive.set_mode("on" if bool(self.festive_switch.get()) else "off")
        self._apply_logo()
        self._apply_garland()
        dash = self.modules.get("dashboard")
        if dash is not None and getattr(dash, "built", False):
            dash.apply_festive()

    def retranslate_all(self):
        for key, (btn, cls) in self.buttons.items():
            btn.configure(text=f"{cls.icon}  {t(cls.name_key)}")
        self.festive_switch.configure(text=t("festive.toggle"))
        for module in self.modules.values():
            module.retranslate()
        self._highlight(self.active)

    def _highlight(self, active_key):
        for key, (btn, cls) in self.buttons.items():
            if key == active_key:
                btn.configure(fg_color=COLORS["card"], text_color=COLORS["accent"])
            else:
                btn.configure(fg_color="transparent", text_color=COLORS["text"])

    def show(self, key):
        self._highlight(key)
        module = self.modules[key]
        module.tkraise()
        module.on_show()
        self.active = key
        if key == "notifications":
            self._unread = 0
            self._update_badge()


def main():
    set_app_user_model_id()
    app = BTCZToolsApp()
    app.mainloop()


if __name__ == "__main__":
    main()
