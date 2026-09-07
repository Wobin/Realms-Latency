# Realms Latency

Applies lag compensation to your own character while you host, so solo and Realms play feel like
being a client online.

Darktide is a listen-server game: one player's client is the authoritative server. The engine gives
**remote** players lag compensation, rewinding the world by their ping when it resolves a hit or an
enemy telegraph. The host never gets that, so when you play solo or host a Realms server you are the
one player in the session running with zero rewind. Sniper aim time, hound leaps, mutant charges and
trapper nets all resolve on raw timings that no online client ever sees.

This mod gives your own character a configurable simulated round trip so that practice matches the
real thing.

## Settings

| Setting | Default | Notes |
| --- | --- | --- |
| Latency (ms) | 0 | Simulated round trip applied to your own character. 0 disables the mod entirely. Above 500 ms is unlikely to change anything further. |
| Diagnostic logging | off | Writes guard reports to the console log when a connected player spawns or is teleported. For bug reports only. |

## Known issues

- **A bot plus latency together stop the Psykhanium loadout chest opening.** Despawn bots, or set
  latency to 0, to use the chest. Either alone is fine.
- The chest not *closing* after you leave the inventory is a Realms bug, not this mod. It reproduces
  with this mod switched off.

## Credits

Fork of **ArtificialLatency** 1.0.1 by **SPEED-PRIEST**. Teleport and spawn rotation handling by
**littlemonde**, with help from **OvenProofMars**.

This fork exists to make it safe in sessions that contain real connected players and bots. The
original applies its impersonation to every player it sees, which crashes the host when a genuine
remote player spawns or is teleported, and wrongly gives bots artificial latency.

## Requirements

Darktide Mod Framework. Works solo; designed to behave correctly while hosting a Realms server.
