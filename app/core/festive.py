from datetime import datetime


def _mode():
    try:
        from app.core import settings
        value = settings.get("festive_mode", "auto")
    except Exception:
        value = "auto"
    return value if value in ("auto", "on", "off") else "auto"


def set_mode(mode):
    if mode not in ("auto", "on", "off"):
        return
    try:
        from app.core import settings
        settings.set("festive_mode", mode)
    except Exception:
        pass


def in_season(now=None):
    now = now or datetime.now()
    return now.month in (12, 1)


def enabled(now=None):
    mode = _mode()
    if mode == "on":
        return True
    if mode == "off":
        return False
    return in_season(now)


def banner_state(now=None):
    now = now or datetime.now()
    if now.month == 12:
        xmas = datetime(now.year, 12, 25)
        if now < xmas:
            return {"phase": "xmas", "target": xmas, "year": now.year}
        return {"phase": "newyear", "target": datetime(now.year + 1, 1, 1), "year": now.year + 1}
    if now.month == 1:
        return {"phase": "happy", "target": None, "year": now.year}
    nxt = datetime(now.year, 12, 25)
    if now >= nxt:
        nxt = datetime(now.year + 1, 12, 25)
    return {"phase": "xmas", "target": nxt, "year": nxt.year}


def countdown(target, now=None):
    if target is None:
        return (0, 0, 0, 0)
    now = now or datetime.now()
    secs = int((target - now).total_seconds())
    if secs < 0:
        secs = 0
    return (secs // 86400, secs % 86400 // 3600, secs % 3600 // 60, secs % 60)
