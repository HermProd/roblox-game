# Roll a Rock

Roll for cute rock characters, earn coins from them every second, and race your best rock down a giant hill every 15 minutes.

## Running it

1. In PowerShell, inside this folder: `.\rojo.exe serve`
2. In Roblox Studio: open your place, then **Plugins → Rojo → Connect**
3. Press **Play**

To get the newest code: stop Rojo (Ctrl+C), run `git pull`, then run `.\rojo.exe serve` again.

## How the game works

- **Rock Rollers** (in a circle around the fountain plaza in the middle of the map, with the Mutation Station on the opposite side): press **E** (or **X** on a controller) to roll, or **R** (D-pad up) to **roll 3 at once**. Pricier rollers have longer, fancier reveal animations. **Each roller has its own rocks** (none are shared), and its odds are on the sign beside it. A rock earns its rarity's coins times its roller's multiplier, so even the Commons get better with each roller:
  - Rock Roller: 50 coins, x1 (Common to Epic)
  - Shiny Roller: 5,000 coins, x4 (Common to Epic)
  - Crystal Roller: 200,000 coins, x16 (Common to Legendary)
  - Cosmic Roller: 10,000,000 coins, x64 (Common to Mythic)
- **Rocks only earn coins while mining on your plot.** Rarer and mutated rocks mine more.
- **Game passes** (`Config.Passes`; paste each pass ID there): Starter Bundle (5,000 coins + 3 Shiny Roller rolls, once), Double Coins, Auto Roll (press **T** at a roller), Lucky (Rare and rarer rocks 1.5x as likely) and the Golden Mine Slot (an extra slot by your plot's entrance that mines 25% faster). The shop shows the real prices from Roblox.
- **Coin packs** (`Config.CoinPacks`, Developer Products): 5 packs that give minutes' worth of your mining income (with a minimum), so they grow as you do.
- **Offline earnings**: while you're away, your mining rocks keep going at half speed for up to 8 hours. The coins wait in your minecart (`Config.OfflineEarnings`).
- **Daily rewards** (`Config.DailyRewards`): a 7-day streak of coins and free rolls. Pops up when you join; miss a day and it starts over.
- **Friend boost**: +5% coins for each Roblox friend in the same server, up to +50% (`Config.FriendBoost`).
- **Sell Station** (the striped market stall on the plaza): sell rocks you don't need for **30% of their roller's roll price**, or **45% if mutated** (`Config.SellFraction`, `Config.MutatedSellFraction`). Sell one, all of one kind, or **Sell All Rocks** (asks to confirm). Rocks mining on your plot are never sold.
- **Your own plot**: the 8 plots form a ring around the rollers and Mutation Station in the middle, and you spawn at yours (**My Plot** / **Go to Rollers** button on the left). Up to 10 mine slots: you get one more each plot level. Plots look like little mineshafts. Put a rock in a slot and it swings a pickaxe, mining its coins/sec nonstop; the gold piles up in your **minecart**, so walk into the cart right of the walkway to grab the coins. Upgrade **Mining Speed** (up to level 30) at the board left of the walkway; press **R** / **Y** there to level up your plot. The Rock Index bonus and Double Coins boost mining. Set the game's **Max Players to 8** (Creator Hub > your game > Places > Configure Place).
- **Plot customization** (**Customize** button on the left; lists and prices in `src/shared/Customize.luau`):
  - **Decorations**: buy them, then **Place** them anywhere on your plot (click to place, **R** rotate, **Q** done; on phones tap then press Place). **Pick Up / Move** puts them back in your inventory. Some are unlocked by playing (race wins, discovering rocks).
  - **Themes**: Classic, Crystal Cavern, Frozen Mine, Lava Forge, Haunted Mine, Gold Rush, Space Mine. They change the floor, walls, wood and ore, and add extras (snow, lava cracks, graves, planets...).
  - **Skins**: minecart, pickaxe (your mining rocks swing it) and nuggets (what flies into the cart).
  - **Style** (free): plot color, banner icon and lantern color.
  - **Plot levels** (1-10, costs 100 up to 5B): at level 1 your plot is a small pocket dug into solid rock by the entrance. Every level unlocks one more mine slot and blasts away more rock (explosions, flying rubble, confetti) so your plot grows, and adds something new: gold stars on the entrance, torches, party lights, crystals, a drilling rig, glowing ore veins, gold trim, a giant crystal, a golden statue, and light beams at max level. Also more decoration slots, up to +50% mining, and better themes.
- **Likes**: press **E** at someone's plot entrance (or use the **Visit** button) to like it, once a day per plot. The **Top Plots** board on the plaza shows the most-liked plots, and every hour the most-liked plot in the server wins **Plot of the Hour** (a crown on its sign and free coins).
- **Mutation Station** (the glowing cauldron right behind the rollers): put in 5 of the same rock, get 1 back. 35% Golden (3x coins), 10% Rainbow (10x coins), 55% no mutation.
- **24 rocks** to collect, 5 to 7 per roller.
- **The map**: a compact valley: the plaza in the middle, the ring of plots, trees, flowers and mushrooms between the plots, and rocky mountains right behind the plots as the border (with an invisible wall).
- **Weather**: every 8 minutes, for 1 minute, it rains, snows, storms (dark clouds, wind, lightning) or (rarely) stars fall. Every roll during weather has a 1% chance of its exclusive mutation: Rain = Dewdrop (2x), Snow = Frosty (3x), Thunderstorm = Electric (5x), Starfall = Starstruck (12x). Add audio IDs to `WeatherSounds` in Config for rain/thunder/wind sounds.
- **Night event**: every 10 minutes the sky fades to a starry night for 3 minutes and the **shiny pebble hunt** begins: glowing pebbles appear around the map. Walk into them for coins (Shiny Pebble, Shiny Gem, or a rare Golden Nugget).
- **Quests sidebar** (button on the right, **F** or **LB**): 3 daily quests (new ones every day at midnight UTC) and a free Crystal Roller roll for finishing all 3.
- **Gifts** (button above the coins, or **LT**): playtime gifts at 5, 15, 30 and 60 minutes.
- **Shop** (or **RT**): Double Coins game pass, doubles coins per second forever.
- **Rock Index** (**G** or **RB**): every rock in Normal, Golden and Rainbow. Each complete row gives +5% coins forever.
- **My Rocks**: click the button, or press **Q** / **Y** on a controller (**B** closes menus).
- **The Great Rock Roll**: every 15 minutes, everyone is teleported to the race hill (hidden far from the map the rest of the time) and their best rock races down it, then they're sent back. Steer with **A / D**, the **left stick**, or the on-screen arrows on phones. You have **20 seconds** to reach the bottom (timer on screen); anyone who doesn't make it gets no coins. The top 3 win coins, and 1st place gets a Race Win on the leaderboard.
- **The map** is built by `src/server/Map.luau` when the game starts, so you only see it after pressing Play.
- **Music**: add Roblox audio IDs to `MusicIds` in `src/shared/Config.luau`.

Rough pacing: Shiny Roller after about 5-10 minutes, Crystal after about 15-35 minutes, Cosmic after about 1.5-2.5 hours.

## Where things are

| File | What it does |
|---|---|
| `src/shared/Config.luau` | Roller prices and odds, how many mine slots, race rewards, music. **Change numbers here to tune the game.** |
| `src/shared/RockData.luau` | Every rarity, rock character and mutation. Add new rocks here. |
| `src/server/RollMachine.luau` | The Rock Roller machines |
| `src/server/Map.luau` | Terrain, the mountain border, trees, flowers and lighting |
| `src/server/MutationStation.luau` | The Mutation Station cauldron |
| `src/server/Pebbles.luau` | Shiny pebble hunt (at night) |
| `src/client/DayNight.luau` | Fades the sky between day and night |
| `src/server/Quests.luau` | Daily quests and playtime gifts |
| `src/server/RockModel.luau` | How each rock character looks (face and accessories) |
| `src/client/Sidebar.luau` | The Quests & Gifts sidebar |
| `src/client/IndexUI.luau` | The Rock Index screen |
| `src/client/Reveal.luau` | The roll / mutation reveal animation |
| `src/client/Music.luau` | Background music and the music button |
| `src/server/Race.luau` | The hill and the race |
| `src/server/SellStation.luau` | The Sell Station stall and selling rocks |
| `src/client/SellClient.luau` | The Sell Station screen |
| `src/server/Friends.luau` | The friend boost |
| `src/server/Hub.luau` | The plaza in the middle: fountain, golden statue, walkways, where the rollers and Mutation Station go |
| `src/server/Plots.luau` | Mineshaft plots, mine slots, pickaxes, Mining Speed, the minecart |
| `src/client/PlotClient.luau` | Rock picker, mining animation, My Plot button |
| `src/server/Weather.luau` | Picks the weather and its roll mutation |
| `src/client/Weather.luau` | Rain, snow, lightning and starfall on screen |
| `src/server/PlayerData.luau` | Coins, rocks, saving |
| `src/client/Hud.luau` | Everything on screen |
| `src/client/RaceClient.luau` | Steering during the race |

## Setting up the Double Coins game pass

1. Publish the game (File > Publish to Roblox).
2. Go to create.roblox.com > Creations, click your game, then **Monetization > Passes**.
3. Click **Create a Pass**, name it "Double Coins", and save.
4. Open the pass, go to **Sales**, turn on **Item for Sale**, set the price to 5 Robux, and save.
5. Copy the pass ID (the number in the page address) and put it in `src/shared/Config.luau`:
   `DoubleCoinsPassId = 123456789,`

In Studio, buying it is a free test purchase, so you can try it safely.

## Saving

Saving only works after you publish the game and turn on
**Game Settings → Security → Enable Studio Access to API Services**.
Until then, progress resets each time you press Play.

## Pacing

Numbers were tuned with a simulation of a player who always buys the best-value upgrade: the second roller in about 5 minutes, the Crystal Roller in about 20, the Cosmic Roller in about 1.5-2 hours, and everything maxed in about 10-12 hours of perfect play (real players take much longer). Early costs are low so the first minutes feel fast; later costs grow faster than income.

## Pets

- Two **Pet Rollers** on the plaza: the Pet Roller (10,000 coins) and the Gem Pet Roller (200,000 coins, better odds).
- Each roller has its own 25 pets (5 each of Common, Rare, Epic, Legendary and Mythic): cave critters in the Pet Roller and stronger jewel creatures in the Gem Pet Roller. Pet list and odds: `src/shared/PetData.luau`, models: `src/shared/PetModels.luau`.
- Roll 1 (E / X), roll 3 (R / D-pad up), or Auto Roll (T / Y, with the Auto Roll pass). A capsule drops in, shakes and pops open to show your pet.
- The Index has a Pets page showing every pet you've found.
- You can hold up to 10 pets. Sell extras at the **Sell Station** (Pets tab).
- Equip one pet in the **Pets** menu: it follows you and boosts all your coin income.
- Admin: `/pet <player> <pet name>` gives a pet.
