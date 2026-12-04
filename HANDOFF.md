# Steal An Egg handoff

## Project description

Steal An Egg is an original, mobile-oriented Roblox game. Players raid a wild egg from Whispering Meadow or Obsidian Cavern, outrun a Guardian with a carry slowdown, incubate the egg in a nest at one of four player bases, and hatch a chick. Chicks pay a one-time hatch award and produce passive Cash. An unshielded nest can be raided by another player. Stored chicks continue to earn and leave a nest open for the next egg.

## Copy-ready context for the new Codex task

Continue my existing Steal An Egg Roblox game in the Steal An Egg cloud environment. Work from the source at the repository root. Read this handoff, README.md, CLOUD_SETUP.md, and the original design brief in design/ before editing. The PDF is a design reference and roadmap. Build from the current project and use my messages to decide what enters scope.

Use the [awesome-gamedev-agent-skills repository](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) for development guidance. Start with its router and load the relevant Roblox skills for each task, such as Roblox Luau, Networking, DataStores, UI, Simulator Economy, or Studio Workflow.

The game uses Rojo, Wally, strict Luau, and ProfileStore. Preserve server authority over egg ownership, incubation, the economy and receipts. The implemented loop has four bases, two independently running Guardians, three egg types, nest storage, shielded PvP theft and recovery, saved speed upgrades, passive and offline earnings, the onboarding route, hatch effects, and an Egg Codex. See the completed work and tuning below.

For Roblox Open Cloud work, follow CLOUD_SETUP.md. The example contains placeholders for the Universe ID and Place ID. Use the existing Open Cloud key from Personal vault and verify the Roblox target before a publish. The user is working from a phone.

For Tripo work, begin with a read-only balance request. Use the Personal vault environment variable named Tropo, with a capital T, as the bearer credential for GET https://openapi.tripo3d.ai/v3/account/balance. Keep credentials in the selected environment. Report API connectivity and available credits before running a generation job.

The first proposed 3D asset is one original low-poly Obsidian Guardian. Design it as a chunky dark obsidian creature with glowing teal eyes, broad shoulders and teal crystals on its back. Use a readable silhouette and a neutral pose. Prepare a GLB or FBX preview and check size, triangle count and textures for Roblox. Pick up from the existing placeholder and preserve chase and collision behavior during integration.

The GitHub repository ayushdad609-code/Steal-An-Egg contains the project at its root. The handoff ZIP remains available as the earlier snapshot. A live Roblox publish is a separate action.

## Completed work

| Area | Current implementation |
| --- | --- |
| Project | Rojo place mapping, Wally dependencies, Rokit tool pins, strict Luau, and modular client and server code. |
| World | Four assigned player bases with three nests each. Whispering Meadow and Obsidian Cavern meet at the safe plaza. Each biome has its own wild egg, safe line, and sleeping or chasing Guardian. |
| Egg ownership | Server validates distance, base ownership, session readiness, nest vacancy, shielding and one carrier per egg. A catch, death or disconnect clears carry and returns the egg. |
| PvP | An incubation can be stolen when its owner is unshielded. Incubation pauses and its original nest stays reserved. The nearby owner can use Recover egg. A successful deposit saves an idempotent transfer before delivery to the thief. |
| Collection | Store chick frees a nest and keeps the chick earning. The Egg Codex shows the three egg types, biomes, rewards and the number of each chick owned. |
| Progression | Three saved speed levels cost $50, $100 and $175 in game Cash. Each adds one stud per second. Egg-specific slowdown still applies. |
| Economy | One hatch award, ongoing passive earnings, and automatic offline earnings at half rate for the most recent eight hours away. Cash, elapsed time and fractional earnings save together. |
| Onboarding and feedback | Objective beam and markers for pickup, escape and nest placement. Hatch reveals use original placeholder Roblox chick models, a local shell burst and a hop. Reduced-motion settings suppress the animation. |
| Receipts | Server records a configured fixed-Cash developer-product grant and its purchase ID in the same ProfileStore save before acknowledging it. Live product configuration and Roblox receipt testing are pending. |

## Tuning in the current build

| Egg | Origin | Carry slowdown | Hatch time | Hatch award | Online earnings |
| --- | --- | --- | --- | --- | --- |
| Meadow | Whispering Meadow | 20% | 30 s | $25 | $1/min |
| Speckled | Whispering Meadow | 28% | 45 s | $60 | $2/min |
| Obsidian | Obsidian Cavern | 32% | 60 s | $100 | $4/min |

The first Meadow-area egg is common. After a wild Meadow-area egg is nested, its replacement has a 25% chance to be Speckled. A return retains the egg type. The base shield lasts 60 seconds. Meadow and Cavern Guardians chase at 15 and 16.8 studs per second respectively.

## Files and verification

- The repository root is the Rojo project. Install the pinned tools in rokit.toml, then run wally install and rojo build default.project.json -o StealAnEgg.rbxlx.
- build/StealAnEgg.rbxlx is the ready-to-open Roblox place. README.md includes Studio instructions and the playtest checklist.
- design/ contains the original design brief PDF.
- Run python3 checks/run_checks.py with a standalone Luau interpreter on PATH. Pass --luau and the interpreter path if needed. These checks execute the project modules against simulated Roblox services.
- Wally installation, Rojo build, strict Luau analysis and 46 simulated checks passed. Real multiplayer, phone layout, live DataStore behavior and live receipts still need Roblox verification. Studio defaults to in-memory ProfileStore sessions.
- The project uses runtime-generated placeholder geometry. The repository includes the current place and source, along with simulation fixtures. A Tripo-generated asset and a live Roblox publish are pending.
