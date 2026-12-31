# Sneeze Simulator (working title)

## The idea
Sniff pepper, charge up a ridiculously big sneeze, and blast yourself across the map. The farther you fly, the more you earn. Your sneeze also knocks other players around.

**Pitch:** "Sneeze so hard you fly."

**Tone:** loud, silly, bouncy. Giant noses, ragdolls, screen shake.

## Core loop
1. Stand near pepper and sniff to fill the sneeze meter.
2. Aim and release: ACHOO.
3. Fly, ragdoll and land. Distance becomes coins.
4. Spend coins on upgrades.
5. Sneeze farther and unlock new zones.

One round should take 10-20 seconds.

## Features

### Version 1 (build this first)
- One map: a long runway with distance markers
- Sniff, charge, aim and sneeze
- Coins based on distance
- Upgrades: lung size (power), sniff speed, coin bonus
- Knockback on nearby players, with a safe spawn area
- Saved progress
- Distance leaderboard
- Works on phone, with large buttons
- Two purchases: 2x Coins pass and Mega Sneeze

### Version 2 (only if people come back)
- New zones: Kitchen, City, Moon
- Nose shapes, snot trails and sneeze sounds
- Daily reward
- Pepper types with different effects (ghost pepper = fire sneeze)
- Rebirth: reset progress for a permanent multiplier
- Server event: Allergy Season, where everyone sneezes at random

## Things to sell
Prices are starting guesses in Robux.

| Item | Type | Price | Effect |
|---|---|---|---|
| 2x Coins | Permanent pass | 199 | Doubles coins earned |
| Auto Sniff | Permanent pass | 149 | Meter fills by itself |
| Golden Nose | Permanent pass | 299 | Cosmetic plus a small power boost |
| Mega Sneeze | Repeat purchase | 49 | Launches everyone in the server outside the safe area |
| Super Pepper | Repeat purchase | 25 | Next sneeze is 5x power |
| Snot trails | Permanent pass | 79 | Cosmetic only |

**Rules**
- The game stays fun without paying.
- No loot boxes at launch.
- Suggest the specials often: always-visible buttons, a billboard, and a card about once a minute after a landing.
- No fake countdowns or fake discounts. A card never covers an aim, closes with one tap, and only shows what can be bought right then.
- Mega Sneeze has a server-wide cooldown so it can't be spammed. The game blocks the purchase prompt during the cooldown.

## Build notes for Claude Code
- The builder is a complete beginner. Explain each step in plain language.
- Build one feature at a time and test it in Studio before the next.
- The server decides distance, coins and purchases. Never trust the player's device.
- Save data with DataStoreService and handle failed saves.
- Grant repeat purchases through ProcessReceipt, exactly once each.
- Keep all prices and balance numbers in one config file.
- Check current Roblox documentation before writing purchase or publishing code.

## First steps
1. Install Roblox Studio and Claude Code.
2. Connect them using Studio's MCP server (follow Roblox's current setup guide).
3. Put this file in the project folder.
4. Tell Claude Code: "Read sneeze-simulator.md. Build only the sniff and sneeze mechanic, then show me how to test it."

## Is it working?
Before adding Version 2, check:
- Do players sneeze more than a few times before leaving?
- Do any of them come back the next day?
- Has anyone bought anything?

If not, fix the fun of the sneeze first.