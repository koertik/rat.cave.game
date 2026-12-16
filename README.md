# Cave Tile Game (Roblox Studio)

A procedural cave-crawler: start on a single entrance tile, walk to any open edge,
and pick 1 of 3 randomly offered tiles to expand the cave. The camera switches to a
top-down overview of the whole map while you choose, then back to the default
Roblox camera. Place all **50 tiles** — the final tile is always the end goal
(treasure). Along the way: enemy ambushes, traps, spawners (swordsman / archer /
bomber), a bridge over a pit, and cute animals to rescue for a score multiplier.

**The game is fully playable right now with placeholder models** (everything is
built from code in `PlaceholderFactory.lua`). Real 3D models can be swapped in
later without touching game logic — see "Using real models" below.

## Install

### Option A: Rojo (recommended)
1. Install the Rojo plugin in Roblox Studio.
2. `rojo serve` (or the Rojo plugin "Connect") at this folder, then Start Server.

### Option B: Manual
Copy the scripts into a blank place:
- `src/shared/*` → `ReplicatedStorage/Shared`
- `src/server/*` → `ServerScriptService/Server` (Main must be a **Script** named `Main`)
- `src/client/*` → `StarterPlayer/StarterPlayerScripts/Client` (must be **LocalScripts**)

## How to play
- Walk to the glowing open edge of any tile → overview camera opens with 3 tile choices.
- Click a tile to place it → camera returns to first person.
- Pick your class on join: **Knight** (melee tank), **Ranger** (fast archer), **Medic** (healer).
- Click (activate tool) to attack. Enemies also hunt the villager NPCs.
- Save animals by touching them: each one raises the global score multiplier by +0.5x.
- After the 50th tile is placed, touch the golden treasure on the end tile to win.

## Project layout
```
src/shared/    Constants, TileDefinitions, EnemyDefinitions, ClassDefinitions (pure data, client+server safe)
src/server/    Main (bootstrap+loops), TileSystem, EnemySystem, AnimalSystem, NpcSystem, ClassSystem, CombatServer, PlaceholderFactory, GameState
src/client/    CameraController, TileChoiceUI, ClassSelectUI, Hud
```

## Adding content
- **New tile type:** add an entry in `shared/TileDefinitions.lua`, then add its
  placement effect in `server/TileSystem.lua` (`PlaceTile`) and its look in
  `server/PlaceholderFactory.lua` (`CreateTile`).
- **New enemy:** add an entry in `shared/EnemyDefinitions.lua`; spawners reference
  enemies by kind id (`spawner_<kind>` tile id spawns `<kind>`).
- **New class:** add an entry in `shared/ClassDefinitions.lua` and a tool look in
  `PlaceholderFactory.CreateTool`.

## Using real models later
Replace the bodies of the `Factory.Create*` functions in
`server/PlaceholderFactory.lua` with clones of your real models. Keep these
conventions so the logic keeps working:
- Models must contain a `Humanoid`, and a `PrimaryPart` (or `HumanoidRootPart`).
- Set `Faction` attribute on models: `"player"` / `"enemy"` / `"npc"` / `"animal"`.
- Tiles are `Model`s named `Tile_<type>_<gx>_<gz>` with optional `Wall_<dir>`
  children, and special detectors named `TrapDetector`, `PitDetector`,
  `TreasureDetector`, `Spawner` (plus `SpawnerKind` attribute on the tile).
