# Build A Cash Empire (BACE) — Core Architecture Portfolio

A modular, server-authoritative **Luau** codebase powering a multi-plot Roblox Tycoon game. This repository showcases clean service separation, safe data persistence, monetization handling, dynamic UI, and client-server communication.

> **Note:** Only core architectural scripts are included here for portfolio demonstration. Map assets, Toolbox items, and repetitive per-object scripts are intentionally omitted.

---

## Repository Structure

```text
├── Server/
│   ├── MasterScript.luau            # Entry point initializing all core services
│   ├── PlayerCollision.luau         # CollisionGroup assignment for characters
│   └── Modules/
│       ├── DataService.luau         # DataStore saving/loading, auto-save, plot claiming
│       ├── TycoonService.luau       # Multi-plot setup, cash collection, plot release/reset
│       ├── ButtonService.luau       # Single-script attribute-driven button & dependency system
│       ├── MonetizationService.luau # Gamepasses, Developer Products, Auto-Collect loop
│       └── RebirthService.luau      # Scaling rebirth costs, server validation, progression reset
└── Client/
    ├── ShopClient.luau              # Config-driven Shop UI with live Robux prices & Tween animations
    └── SoundClient.luau             # Centralized client-side SFX & background music handler
```

---

## Key Technical Highlights

### Modular Server Architecture
* Centralized bootstrap (`MasterScript`) orchestrating five specialized `ModuleScripts` (`DataService`, `TycoonService`, `ButtonService`, `MonetizationService`, `RebirthService`) with clear separation of concerns.

### Safe Data Persistence (`DataService`)
* `pcall`-wrapped `DataStoreService` loading and saving with a **`DataLoaded` guard** to prevent overwriting player progress if loading fails.
* Includes save debouncing (`isSaving`), a 5-minute auto-save loop, and a `game:BindToClose` handler to protect data on server shutdown.
* Custom plot-based respawning (`CharacterAdded` + `PivotTo`) without relying on Roblox `Teams`.

### Attribute-Driven Button & Dependency System (`ButtonService`)
* Single-script handler managing standard purchases, scaling Rebirth buttons, and Gamepass buttons across all plots using Roblox Attributes (`Price`, `Object`, `Dependency`, `ButtonType`, `GamepassId`).
* Supports multi-dependency unlocking, real-time affordability color feedback, session-level Gamepass ownership caching, and automatic signal cleanup on `Destroying` to prevent memory leaks.

### Monetization & Reactive Shop UI (`MonetizationService` + `ShopClient`)
* Server-side `ProcessReceipt` handling for Developer Products and retry-protected `UserOwnsGamePassAsync` checks with player attribute replication (`HasDoubleCash`, `HasAutoCollect`).
* Config-driven `ShopClient` that dynamically builds shop cards, fetches live Robux pricing via `GetProductInfoAsync`, reactively updates `OWNED` states via `GetAttributeChangedSignal`, and animates interactions with `TweenService` and `UIScale`.

### Multi-Plot Management & Collision (`TycoonService` + `PlayerCollision`)
* Automatically clones and aligns plot templates, applies per-plot accent colors, and cleanly restores released plots via an `EmptyPlots` cache when players leave.
* Assigns characters and dynamically added descendants to a `CollisionGroup` (`PlayersGroup`) using the modern `BasePart.CollisionGroup` API.
