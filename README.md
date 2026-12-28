# Build A Cash Empire (BACE)

Core server and client scripts for a multi-plot Roblox Tycoon game. Only the main system scripts are included here (map models and per-object scripts are left out).

## Structure
- `Server/MasterScript.luau` — starts the main services
- `Server/PlayerCollision.luau` — puts players in a CollisionGroup
- `Server/Modules/DataService.luau` — DataStore save/load, auto-save, plot claiming & respawning
- `Server/Modules/TycoonService.luau` — 8-plot setup, plot colors, cash collector, plot reset on leave
- `Server/Modules/ButtonService.luau` — attribute-based buttons (cash, rebirth, gamepass) + dependency unlocking
- `Server/Modules/MonetizationService.luau` — gamepasses, dev products (`ProcessReceipt`), auto-collect loop
- `Server/Modules/RebirthService.luau` — scaling rebirth cost & multiplier rewards
- `Client/ShopClient.luau` — shop UI with live Robux prices and button tween animations
- `Client/SoundClient.luau` — plays background music and client sound effects

## Main Features
- **Data saving (`DataService`):** `pcall` wrapped DataStore calls, `DataLoaded` check so failed loads don't overwrite saves, 5-minute auto-save, and `BindToClose`.
- **Single-script buttons (`ButtonService`):** Handles all purchase, rebirth, and gamepass buttons via Attributes (`Price`, `Object`, `Dependency`, `ButtonType`, `GamepassId`), updates button colors with player cash, and disconnects signals when a plot is destroyed.
- **Monetization & Shop (`MonetizationService`, `ShopClient`):** Checks gamepasses with retries, replicates ownership via attributes, fetches live prices with `GetProductInfoAsync`, and prompts purchases directly from the shop UI.
- **Multi-plot system (`TycoonService`):** Clones and aligns plot templates, applies accent colors per plot, and restores plots from an `EmptyPlots` folder when players leave.
