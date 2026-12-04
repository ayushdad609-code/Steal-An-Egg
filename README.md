# Steal An Egg

For a new Codex session, start with [the project handoff](HANDOFF.md) and [the cloud setup guide](CLOUD_SETUP.md).

The Roblox playtest has four player bases, Whispering Meadow, and Obsidian Cavern. Each biome has one wild egg and its own Guardian. Grab an egg, escape across that biome’s blue line, and place it in a nest in your base to hatch a chick and earn Cash. The shield button starts a 60-second timer. Each base has three nests.

| Wild egg | Carry slowdown | Hatch time | Hatch award | Online income |
| --- | --- | --- | --- | --- |
| Meadow Egg | 20% | 30 seconds | $25 | $1/min |
| Speckled Egg | 28% | 45 seconds | $60 | $2/min |
| Obsidian Egg | 32% | 60 seconds | $100 | $4/min |

The first wild egg in Whispering Meadow is a Meadow Egg. After a player nests an egg from that biome, its replacement has a 25% chance to be Speckled. The crystal arch across the plaza leads to Obsidian Cavern, where a faster Guardian protects an Obsidian Egg. Eggs returned by either Guardian, death, or disconnect keep their type.

## Build and open in Studio

Install the pinned Rojo and Wally versions with Rokit or your existing tool manager.

```sh
wally install
rojo build default.project.json -o StealAnEgg.rbxlx
```

Open the generated place in Roblox Studio. To edit live with the Rojo Studio plugin, run `rojo serve` after installing dependencies. The world is created when the server starts.

Studio uses ProfileStore's in-memory Mock by default. It supports a rejoin in the same running server, but its data disappears on server shutdown. To test saving across server restarts, publish a separate test place, enable Studio access to API services there, and set the Workspace Boolean attribute `UsePersistentPlaytestData` to true in that place before starting the server. Published servers use the persistent store.

## Playtest checklist

Use **Server & Clients** with two clients. Capture relevant server and client Output. Repeat close races with simulated latency.

The local route guide points new players to the Meadow egg and their first incubation. It also guides any carrier to the safe line during a chase and to the nearest available nest at their base. In the Device Simulator, check that the guide moves to the new target after pickup, clears after death or another player's pickup, and steps aside near interaction prompts.

| Scenario | Expected result |
| --- | --- |
| Two players activate the same egg prompt | One player carries it and slows down. The Guardian chases that player. |
| Two players grab eggs from different biomes | Both Guardians chase independently. Crossing one safe line or being caught leaves the other raid active. |
| Carrier reaches the blue line | The Guardian turns back and the HUD directs the carrier to their base. The player stays slowed until placement. |
| Guardian catches the carrier, carrier resets, or carrier disconnects | Carry clears, one wild egg appears in the Meadow, and the Guardian returns home. A caught player sees a message explaining where the egg went. |
| Carrier tries another player's nest or an occupied nest | Ownership stays with the carrier. |
| Carrier places the egg in a free nest on their base | The nest starts incubation at the egg’s listed time, walk speed returns, and one wild egg respawns. |
| Incubation reaches its deadline | A chick of the matching type appears, cash increases by its hatch award, and the owner sees hatch feedback. |
| Player activates their shield | The HUD counts down from 60 seconds. The button cannot extend an active shield. |
| Player returns before or after the hatch deadline | The incubation resumes or resolves once. A hatch already awarded does not pay again. |

Watch a live hatch from the nest. Nearby clients should see a short shell burst and the Meadow Chick hop once. Reduced-motion clients and players loading saved chicks should see the seated model.

## PvP playtest

An opponent can steal an incubating egg while the base shield is down. The original nest stays reserved and incubation pauses. The owner can get close and use **Recover egg**. A reset or disconnect before deposit also returns the egg and resumes incubation.

| Scenario | Expected result |
| --- | --- |
| Try to steal while the owner’s shield is active | The egg remains in its nest. |
| Two opponents try to steal the same egg | Only one carries it. The owner sees an alert. |
| A bystander tries to recover the egg, then the nearby owner tries | The owner alone returns the egg and resumes its timer. |
| The thief places the stolen egg in a free nest at their own base | A pending message shows until the saved transfer arrives. The remaining hatch time resumes in the thief’s nest. |
| Either player disconnects during delivery | Rejoin and verify one egg of the original type and one eventual hatch award for the thief. If a server shuts down before sending a saved transfer, the sender profile retries on its next load. |

A delayed delivery can move a hatched chick out of its display nest to make room. The chick stays in the saved collection.

## Chick earnings

Each hatched Meadow Chick earns $1 per minute online, each Speckled Chick earns $2, and each Obsidian Chick earns $4. Offline earnings use half the chick’s rate for up to the most recent eight hours away. An egg that hatches offline starts earning at its hatch deadline. Chicks kept in the collection also earn.

The HUD shows the current rate and any whole-dollar offline credit on rejoin. Cash, the last settled time, and fractional earnings are saved together. Older profiles start tracking income on their first join with this build.

Use **Store chick** at one of your hatched nests to free the slot for another egg. Stored chicks stay in your collection, keep earning at the same rate, and count toward the total on the HUD. A rival can steal an incubating egg, while only the nest owner can store a hatched chick.

Open **Egg Codex** below the HUD to see the three egg types, their biomes and rewards, and the number of each chick you own. Each type is discovered on its first hatch, including hatches resolved when you rejoin. Stored chicks still count. In the Device Simulator, check that the list scrolls on a short screen and discoveries update while the Codex is open.

To check in Studio, hatch a chick and stay in the server for one minute to see $1 in passive income. Leave for two minutes and rejoin the same running server with the same identity to see $1 in offline income. Rejoin again immediately and check the balance remains steady.

## Speed upgrades

Use **Upgrade speed** at the green pad in your base. The three levels cost $50, $100, and $175 in Cash and each adds one stud per second. Carrying still applies the egg’s slowdown to your upgraded speed. The purchased level survives respawn and rejoin.

After buying a level, check that the pad offers only the next level and that the final level closes the offer. Buy an upgrade while carrying, then place the egg to verify that full upgraded speed returns.

## Developer product receipts

The server can fulfill one configured cash product. Set the Workspace number attributes `CashDeveloperProductId` and `CashDeveloperProductAward` to the actual product ID and its whole Cash award before testing a sale. The current build has no product configured or purchase UI.

The receipt handler records the purchase ID and cash grant in the same ProfileStore save. It acknowledges saved receipts on repeat delivery and leaves unknown receipts, unavailable profiles, and in-memory saves pending. Previously sold product IDs must remain mapped until outstanding receipts are resolved. [Roblox developer products](https://create.roblox.com/docs/production/monetization/developer-products)
