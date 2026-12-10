# Roll a Rock

Roll for cute rock characters, earn coins from them every second, and race your best rock down a giant hill every 15 minutes.

## Running it

1. In PowerShell, inside this folder: `.\rojo.exe serve`
2. In Roblox Studio: open your place, then **Plugins → Rojo → Connect**
3. Press **Play**

To get the newest code: stop Rojo (Ctrl+C), run `git pull`, then run `.\rojo.exe serve` again.

## How the game works

- **Rock Rollers** (in a row in front of spawn): press **E** (or **X** on a controller) to roll. Pricier rollers have better odds, shown on the front of each machine:
  - Rock Roller: 10 coins
  - Shiny Roller: 100 coins (no Commons)
  - Crystal Roller: 1,000 coins (Rare or better)
  - Cosmic Roller: 10,000 coins (Epic or better)
- **Rocks earn coins every second.** Rarer rocks earn more.
- **Your best rock follows you around** as a pet.
- **My Rocks**: click the button, or press **Q** / **Y** on a controller (**B** closes it).
- **The Great Rock Roll**: every 15 minutes, everyone's best rock races down the hill. Steer with **A / D**, the **left stick**, or the on-screen arrows on phones. The top 3 win coins, and 1st place gets a Race Win on the leaderboard.
- **The map** (grassy valley, lake, trees, mountains, terrain under the race hill) is built by `src/server/Map.luau` when the game starts, so you only see it after pressing Play.

## Where things are

| File | What it does |
|---|---|
| `src/shared/Config.luau` | Roller prices and odds, race timer, rewards. **Change numbers here to tune the game.** |
| `src/shared/RockData.luau` | Every rarity and rock character. Add new rocks here. |
| `src/server/RollMachine.luau` | The Rock Roller machines |
| `src/server/Map.luau` | Terrain, trees, lake and mountains |
| `src/server/Race.luau` | The hill and the race |
| `src/server/PlayerData.luau` | Coins, rocks, saving |
| `src/server/Pets.luau` | The rock that follows you |
| `src/client/Hud.luau` | Everything on screen |
| `src/client/RaceClient.luau` | Steering during the race |

## Saving

Saving only works after you publish the game and turn on
**Game Settings → Security → Enable Studio Access to API Services**.
Until then, progress resets each time you press Play.
