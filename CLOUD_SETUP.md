# Continue Steal An Egg in Codex Cloud

In a new Codex task, select `ayushdad609-code/Steal-An-Egg` on `main` and the cloud environment that can access your Roblox Open Cloud credential. The repository root is a Rojo project. Start with [the handoff](HANDOFF.md) and [the playtest guide](README.md). The original design brief is in `design/`, and the saved Roblox place is at `build/StealAnEgg.rbxlx`.

## Roblox Open Cloud values

| Setting | Value to supply | Where to find it |
| --- | --- | --- |
| `ROBLOX_UNIVERSE_ID` | `YOUR_UNIVERSE_ID` | The numeric experience ID in Creator Dashboard. |
| `ROBLOX_PLACE_ID` | `YOUR_PLACE_ID` | The numeric ID of the target place under that experience's **Places** tab. |
| `ROBLOX_OPEN_CLOUD_API_KEY` | Your existing Open Cloud key from Personal vault | Bind the key in the selected cloud environment. For a network secret, allow `apis.roblox.com`. |

For a Creator Dashboard URL ending in `/experiences/<universe_id>/places/<place_id>/configure`, use the number after `experiences` for the Universe ID and the number after `places` for the Place ID. Replace both placeholders from [the example configuration](.env.example) and enter the key in Codex Cloud settings. [Roblox Open Cloud key setup](https://create.roblox.com/docs/cloud/auth/api-keys)

## Before deploying

1. Install the pinned Rojo and Wally tools, then run the build and simulated checks.
2. Verify that the supplied Place ID belongs to the supplied Universe ID and matches the requested publish target.
3. For an authorized place update, follow Roblox's Assets API publishing guide. It needs a pre-existing place and a key with suitable asset permissions. Poll the returned operation to confirm the result. [Roblox place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)

## Tripo asset work

The optional Tripo workflow uses the existing Personal vault variable `Tropo` for `openapi.tripo3d.ai`. Start with a read-only balance check. The handoff describes the proposed Obsidian Guardian asset and its integration requirements.
