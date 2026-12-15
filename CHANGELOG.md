# Changelog

All notable changes to BTCZ Tools are documented here.
This project adheres to [Semantic Versioning](https://semver.org/).

## [1.7.3] - 2026-12-15

Two more BitcoinZ pools, plus a solo option.

### Added
- **VeinPool added** — [veinpool.fr](https://veinpool.fr) joins as an active pool, in both **PPLNS** (`/api/pools/btcz1`) and **SOLO** (`/api/pools/btczsolo`) flavours — 1% fee, min. payout 50 BTCZ. Miningcore backend; shows in the Pool Explorer and the Mining Tracker's live pool-stats selector with full per-address stats. Each pool is labelled, so you can always tell which miners are solo and which are PPLNS.
- **Miners Haven (solo)** — the solo variant of Miners Haven (`/api/pools/btcz-solo`, 1% SOLO, min. payout 1000 BTCZ) is now available alongside its PPLNS pool, for miners who want to hit whole blocks on their own.

All run Miningcore, so they plug straight into the existing client — no new code, just registry entries. Active BTCZ pools are now zpool.ca, SW Groupe, Dark Fiber Mines, Pooly, Miners Haven, Miners Haven (solo), VeinPool and VeinPool (solo).

## [1.7.2] - 2026-12-14

A fresh BitcoinZ pool joins the app.

### Added
- **Miners Haven added** — [theminershaven.org](https://theminershaven.org) has opened a BitcoinZ pool, so it's in the app as an active pool. It shows in the Pool Explorer (hashrate, miners, blocks, 1% fee) and in the Mining Tracker's live pool-stats selector, with full per-address stats. Like Pooly, it runs a Miningcore backend (`/api/pools/btcz-pplns`), so it plugs straight into the existing Miningcore client — no new code, just the registry entry (1% PPLNS, min. payout 1000 BTCZ). The pool is brand new, so its figures start at zero until miners connect.

## [1.7.1] - 2026-12-11

Festive Mode polish.

### Added
- **Falling snow** — gentle snowflakes drift across the festive banner on the Dashboard when Festive Mode is on.
- **Festive banner artwork** — the Dashboard holiday banner now has a real Christmas background (baubles on snowy fir branches, `assets/festive_banner.png`) behind the greeting and countdown, dimmed with a dark veil so the text stays readable. The banner is drawn on a canvas so the image sits behind the text with rounded corners.

### Changed
- **Festive logo** — when Festive Mode is on, the sidebar shows a dedicated Christmas logo (`assets/btcz_logo_festive.png`): the BTCZ coin wearing a Santa hat tilted so the fur trim hugs the coin. It grows slightly taller than the plain logo. (A matted hat and runtime compositing remain as a fallback.)
- **No more Santa-face emojis** in the Dashboard banner — the greetings are clean text over the new background art.

[1.7.1]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.7.1

## [1.7.0] - 2026-12-11

Festive Mode — BTCZ Tools dressed up for the holidays.

### Added
- **Festive Mode** — a seasonal skin that leaves your data untouched and turns itself on automatically from **1 December to 31 January**, then goes back to normal. A toggle in the sidebar (above the €/$ switch) forces it on or off any time. It adds:
  - a **Santa hat** on the BTCZ logo and a **string of lights** under it in the sidebar;
  - a **festive banner** on the Dashboard whose message follows the date:
    - 1–24 Dec: "Merry Christmas, miner!" with a live **countdown to Christmas**;
    - 25–31 Dec: "Merry Christmas & happy new year, miners!" with a live **countdown to the new year** (reaches zero at midnight on the 31st);
    - from 1 Jan 00:00: "**The whole BTCZ community wishes you a wonderful {year}!**" — the year is computed on the fly, so it keeps working every season.
- Festive strings are translated in all four languages (EN/FR/ES/DE), and the countdown shows days / hours / minutes / seconds.

### Technical
- New `app/core/festive.py` holds the season and banner-phase logic (pure, date-driven); the sidebar and Dashboard read it. Festive colours added to the theme. The mode is stored in `settings.json` as `festive_mode` = `auto` / `on` / `off`.

## [1.6.1] - 2026-12-11

Pooly is back on BitcoinZ — and back in the app.

### Added
- **Pooly re-added** — [pooly.ca](https://pooly.ca) is mining BitcoinZ again, so it returns as an active pool. It shows up in the Pool Explorer (hashrate, miners, blocks, fee) and in the Mining Tracker's live pool-stats selector, with full per-address stats (balance, immature, paid, hashrate, workers). Pooly runs a Miningcore backend (`/api/pools/bitcoinz`), so it plugs straight into the existing Miningcore client that was kept in place when HimPool left — no new code, just the registry entry flipped back on (1.5% PPLNS, min. payout 1 BTCZ).

### Technical
- The `Pooly` entry in the pool registry gains `api_miningcore: https://pooly.ca/api/pools/bitcoinz` and `active: True`; pool-live and worker dispatch already route Miningcore pools through `MiningcoreClient`.

[1.6.1]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.6.1

## [1.6.0] - 2026-11-01

Track several rigs live, zpool.ca joins the live panel, and HimPool is gone.

### Added
- **Multi-rig live tracking** — the Mining Tracker's *My Live Pool Stats* panel now follows **several rigs at once** instead of one at a time. Pick an address + pool and hit **➕ Add rig** to stack them; each rig shows its own balance, immature, paid, hashrate and worker count on its own line, with a **TOTAL** row summing them all. A single **↻ Refresh all** button (and the 60s auto-refresh) updates every rig, and each row has its own ✕ to drop it. Your watched rigs are remembered between launches and reloaded automatically.
- **zpool.ca live worker stats** — the live panel now supports **zpool.ca** alongside SW Groupe and Dark Fiber Mines. Enter the BTCZ address you mine with (your stratum username) and it reads your live balance, immature, paid, hashrate and worker count from zpool's wallet API. Mining with `password: c=BTCZ` pays you in BTCZ (no auto-exchange), so every figure shows in BTCZ; the hashrate is the sum of your accepted Equihash(144,5) miners in Sol/s. zpool was already the dominant pool in the Pool Explorer distribution — now you can watch your own rig on it too.

### Removed
- **HimPool delisted** — HimPool (`himpool.com`) no longer mines BitcoinZ, so both its collective (PPLNS) and solo entries have been removed from the pool registry. HimPool disappears everywhere it used to show: the Pool Explorer directory, the Mining Tracker's live-stats selector, and the Assistant's best-pool recommendation. The Miningcore API client stays in the codebase as reusable infrastructure, ready for any future Miningcore pool.

### Technical
- `ZpoolClient` gained a `get_worker()` reading `GET /api/walletEX?address=` (balances + `miners[]`); the worker dispatch in the data layer now routes pools carrying an `api_wallet` endpoint through it.

[1.6.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.6.0

## [1.5.0] - 2026-09-26

Multi-rig setup, and an Assistant that reads your real live hashrate.

### Added
- **Multi-rig setup** — the Profitability tab now manages several rigs, each with its own name, hashrate and power. Fill the fields and **➕ Add rig** to stack them; a list shows every rig with a remove button and a running **Total (Σ hashrate · Σ W)**. Profitability computes on the totals, so with more than one machine the electricity and profit are finally correct. Your old single setup is migrated into the list automatically.

### Changed
- **The Assistant now uses your live hashrate** — instead of a typed number, it reads the real hashrate from *My Live Pool Stats* (your remembered pool + address) and analyses that; when you're offline it falls back to the sum of your configured rigs. The setup card shows whether the hashrate is **live** or **configured**, and the power is the sum of all your rigs.

### Fixed
- **Real app icon, high quality** — the window, tray and `.exe` icon are now the actual BTCZ Tools logo, bundled with the app (`assets/btcz_logo.ico`, multi-size 16→256) instead of being downloaded from a generic web logo. The remote download stays only as a last-resort fallback. The Windows executable now carries the logo in Explorer too.
- **Sharp taskbar icon** — the app now declares a Windows AppUserModelID, so the taskbar shows the real logo (crisp) instead of the blurry Python host icon when running from source; the window icon is also set at every size (16→256). The sidebar logo is larger too.
- **Corrected and extended GPU presets** — the Equihash(144,5) / Zhash hashrates were understated. They're now taken from **2cryptocalc.com**, which matches real rigs far better (GTX 1070 Ti ≈ 65 Sol/s, RTX 3070 ≈ 110, RTX 3080 ≈ 152, RTX 4090 ≈ 210, RX 6800 ≈ 110). The list also grew from 26 to **52 cards** (GTX 10/16, RTX 20/30/40, AMD RX 500/5000/6000/7000 + Vega/VII), each with typical mining power draw. Values stay indicative — every card and OC differs — so use Custom for your exact numbers.

[1.5.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.5.0

## [1.4.7] - 2026-09-13

Notifications reach you even when you're not watching: update checks while open, and an unread badge.

### Added
- **Unread alert badge** — a small numbered badge appears next to **Alerts** in the sidebar whenever a notification fires while you're on another tab, so you see at a glance that something happened while you were away. It clears the moment you open the Alerts tab.

### Changed
- **The update notice no longer waits for a restart** — the app re-checks GitHub for a newer release every 6 hours while it's running (not only at launch), so a release published while your app is open triggers the notice automatically. When a new version is found it also pushes a system-tray toast, so even a minimized (tray) app pings you. Still shown once per session, silent when up to date.

[1.4.7]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.7

## [1.4.6] - 2026-09-13

Surfaces today's miner emission right in the Dashboard header.

### Added
- **Miner-emission chip in the Dashboard header** — a compact premium pill (⛏️ + amount + block count) shows how many BTCZ have gone to miners since local midnight, front and centre the moment the app opens. Same live figure as the Network Explorer card, in your selected currency's context.

[1.4.6]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.6

## [1.4.5] - 2026-09-13

Adds a live "miner emission today" card.

### Added
- **⛏️ Miner emission today** — a premium card in the Network Explorer showing how many BTCZ have actually been paid to miners since local midnight. It counts the real blocks found today (via the explorer's per-date block list, filtered by each block's timestamp against your local 00:00) and sums the true miner reward per block, i.e. the post-Canopy **80%** share (2,500 of the 3,125 BTCZ block reward; the other 20% goes to the community fund). The card also shows the ≈ fiat value in your selected currency and the per-block miner reward.

[1.4.5]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.5

## [1.4.4] - 2026-09-13

Sharpens the live pool-stats panel: shared-pool immature, remembered rigs, and auto-refresh.

### Added
- **Remembered rig addresses** — the pool-stats address field is now a dropdown that keeps the addresses you've fetched (with the last pool you used), instead of a placeholder that forgot them. A **Remove** button drops one.
- **Auto-refresh every 60s** — a switch (on by default) re-fetches your live pool stats every minute so IMMATURE, BALANCE and PAID stay current while you watch. The worker-stats cache was shortened to ~45s so each refresh brings fresh data.
- **Immature on shared pools** — on PPLNS/collective Miningcore pools, IMMATURE is now shown as your proportional share of the pending blocks (your hashrate ÷ pool hashrate × pending rewards), marked **(est.)**. Solo pools stay exact (sum of the pending blocks your address found).

### Notes
- On Miningcore, a confirmed-but-unpaid block sits in BALANCE (`pendingBalance`) until the payout threshold is met — that path was already correct and is unchanged.

[1.4.4]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.4

## [1.4.3] - 2026-09-13

Fixes immature balance on Miningcore pools.

### Fixed
- **Immature balance now shows on Miningcore pools** (HimPool, HimPool solo). Miningcore only credits a miner's `pendingBalance` once blocks mature, so freshly-found blocks awaiting confirmations were reported as 0. The live pool-stats panel now reads the pool's block list and sums the reward of every `pending` block found by your address, so the IMMATURE field reflects the blocks actually waiting on confirmations. If the block list can't be fetched, it falls back to 0 without affecting the rest of the stats.

[1.4.3]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.3

## [1.4.2] - 2026-08-29

A global EUR / USD currency switch.

### Added
- **€ / $ toggle** in the sidebar — flip the whole app between euros and dollars in one click. It carries through the Dashboard market and profitability summary, the Profitability calculator (price, revenue, costs, break-even, scenarios, and the input labels), the Holder cockpit (stack value, moonshot, ATH, milestones) and its shareable card, the Mining Assistant, and the price alert (target + current price). The choice is remembered.

### Changed
- Market value now uses CoinGecko's native EUR and USD figures (including USD market cap), so no home-made conversion is involved.

### Notes
- Currency-agnostic inputs you type yourself (electricity and hardware cost) keep their number when you switch — they're simply read in the selected currency, and their labels update to match.

[1.4.2]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.2

## [1.4.1] - 2026-08-29

UX polish for the notifications center.

### Added
- **Delete alerts** — each entry in the history has a ✕ to remove it, plus a **Clear all** button.

### Changed
- **Clearer price target field** — a helper line explains what to type ("the price in € at which BTCZ triggers the alert"), the input shows an example placeholder, and a live **current price** reference is displayed right under it so you know the scale.

[1.4.1]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.1

## [1.4.0] - 2026-08-29

Turns BTCZ Tools into an always-on companion with a system tray and desktop alerts.

### Added
- **🔔 Notifications center** — a dedicated tab to enable and tune four desktop alerts, with a live history of what fired and a "send a test notification" button.
- **Background monitor** — a lightweight watcher that runs on its own thread and fires a desktop toast on the right transition (never repeating): a **price target** reached (rising / falling / any), a **payment received** on a tracked Mining Tracker address, a **rig going offline** (a pool worker's hashrate dropping to 0, with a "back online" notice), and a **difficulty jump** past a threshold you set. The check interval is configurable.
- **System tray** — the app now lives in the tray (pystray): closing the window minimizes it there and keeps monitoring, with a one-time heads-up the first time. Right-click → Show / Quit. The tray icon also carries the toast notifications.

### Notes
- The tray and native toasts use the Windows tray backend in the packaged `.exe`; where no system tray is available, alerts still appear in the in-app history while the app is open.

[1.4.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.4.0

## [1.3.0] - 2026-08-29

Adds a premium Halving countdown tab.

### Added
- **⏳ Halving** — a dedicated countdown to the next BitcoinZ halving: a live days / hours / minutes / seconds counter, the estimated date, a progress bar through the current era, and the block-reward transition (current reward → reward after the halving, with the miner share on each side). Everything is derived on-chain from the block height and the emission schedule (halving every 840 000 blocks), so it needs no extra data source and always matches the network.

[1.3.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.3.0

## [1.2.0] - 2026-08-29

Adds a cockpit for holders, a shareable flex card, and a built-in auto-updater.

### Added
- **🐳 Holder** — a cockpit for one or more t1 addresses: total stack with live € value, a sea-creature rank (🦐 Shrimp → 🦀 Crab → 🐟 Fish → 🐬 Dolphin → 🦈 Shark → 🐳 Whale) with a progress bar to the next tier, a moonshot price simulator (slider over target prices, with the ATH line), wealth milestones (the BTCZ price needed to reach 1k / 10k / 100k / 1M €), and your share of the circulating supply. Addresses are managed with an editable dropdown (add / remove), like the Mining Tracker.
- **Shareable card** — export a premium PNG of your holder status in two formats at once (1080×1080 square and 1200×630 landscape), with an optional **Hide amounts** switch that shows only your rank and supply share.
- **Auto-update** — on launch the app checks the GitHub Releases API for a newer version and, if one exists, opens a dialog that explains the process and downloads the new `.exe` into a folder you choose. Silent when you're already up to date.

### Changed
- **Circulating supply** is now computed on-chain from the block height and the emission schedule instead of CoinGecko, so it always matches the explorer (and needs no extra request).
- The sidebar now lays out its rows dynamically, so adding modules never overlaps the language selector.

[1.2.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.2.0

## [1.1.1] - 2026-08-28

First Windows binary: a standalone `BTCZ-Tools.exe` you can download and run without Python.

### Added
- **Standalone Windows executable** — build a single `BTCZ-Tools.exe` with PyInstaller (`btcz_tools.spec`, `build_exe.bat` / `build_exe.sh`, `BUILD.md`).
- `make_icon.py` to generate a sharp multi-size (16→256 px) application icon from the logo.

### Fixed
- Frozen-aware data paths: when packaged, the app stores its `data/` folder next to the executable, so addresses, settings, logo, logs and history persist between runs.
- Logging no longer fails in windowed (no-console) mode.
- Window/app icon now includes 128 px and 256 px sizes for a crisp look on Windows 10/11.

[1.1.1]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.1.1

## [1.1.0] - 2026-08-28

Completes the roadmap with the Mining Assistant, plus a responsive-UI fix.

### Added
- **🚀 Mining Assistant** — rule-based analysis of your setup: estimated monthly profit (or loss), break-even BTCZ price and how far the price must move to reach it, how much of your revenue electricity eats, a recommendation to switch to the cheapest active pool (with the daily BTCZ gain), your share of the network, and hardware ROI. Honest by design — no invented "average miner" baseline; every insight is a value that can actually be computed.

### Fixed
- Stat cards are now responsive: long titles (e.g. "Electricity (EUR/kWh)", "Hardware cost") wrap to the card width instead of being clipped, on every screen.

[1.1.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.1.0

## [1.0.0] - 2026-08-28

First complete release. BTCZ Tools grows from a single Mining Tracker into a modular
desktop suite for BitcoinZ miners, built on a shared data layer with automatic failover.

### Added

**Architecture**
- Modular structure: `app/` (core, api, ui, models, utils), `modules/`, `config/`, `data/`.
- BTCZ Data Layer with a TTL cache and automatic failover between explorers.
- Full internationalization: English (default), French, Spanish, German — live switching, remembered in `data/settings.json`.
- BTCZ logo downloaded once and cached; window icon + sidebar branding.
- Sidebar navigation across all modules.

**Modules**
- **📊 Dashboard** — home screen: network, your mining (today / 7 days / 30 days), profitability summary, market, and quick access to every module.
- **⛏️ Mining Tracker** — rewards received on a transparent (t1) address per day or date range, summary cards, CSV export, address history, calendar picker; plus a live pool-side stats panel (balance, paid, hashrate, workers) for any t1 address.
- **💰 Profitability** — revenue, electricity, pool fee, profit per day; price scenarios; break-even BTCZ price; hardware ROI. Inputs remembered.
- **🌊 Pool Explorer** — on-chain pool distribution via block `minedBy`, live pool stats, expected earnings for your hashrate, and a known-pools directory (fee, payout, min pay, status).
- **🌐 Network Explorer** — network stats and latest blocks with miner attribution.
- **📈 History** — monthly mining history, this/last month comparison, projection (1/3/6/12 months), and snapshot-based alerts (difficulty change, new rewards).

**Live pool APIs (3 formats supported)**
- z-nomp (`/api/stats`, `/api/worker_stats`) — SW Groupe, Dark Fiber Mines.
- zpool/yiimp (`/api/currencies`) — zpool.ca.
- Miningcore (`/api/pools/{id}`, `/api/pools/{id}/miners/{address}`) — HimPool, HimPool (solo).

**Data sources**
- `explorer.btcz.rocks` (Insight) for network, blocks and miner attribution.
- `explorer.getbtcz.com` for address transactions, with btcz.rocks fallback.
- CoinGecko for BTCZ price (EUR + USD).

### Fixed
- Corrected the BitcoinZ hashrate model: BTCZ is Equihash 144,5 (Sol/s); difficulty → hashrate uses the `2^13` constant, not `2^32`. The network hashrate now matches the node value.
- Address transactions on btcz.rocks now use the correct endpoint `/api/txs?address=` with `limit`/`offset` (was `/addr/{addr}/txs` with `from`/`to`).
- Price cards no longer clip the currency label.
- `run_btcz.sh` creates the virtualenv and installs dependencies on first launch, and rejects the Windows Microsoft Store Python stub.

[1.0.0]: https://github.com/RGBTCZ/BTCZ-Tools/releases/tag/v1.0.0
