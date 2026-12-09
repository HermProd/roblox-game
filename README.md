# Roll a Rock

Roll for cute rock characters, earn coins from them every second, and race your best rock down a giant hill every 15 minutes.

## Running it

1. In PowerShell, inside this folder: `.\rojo.exe serve`
2. In Roblox Studio: open your place, then **Plugins → Rojo → Connect**
3. Press **Play**

To get the newest code: stop Rojo (Ctrl+C), run `git pull`, then run `.\rojo.exe serve` again.

## How the game works

- **Rock Roller** (in front of spawn): press **E** to pay 10 coins for a random rock.
- **Rocks earn coins every second.** Rarer rocks earn more.
- **Your best rock follows you around** as a pet.
- **The Great Rock Roll**: every 15 minutes, everyone's best rock races down the hill. Steer with **A / D**. The top 3 win coins, and 1st place gets a Race Win on the leaderboard.

## Where things are

| File | What it does |
|---|---|
| `src/shared/Config.luau` | Prices, race timer, rewards. **Change numbers here to tune the game.** |
| `src/shared/RockData.luau` | Every rarity and rock character. Add new rocks here. |
| `src/server/RollMachine.luau` | The Rock Roller machine |
| `src/server/Race.luau` | The hill and the race |
| `src/server/PlayerData.luau` | Coins, rocks, saving |
| `src/server/Pets.luau` | The rock that follows you |
| `src/client/Hud.luau` | Everything on screen |
| `src/client/RaceClient.luau` | Steering during the race |

## Saving

Saving only works after you publish the game and turn on
**Game Settings → Security → Enable Studio Access to API Services**.
Until then, progress resets each time you press Play.
