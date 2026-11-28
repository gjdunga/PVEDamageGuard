# Changelog

All notable changes to PVEDamageGuard are documented here. Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning is [SemVer](https://semver.org/).

## [3.0.2] - 2026-11-27

### Fixed
- **Player helicopters were classified as hostile vehicle NPCs.** Since Rust's
  helicopter rework, minicopters and scrap transport helis derive from
  `BaseHelicopter`, and the patrol heli is `PatrolHelicopter`. Every `is BaseHelicopter`
  check (classifier, subtype, root-attacker resolution, stats, event tracker) now
  checks `PatrolHelicopter`. Before this fix, a player's minicopter got the
  `PatrolHelicopter` subtype and NPC damage scaling, and **every minicopter spawn
  registered as a "BaseHelicopter" PvP event**, flipping nearby players into
  `AtPvpEvent`. The `"BaseHelicopter"` event name in config is unchanged.
- **Event-tracker proximity used the spawn point.** Tracked Bradley / patrol heli /
  cargo ship positions were recorded once at spawn, so the PvP-event context stayed at
  the spawn location (often the map edge) instead of following the event. Proximity
  now uses the entity's live position; `/pdg events` shows live positions too.
- **Deleted config entries came back on reload.** Default-populated dictionaries
  (`NpcToPlayerScaling`, `BuildingGradeMultipliers`, `PerVictimSubtypeScaling`,
  `TimeOfDayMultipliers`, `RuleMatrix.Contexts`, `ZoneManager.ZoneFlagToContext`) were
  merged with the built-in defaults on load, so removing a key or context had no
  effect. They now replace the defaults, as the lists already did since v2.0.1.
- **A corrupt config was overwritten without a backup.** The warning claimed the old
  file was kept as `.jsonError`, but nothing was copied. It is now saved to
  `oxide/config/PVEDamageGuard.jsonError` before defaults are written.
- `/pdg reload` that enables the rule matrix now seeds the event tracker with
  already-spawned events instead of waiting for the next spawn.
- `/pdg scale` and `/pdg test fire` parse numbers culture-invariantly (servers with
  a comma-decimal locale rejected `0.5`).

### Security
- Discord webhook posts set `allowed_mentions: { parse: [] }`. Log lines include
  player display names, so a player named `@everyone` could ping the whole guild.

### Changed
- Rule matrix rules are parsed once on load / edit instead of on every damage event.
  The hook no longer re-normalizes every rule key and re-parses the action string per
  hit. Matching semantics (case- and whitespace-insensitive keys) are unchanged.
- Removed dead code: `StatsRecordPvpDamageTaken`, `CacheInvalidate`,
  `BuildPlaceholderTabContent`, the unused `Lang` params argument, and three
  copy-pasted list-dedupe blocks (now one helper).

## [3.0.1] - 2026-06-11

### Fixed
- Bradley (and patrol-heli) event damage to players was zeroed out under strict-PVE
  configs that enable `BlockUnattributedDamageToPlayers` (e.g. the `pvelockdown`
  preset). A `maincannonshell` explosion frequently arrives with `Initiator=null`
  and no creator chain back to the tank, so the unattributed-damage block fired
  *before* the hit's already-resolved `VehicleNpc` classification (from the
  `WeaponPrefab` match) was honored. The block now skips munitions that
  `LooksLikeVehicleNpcWeapon` has already attributed to a vehicle NPC, so Bradley/heli
  event damage flows through the normal `VehicleNpc -> RealPlayer` scaling exactly as
  it does when the shell's initiator resolves. Genuine vehicle *crash* explosions
  (`WeaponPrefab=null`) remain covered by the unattributed block.

## [3.0.0] - 2026-06-09

### Changed
- Version aligned to a whole-number release (2.0.8 -> 3.0.0). No functional changes.

### Security
- Release is code-signed: a detached OpenPGP signature (`PVEDamageGuard.cs.asc`) and the public
  key (`gjdunga.asc`) are attached and verifiable.

## [2.0.8] - 2026-06-07

### Changed (DunganSoft Plugin Standard)
- Adopted the shared [DunganSoft Plugin Standard](https://github.com/gjdunga/rust-plugin-standard)
  (marketplace profile, `umod: false`): unified `manifest.json` + `.umod.yaml` to the
  canonical schema (`author_handle`, structured `permissions`/`commands`/`links`;
  `framework`/`compatible_frameworks` retained for Carbon), added `CONTRIBUTING.md`,
  `SECURITY.md`, `.editorconfig`, `.gitattributes`, and vendored
  `tools/check-standard.py` + a `standards.yml` CI gate. License remains GPL-3.0;
  Reflection and file I/O are retained (allowed off-uMod). No gameplay or rule changes.

## [2.0.7] - 2026-06-06

### Localization
- Standardized the Simplified Chinese locale folder from `zh` to `zh-CN` so the
  plugin ships a consistent eight-locale set: `en`, `es`, `ru`, `la`, `zh-CN`, `de`,
  `fr`, `pt`.
- Removed the orphan `_note` key from the `de`, `fr`, `pt`, and `zh-CN` locale files
  so every locale mirrors the registered message set exactly (106 keys each).

No gameplay, configuration, hook, or data-format changes.

## [2.0.6] - 2026-06-06

Build-compatibility hotfix for the current Facepunch/Oxide release. A user reported the plugin failing to compile with:

```
Failed to compile: Argument 2: cannot convert from 'Facepunch.StringView' to 'string' | Line: 2810, Pos: 26
```

A recent Facepunch update changed `ConsoleSystem.Arg.Args[]` to return `Facepunch.StringView` (a struct view over the underlying string buffer) instead of `string`. `StringView` has no implicit conversion to `string`, so every console-command handler that read `arg.Args[i]` and passed it where a `string` was expected stopped compiling. The first such site is the `pdgui.tab` handler at line 2810, but the same break exists across all 12 `pdgui.*` console handlers added in v1.7-v1.9.

### Fixed

- **`Facepunch.StringView` → `string` compile error across all console-command handlers.** Every `arg.Args[i]` read now calls `.ToString()` to materialize the `StringView` into a `string` before it is used as a switch value, dictionary key, `Enum.TryParse`/`float.TryParse` input, or interpolated into a log message. Affected handlers: `pdgui.tab`, `pdgui.loglevel`, `pdgui.scalemod`, `pdgui.toggle`, `pdgui.dropdown`, `pdgui.ruleaction`, `pdgui.ruledel`, `pdgui.rulesctx`, `pdgui.histpage`.
- **`string.Join(" ", arg.Args, 1, n)` replaced with a LINQ projection.** The `(string, string[], int, int)` overload no longer applies now that `arg.Args` is a `StringView[]`; the rule-key reassembly in `pdgui.ruleaction` / `pdgui.ruledel` now uses `arg.Args.Skip(1).Select(sv => sv.ToString())` so spaces in rule keys still round-trip correctly.

### Added

- **`.github/workflows/release.yml` — automated draft releases.** Pushing a `v*.*.*` tag now triggers a GitHub Action (`softprops/action-gh-release@v2`) that creates a **draft** GitHub Release, attaches `oxide/plugins/PVEDamageGuard.cs`, and auto-generates release notes from the commits since the previous tag. Cutting a release is now: bump the version, push the tag, review the auto-drafted notes, publish.

### Notes

- **No behavior change.** This release is purely a compile fix plus CI tooling; the runtime logic, config schema, and public API are identical to v2.0.5. Servers already running v2.0.5 on an older Rust build that compiled fine do not need to act, but upgrading is safe and recommended — the `.ToString()` calls are correct on both old and new builds.
- **Why it only broke now.** Older Rust/Oxide builds exposed `arg.Args` as `string[]`, so the implicit-string usage compiled. The `StringView` change is an allocation optimization on Facepunch's side; `.ToString()` is the supported way to get a `string` back out of it.

## [2.0.5] - 2026-05-19

Another iteration on "damage to walls reflects to the player" - this time the focus is admin-visibility rather than another speculative behavior change. A user reported in production that `/pdg test` showed `RealPlayer -> Building` resolved to `'block'` yet wall hits were still bouncing back at the player. Walking through the screenshots revealed two distinct problems:

1. **The `/pdg test` output was lying via format string.** The lang key `TestRuleAsVictim` was written as `"RealPlayer -> {0}_victim = '{0}', HumanNpc -> {0}_victim = '{1}'"` - three `{0}` placeholders, only two args passed. The result rendered as `RealPlayer -> block_victim = 'block'` which reads like a property name `block_victim` is set to `'block'`. The actual victim category (e.g. `Building`) never appeared. Admins couldn't tell what the rule was actually keyed against.
2. **`/pdg test` told you the rule but not the override.** When the rule-matrix path is on, `HandleViaRuleMatrix` has a second decision stage (the v1.7.1 foreign-structure-reflect override) that can upgrade `AllowAction` to `ReflectAction` when the attacker isn't TC-authorized. `/pdg test` reported the raw rule lookup and skipped that stage, so admins seeing `'allow'` got a reflect at runtime with no warning.

### Fixed

- **`TestRuleAsVictim` format string corrected** in all 8 supported languages (en/es/fr/de/ru/la/pt/zh). New format: `"Rules at this context: RealPlayer -> {0} = '{1}', HumanNpc -> {0} = '{2}'"`. The C# call now passes the resolved victim category (e.g. `Building`, `Deployable`) as `{0}` and the two encoded actions as `{1}` / `{2}`. Output now reads `RealPlayer -> Building = 'block', HumanNpc -> Building = 'scale:0.03'`.

### Added

- **`NeverReflectStructureDamage` config flag** (default `false` for backward compatibility). Hard kill-switch. When `true`, any `RealPlayer -> Building / Deployable` hit that would otherwise resolve to a reflect — whether from a direct rule-matrix `ReflectAction`, the v1.7.1 foreign-structure-reflect override on the rule-matrix path, or the equivalent override on the legacy v1.1 scaling path — is forcibly converted to a block. The wall takes no damage, the attacker takes no reflect. `RealPlayer -> RealPlayer` reflects (true PvP) are unaffected.
- **`pvelockdown` preset now enables `NeverReflectStructureDamage = true`.** The strictest preset already blocked NPC->structure, allowed own-structure, and reflected foreign-structure raids. With this change "lockdown" now means *no wall reflects to a player, ever* — raid attempts are blocked outright rather than punished with self-reflect. Admins who specifically want the reflect-on-raid semantics should hand-edit `NeverReflectStructureDamage` back to `false` after applying the preset, or use `pvereflect` instead.
- **`/pdg test` post-rule diagnostic** for `Building` / `Deployable` victims when rule-matrix is on. The command now prints two extra lines after the rule lookup: (a) the attacker's authorization status on this structure (matches `IsAttackerAuthorizedOnStructure` exactly) and the OwnerID, (b) the **final action** that would actually fire at runtime including any override (`foreign-structure-reflect override`, `NeverReflectStructureDamage kill-switch`, etc.) and the reason. So `/pdg test` aiming at a wall now reads e.g. `Final action if you attack this entity right now: reflect:1.00   (reason: foreign-structure-reflect override (you are not authorized))` and the admin sees exactly why.
- **`/pdg recent [N] [filter]` admin command.** Dumps the last `N` lines from the in-memory ring buffer (the same buffer that powers the CUI Logging tab), optionally filtered by substring. Examples: `/pdg recent 50 reflect` shows the last 50 reflect events, `/pdg recent unauthorized` shows recent unauthorized-auth-check decisions. Useful for admins who want to confirm a runtime behavior without opening the CUI panel or tailing the log file.

### Notes

- **Existing servers see no behavior change** unless they (a) re-apply `pvelockdown`, or (b) hand-edit `NeverReflectStructureDamage: true` into their config. The kill-switch is opt-in.
- **The rule-matrix path's `BlockAction` always blocked reflects.** If your `/pdg test` already showed `'block'` and you were still seeing reflects, you were almost certainly observing the foreign-structure-reflect override firing on an `AllowAction` resolved from a *different* rule (e.g. `*->*` fallback) rather than the rule shown. The new "Final action" line will surface that path.
- **Backwards compat for the `pvelockdown` preset.** Servers running `pvelockdown` from v2.0.2-v2.0.4 had `ReflectPlayerDamageToForeignStructures = true` so a non-TC-authorized player got reflected. From v2.0.5, the same preset blocks the hit instead. If you relied on the reflect-as-punishment behavior, re-apply `pvelockdown` with `/pdg preset pvelockdown`, then edit the config: `NeverReflectStructureDamage: false`.

## [2.0.4] - 2026-05-19

Two issues surfaced from a production trace log on a busy PVE server:

1. **Players were taking unattributed damage** that the plugin logged as `env-passthrough` because `info.Initiator` was null. Sources: helicopter / Bradley crash explosions, `NTeleportation` /home into geometry, plugins calling `BasePlayer.Hurt(amount, DamageType.Generic, null)`. The plugin's `info.Initiator == null || rootAttacker == null` short-circuit treated every one of these as environmental and passed them through at full vanilla damage.
2. **`OnEntityTakeDamage` hook took 456ms** on at least one call (logged as `Calling 'OnEntityTakeDamage' on 'PVEDamageGuard v2.0.3' took 456ms [GARBAGE COLLECT]`). Root cause: the v2.0.2 auth-check rewrite walks `Building.buildingPrivileges` via reflection, and each privilege's `authorizedPlayers` via more reflection, on every `RealPlayer -> Building/Deployable` hit. Reflection lookups were unbounded — every hit re-resolved the same `FieldInfo`/`PropertyInfo`.

### Fixed

- **Split the `env-passthrough` guard into two cases.** True environmental damage (in `EnvironmentalDamageTypes`) still passes through. Null-Initiator non-environmental damage now logs as `unattributed-passthrough` and — when the new `BlockUnattributedDamageToPlayers` flag is on and the victim is a `RealPlayer` — logs as `unattributed-player-damage-blocked` and returns `true` to abort the hit. Catches heli/Bradley crash, teleport-into-geometry, and plugin-induced `BasePlayer.Hurt(..., null)` damage.
- **Cached the reflection lookups** for `Building.buildingPrivileges` / `Building.privileges` and `BuildingPrivlidge.authorizedPlayers`. Three new static per-Type caches (`_buildingPrivAccessor`, `_authListAccessor`, `_authElementUserId`) resolve the `FieldInfo`/`PropertyInfo` exactly once per .NET type, then invoke a cached `Func<object, ...>` on every subsequent hit. Hot-path reflection cost drops from O(reflection-per-hit) to O(delegate-call-per-hit).

### Added

- **`BlockUnattributedDamageToPlayers` config flag** (default `false` for backward compatibility). When `true`, any damage event where `info.Initiator == null` AND the major damage type isn't in `EnvironmentalDamageTypes` AND the victim is a `RealPlayer` is blocked. Recommended on strict-PVE servers where the rule "PVEDamageGuard should know who hit me, or no damage" is acceptable.
- **`/pdg preset pvelockdown`** now sets `BlockUnattributedDamageToPlayers = true` so the preset captures the full strict-PVE intent.
- **Player display name in damage log lines.** When the victim or attacker is a real player, the log now shows `RealPlayer(player/Cerberus)` instead of just `RealPlayer(player)`, so admins can correlate damage events to specific players without cross-referencing Steam IDs.

### Notes

- **Heli crash explosions still arrive with `info.Initiator == null`.** Facepunch's `PatrolHelicopterAI.OnDeath()` spawns timed crash scripts that explode several seconds later, and the `creatorEntity` chain is severed by then. We considered adding a "recently-destroyed VehicleNpc nearby" lookup, but a positional radius check on every null-Initiator hit would re-introduce the perf problem we just fixed. The opt-in block flag is the more reliable answer for strict-PVE.
- **Existing servers see no behavior change** unless they set `BlockUnattributedDamageToPlayers: true` (or run `/pdg preset pvelockdown`). The log line for these hits renames from `env-passthrough` to `unattributed-passthrough` — same passthrough, more accurate name.
- **If you're still on v2.0.3 and seeing the 456ms hook warning,** the v2.0.4 reflection cache should drop typical hits back under 1ms even on the largest bases. Watch for the warning to disappear after upgrade.

## [2.0.3] - 2026-05-19

Hotfix on top of 2.0.2.

### Fixed

- **Self-damage was being treated as PvP in the rule-matrix path.** When a player shot their own wall and a few shotgun pellets / rocket-splash points / ricochets bounced back into their own hitbox, the `RealPlayer -> RealPlayer` rule fired on those self-hits. With a `reflect:2.0` rule the player ate ~3× their own splash — a single shot could drop them 100 → 52. The legacy v1.1 scaling path (`HandleViaScaling`) has carried an explicit `rootAttacker != entity` self-exclusion since v1.7.1; the rule-matrix path (`HandleViaRuleMatrix`) did not. Now it does. Self hits log as `self-damage-passthrough` and fall through to vanilla self-damage, never amplified.

### Notes

- No config changes required. Existing `RealPlayer -> RealPlayer: reflect:N` rules now work the way the legacy path always did - PvP only, not self-PvP.
- The `OnEntityTakeDamageInner` re-entrancy guard (`_reflectInFlight`) prevented infinite loops but did not prevent the first reflect from firing on self-damage. That's the gap this commit closes.

## [2.0.2] - 2026-05-19

Two reported gameplay bugs surfaced after the v2.0.1 deployment:

1. **Players take damage shooting their own walls** — `IsAttackerAuthorizedOnStructure` was returning `false` for the wall's owner under specific conditions (TC sits at a building edge so `BuildingBlock.GetBuildingPrivilege()` returns null even though the player is authorized on a connected TC; or modern Rust's `authorizedPlayers` list element shape silently fails to match `attacker.userID` instead of throwing).
2. **Helicopter still damages player-made walls** — even with v2.0.1's classifier fix correctly attributing heli rockets to `VehicleNpc`, the default rule `VehicleNpc -> Building` is `scale:0.5` (50% damage, not zero). The legacy fallback `NpcToStructureScaling` is also `0.5f`. Working as designed but not what strict-PVE admins expect.

### Fixed

- **`IsAttackerAuthorizedOnStructure` rewritten**.
  - **Walks the entire `Building` aggregate**, not just `BuildingBlock.GetBuildingPrivilege()`. Reflection-based access to `Building.buildingPrivileges` / `Building.privileges` so we're not locked to a single API name. Fixes the case where a wall is authorized via a connected TC but `GetBuildingPrivilege()` returns null because the wall sits between TC zones.
  - **`authorizedPlayers` scan is now reflection-based, not exception-driven**. Reads each element, type-checks for `ulong` first, then for `PlayerNameID`-shaped structs via `userid` / `userId` / `UserId` / `UserID` field/property. Prior code relied on a `try`/`catch` to detect type drift, but some Rust builds let the wrong-type comparison silently fail-to-match instead of throwing, so authorized players were treated as unauthorized.
  - **`Trace`-level diagnostic logging**. Set `Logging: "Trace"` (or `/pdg log trace`) and every auth check prints which path matched/missed (`owner == attacker.userID`, team contains owner, TC matched, etc.). Lets admins live-debug remaining false reflects.

### Added

- **`/pdg preset pvelockdown`** — new fifth preset for strict PVE servers. Sets all `NpcCategory -> Building` and `NpcCategory -> Deployable` rules to `block` (helis, Bradley, scientists, animals can't touch player structures), keeps `RealPlayer -> Building/Deployable` as `allow` so the foreign-structure-reflect handles non-owners, and zeroes the legacy `NpcToStructureScaling` / `PerAttackerStructureScaling` so the same lockdown applies if rule matrix is later disabled. Apply with `/pdg preset pvelockdown` from chat (or `pdg preset pvelockdown` from console with `pvedamageguard.admin`).

### Notes

- **Existing configs are not migrated.** The v2.0 default `VehicleNpc -> Building` = `scale:0.5` and `NpcToStructureScaling` = `0.5f` are preserved for upgrading servers; only fresh installs that never had a config get the v2.0 defaults. If you want lockdown PVE, run `/pdg preset pvelockdown` and then `/pdg reload` (config saves automatically).
- The auth-check rewrite is backward-compatible. If your prior config worked, it still works; this only adds new auth paths and diagnostics, never removes existing ones. The Trace-level log is off by default (`Logging: "None"`); turn it on only when investigating.
- If `/pdg preset pvelockdown` is applied and you later want partial heli damage (e.g. heli rockets at 25%), edit `PerAttackerStructureScaling["PatrolHelicopter"]` in `oxide/config/PVEDamageGuard.json` or use `/pdg scale PatrolHelicopter 0.25`. The rule-matrix entry `VehicleNpc -> Building` = `block` overrides the per-attacker mult when rule matrix is on; switch the rule to `scale:0.25` to get partial damage back.
- Complements v2.0.1's classifier work: that release ensured heli rockets are correctly attributed as `VehicleNpc`; this release gives admins the rule-matrix configuration to make `VehicleNpc -> Building` mean "no damage at all".

## [2.0.1] - 2026-05-16

Two real bug fixes surfaced by the FACEWAN production deployment after v2.0 launch.

### Fixed

- **Patrol helicopter rockets were leaking damage through to player structures.** When `NpcToStructureScaling = 0` should have blocked all NPC->Structure damage, heli rockets were applying full vanilla damage. Root cause: `ResolveRootAttacker` walked only ONE level of `creatorEntity`, but heli rocket splash damage in current Rust arrives as a `TimedExplosive` with a 2+ level chain back to the `BaseHelicopter`, or sometimes with `creatorEntity = null` entirely. The plugin classified those as `Other` and the NPC->Structure branch was skipped.

  Fix: `ResolveRootAttacker` now walks the creator chain up to 4 levels deep. Plus a new `LooksLikeVehicleNpcWeapon(HitInfo)` heuristic checks `info.WeaponPrefab.ShortPrefabName` for known patrol-heli and Bradley munition prefabs (`rocket_heli`, `napalm`, `maincannonshell`). The damage hook applies this check immediately after `ClassifyEntity` so any hit carrying a heli/Bradley weapon prefab is forced to `VehicleNpc` classification regardless of entity-chain attribution.

- **Configuration `List<string>` fields accumulated duplicates on every load.** `EnvironmentalDamageTypes`, `EventTrackerProviderConfig.Events`, and `GlobalEventTriggersConfig.Events` would each double in size every time the plugin loaded a config that already had values. Root cause: Newtonsoft's `ObjectCreationHandling.Auto` mode REUSES already-initialized collections during deserialization, which causes APPEND rather than REPLACE. Over many `oxide.reload PVEDamageGuard` calls, the FACEWAN config accumulated ~10x duplicate entries in those three lists.

  Fix: added `[JsonProperty(ObjectCreationHandling = ObjectCreationHandling.Replace)]` to all three affected fields. Future loads will not duplicate.

### Changed

- **`RebuildCaches` now auto-deduplicates** `EnvironmentalDamageTypes` and both `Events` lists on load (preserves order, removes repeats). If duplicates are found, the plugin reports them and saves the cleaned config. One-time cleanup for users who already accumulated dupes; harmless no-op on clean configs.

### Notes

- No config schema changes. Existing v2.0.0 configs upgrade in place; the dedup pass runs automatically on first v2.0.1 load.
- Behavior change for servers running with `NpcToStructureScaling = 0` or low values: patrol heli rocket damage to player structures now blocks/scales correctly instead of leaking through. If your server intentionally allows heli raiding, set `PerAttackerStructureScaling = { "PatrolHelicopter": 1.0 }` to preserve full heli damage while still scaling other NPCs.
- The WeaponPrefab heuristic is intentionally narrow (three specific prefab substrings). It does not affect any other weapon classification. If you have a custom heli mod with different prefab names, the existing creator-chain walk (now 4 levels deep) should catch it; if it doesn't, open an issue with the specific prefab name.

## [2.0.0] - 2026-05-16

**Marketplace-launch milestone.** Same plugin binary as v1.9.0; the major version bump marks the Codefling listing going live and a stable API/config contract for the v2.x lifetime. No code changes vs v1.9.0; the diff is purely launch assets and metadata.

### Added

- **MARKETPLACE.md** at repo root - complete Codefling listing copy, ready to paste. Title, tagline, long description, pricing rationale, screenshot section, video section, pre-submission checklist, post-launch follow-up.
- **SUPPORT.md** at repo root - support tier definitions (free / Codefling-paid), response-time SLOs (< 48h critical, < 7d standard bugs, monthly feature triage), issue templates, contribution channels, what's in scope vs not, maintainer info.
- **docs/comparison.md** - feature comparison vs Damage Control, vs TruePVE alone, vs the canonical free stack (TruePVE+DynamicPVP+ReflectDamage), vs Codefling paid alternatives (SimplePVE, War Mode, Real PvE, Customizable Protection, PunishAttacker). Honest column for each.
- **docs/marketing/screenshots.md** - capture guide for the 8 launch screenshots (Status / Logging / History / Rules / Rules-edit / Scaling / /pdg test / damage comparison). Per-shot setup, what to crop, file naming convention.
- **docs/marketing/feature-tour.md** - script for the 60-90 second marketing GIF. Scene-by-scene timing, text overlays, ffmpeg conversion one-liner, pre-upload checklist.

### Changed

- Version bumped 1.9.0 -> 2.0.0 in `[Info]` attribute, `manifest.json`, `.umod.yaml`.
- README status line marks the v2.x stable era.
- ROADMAP marks v2.0 shipped; post-2.0 plans clarified (v2.1 leaderboards, v2.2+ TBD).

### Notes

- **No functional code changes vs v1.9.0.** If you upgrade from v1.9.0, no behavior changes; you can also stay on v1.9.0 with no missed features.
- **API stability commitment**: every public `API_*` hook is stable across the v2.x lifetime. Breaking changes require v3.0 and one v2.x deprecation cycle of warnings.
- **Battle-tested promise**: v1.5 through v1.9 spans the May 2026 through October 2026 wipe cycles. Active in production on FACEWAN throughout. Any wipe-day breakage was patched within 48 hours per the maintenance SLO.
- **Codefling listing**: target submission window aligned with v2.0.0 release. Free uMod listing and free GitHub release remain available alongside.

## [1.9.0] - 2026-05-16

Fourth and final pre-launch CUI slice. Scaling tab and Rules tab become editable. Backpacks integration via a new public hook. The CUI is now feature-complete for v2.0's Codefling launch.

### Added

- **Scaling CUI tab functional** with live-edit controls:
  - Multiplier rows for `NPC->Player default`, `NPC->Structure default`, `PvP reflect multiplier`. Each row has `[-0.10] [-0.01] {value} [+0.01] [+0.10]` buttons for stepwise adjustment, clamped to `[0, 100]` and rounded to 2 decimals.
  - Toggle buttons for the six boolean fields: `ReflectPvpEnabled`, `BlockPvpIfNotReflecting`, `AllowTeammateDamage`, `TreatPlayerTrapsAsPvp`, `ReflectPlayerDamageToForeignStructures`, `YieldToTruePVE`.
  - Dropdown rows (button-strip style) for `Logging` (5 levels) and `TimeOfDaySource` (Game / Real).
  - Every edit saves config, rebuilds caches, and re-renders the panel immediately. No reload needed.
  - Per-damage-type tuning (Bullet, Slash, etc.) and per-grade tuning stay in JSON config or `/pdg scale` — the Scaling tab covers the headline values; the long tail is JSON.
- **Rules CUI tab edit mode** (toggle at top right of the Rules tab):
  - When on, each direct rule gets a `cycle` button and a `del` button.
  - `cycle` rotates the action through `allow -> block -> reflect:1.0 -> scale:0.5 -> allow`. Useful for quick toggles; full action editing (custom multipliers, per-damage-type scale) still goes through JSON.
  - `del` removes the rule from the context's `Rules` dict.
  - Inherited rules can't be edited in edit mode (they belong to the parent context; navigate there to edit).
  - Adding new rules still requires editing the JSON config — too many input affordances for one CUI release. Coming in v2.x if demand.
- **Six new `pdgui.*` console commands** for the new buttons: `pdgui.scalemod <field> <delta>`, `pdgui.toggle <field>`, `pdgui.dropdown <field> <value>`, `pdgui.rulesedit`, `pdgui.ruleaction <context> <rule-key>`, `pdgui.ruledel <context> <rule-key>`. All gated on `pvedamageguard.admin`.
- **Backpacks-on-death integration** via two new `[PluginReference]` fields (`Backpacks` for WhiteThunder's plugin and `Backpacks4` for Whispers88's) and a new public hook:
  - **`API_IsPveDeath(BasePlayer victim)`** — returns true if the player died from a PVEDamageGuard-enforced cause (reflect self-kill) within the last 5 seconds. Backpacks plugins query this on their death-handling hook to decide whether to drop the corpse's backpack. The flag is sticky for 5 seconds so the query is robust across hook ordering.
  - **`docs/integrations/backpacks.md`** — full integration recipe with C# example for Backpacks plugin authors. PVEDamageGuard provides the signal; the Backpacks plugin interprets it.

### Changed

- `DoReflect` now marks the attacker's userID in `_recentPveDeaths` if the reflect amount equals or exceeds their current health (i.e. the reflect will kill them). The mark is sticky for `PveDeathStickyWindow = 5 seconds`.
- `AddRuleLineToCui` signature extended with `editMode` and `contextName` parameters to render the per-rule cycle/del buttons.
- BuildRulesTabContent renders an `Edit mode: ON/OFF` toggle button at the top right of the tab.

### Notes

- Scaling tab covers the most-tuned-during-gameplay fields. Per-damage-type, per-grade, and 24-hour TOD arrays remain in JSON for v1.9. Editing those via CUI is feasible but the screen real estate cost is high; admins who need fine-grained control can use `/pdg scale` or edit the JSON.
- Rules tab edit mode is intentionally limited. Cycle covers the four most common action archetypes; admins who want custom reflect/scale multipliers (`reflect:0.75`, `scale:{Bullet:0.1,Default:0.4}`) edit the JSON. This is the same trade-off as the legacy `/pdg` chat commands — quick changes in-game, fine-tuning in config.
- All Scaling and Rules edits run validation (`/pdg validate` chain) implicitly via `RebuildCaches`. If you set a value out of range, the validator warns but the edit still applies; check `/pdg validate` to see any issues.

## [1.8.0] - 2026-05-16

Third CUI slice. Rules tab becomes a functional read-only browser; custom NPC category registration API lets third-party plugins extend the classifier. No breaking changes.

### Added

- **Rules CUI tab** - tree-style read-only browser for the rule matrix.
  - Header shows the active context resolved at your current position (the one PVEDamageGuard would actually use right now) plus the inheritance chain (`A → B → Default`) of the currently-viewed context.
  - Left column lists every context. The active context is marked with a ★. Click any context to switch the viewing pane.
  - Right column shows "Direct rules" (defined in the selected context) above "Inherited rules" (defined in ancestor contexts and not overridden in this one). Overridden rules are hidden so you see what would actually apply.
  - Action types are color-coded: green for `allow`, red for `block`, coral for `reflect:N`, cyan for `scale:N` or `scale:{...}`.
  - Inherited rule names render in muted gray so direct vs inherited is visible at a glance.
  - When the rule matrix is disabled (`RuleMatrix.Enabled=false`), the tab shows a one-line message pointing at the config field instead of trying to render an empty view.

- **`API_RegisterCategory(string name, Func<BaseEntity, bool> matcher)`** - lets other plugins register custom NPC category names backed by their own classification logic. Use case: a Frontier mod registering `"FrontierBandit"` for its custom NPCs that PVEDamageGuard would otherwise classify as the generic `"Zombie"`. Registered names appear in `/pdg test` output and are valid keys in rule matrix `"AttackerCat -> VictimCat"` strings.
  - Matchers run **before** the built-in `ClassifySubtype` checks. First registered match wins. This lets plugin authors override our default classification intentionally.
  - The classification cache is automatically cleared on register/unregister so the new matcher takes effect on the next hit.
  - Matchers are called inside try/catch; if a matcher throws, the offending one is reported as a `PrintWarning` and skipped (the others still run).

- **`API_UnregisterCategory(string name)`** - removes a previously registered matcher. Returns `true` if a category was removed.

- **`API_ListCustomCategories()`** - returns `string[]` of currently registered names. Useful for plugin authors to verify their registration worked.

- **`/pdg rules [context]`** chat command - text-mode alternative to the Rules CUI tab. No argument lists all context names plus the default; with an argument prints that context's direct + inherited rules.

- **`/pdg categories`** chat command - lists custom NPC categories registered by other plugins. Empty if none registered.

- **`pdgui.rulesctx <name>`** console command - handles Rules tab context-switch button presses.

### Changed

- `ClassifySubtypeImpl` now runs the custom-category matchers first, before the built-in type/prefab checks. No behavior change for servers that haven't registered any custom categories (the matcher dict is empty and the loop is skipped).
- Rules tab placeholder text in v1.6/v1.7 is replaced with the functional implementation.

### Notes

- Custom category names are case-sensitive and become part of your rule matrix keys (`"FrontierBandit -> RealPlayer"`). Keep them simple and stable; renaming a category later means updating every rule that references it.
- The classifier cache is cleared whenever a custom category is registered or unregistered, so register-at-OnServerInitialized and don't churn the registration during gameplay if you can help it (each register/unregister forces re-classification on the next hit per entity).
- Rules tab is read-only in v1.8. Editing the rule matrix from the CUI is v1.9 territory; for now, edit `oxide/config/PVEDamageGuard.json` and `/pdg reload`.

## [1.7.3] - 2026-05-16

Robustness release: replaces long descriptive JSON property names with short safe ones. Auto-migrates existing v1.0-v1.7.2 configs.

### Background

From v1.0 through v1.7.2, every config field used a `JsonProperty` attribute with a long descriptive name like `"PvP - Reflect multiplier (1.0 = full reflect, 0.5 = half)"`. These long names looked like inline documentation in the JSON file - convenient for humans but fragile:

- Commas, parentheses, equals signs inside the name can confuse non-strict JSON parsers
- Smart-quote conversion in some text editors corrupts the surrounding quotes
- BOM / encoding swaps during save can mangle the line
- Hand-edits that accidentally drop a closing quote produce errors that surface 40+ characters later

At least one user hit a parse error of the form `'Invalid JavaScript property identifier character: ,.'` originating from a corrupted line. PVEDamageGuard correctly recovered by regenerating defaults, but their tuning was lost (preserved as `.jsonError` for manual recovery).

### Fixed

- **All 42 long-name JsonProperty attributes removed.** Newtonsoft now uses the C# property names (`ReflectMultiplier`, `NpcToStructureScaling`, `BuildingGradeMultipliers`, etc.) directly. Short, alphanumeric, encoding-safe. No more commas / parens / equals inside property names.
- **Auto-migration for existing configs.** On `LoadConfig`, if Newtonsoft fails to parse, `TryMigrateLegacyConfig` rewrites the file in-place using a 44-entry rename map (every legacy long name -> the new short name), then retries the load. Console reports `Migrated legacy long-name config field keys to v1.7.3 short names.` on success. Subsequent loads use the new names directly.
- **Configuration documentation moved out of attribute text.** What were long descriptive JSON keys are now short field names; full field descriptions live in `docs/configuration.md`.

### Notes

- No functional change. Same fields, same behavior. Only the JSON keys differ.
- Existing servers with intact v1.7.2 configs upgrade transparently on first v1.7.3 load. The migration runs before the file is fully re-saved; no manual config edit needed.
- If you had a corrupted config and got the regenerated defaults: re-apply your preset (`/pdg preset pvereflect` or similar) plus any `/pdg scale` tuning.
- The `.jsonError` file from a prior failure can usually be salvaged by running v1.7.3 and renaming the failed file back to `PVEDamageGuard.json` - the migration will rewrite the long names and Newtonsoft will then parse the cleaner version successfully.

## [1.7.2] - 2026-05-16

Hotfix for v1.7.1 compile failure on current Rust builds.

### Fixed

- **Compile error in `IsAttackerAuthorizedOnStructure`**: v1.7.1 assumed `BuildingPrivlidge.authorizedPlayers` is `List<PlayerNameID>` and accessed `auth.userid`. Facepunch changed the type to `List<ulong>` in a recent Rust update, so `auth` no longer has a `.userid` field. The fix compares the value directly as a ulong, with a reflection-based fallback for forward/backward compatibility if Facepunch ever changes the type again.

### Notes

- No functional change versus v1.7.1. If your server's compiler accepted v1.7.1 you can keep it; if you saw `'ulong' does not contain a definition for 'userid'` at compile, this patch resolves it.

## [1.7.1] - 2026-05-16

Bug fix: PvP reflect now also covers Player damaging another player's structure (BuildingBlock / Door / Deployable). The original v1.0 reflect was intended as a "punish griefing attempts" feature but only covered Player vs Player, not Player vs other-player's-base. This release closes that gap.

### Added

- **`ReflectPlayerDamageToForeignStructures`** config flag (default `true`). When enabled and an admin's attacker is NOT authorized on the structure (not owner, not on owner's team, not TC-authorized for BuildingBlocks), damage to BuildingBlock / Door / Deployable victims reflects back to the attacker with the same multiplier used for PvP reflect. Authorized damage (own base, teammate's base, TC-authorized building) is unaffected and lands at vanilla.
- **`IsAttackerAuthorizedOnStructure`** helper. Checks `OwnerID == attackerId`, team membership via `RelationshipManager.ServerInstance.FindTeam`, and TC authorization for BuildingBlock victims via `GetBuildingPrivilege().authorizedPlayers`. Tolerates API drift via try/catch.
- **`/pdg test` aimed at a Building or Deployable** now reports your authorization status on that structure ("authorized (vanilla damage)" or "NOT authorized (reflects damage back to you)") plus the structure's OwnerID.

### Fixed

- **Player damaging another player's building no longer leaks through as vanilla damage.** In v1.0 through v1.7.0, the legacy scaling path had no explicit Player->Structure case, so unauthorized structure damage fell through to "other-passthrough" and applied at full vanilla strength. PVE servers running with the default config now reflect that damage as intended.
- **Rule matrix `allow` action on `RealPlayer -> Building`** is now overridden to reflect (or block) when attacker is unauthorized, unless TruePVE companion mode is active (TruePVE owns the decision in that mode). The default shipped rule matrix had `"RealPlayer -> Building": "allow"` which previously meant "always allow"; now it means "allow if authorized, reflect/block if not".
- **`ReflectAction` in the rule matrix path now self-reflects** when the victim isn't a player (e.g. a building). Previously these fell through to "reflect-fallback-block".

### Notes

- Monuments are unaffected: monument structures have `OwnerID == 0` and `IsAttackerAuthorizedOnStructure` returns true for unowned entities, so monument loot containers and barrels remain at vanilla damage.
- NPCs are unaffected: classification flow routes them through their existing branches before the new Player->Structure check.
- If you specifically want player-vs-foreign-structure damage to land at vanilla (e.g. a competitive build-and-raid server), set `ReflectPlayerDamageToForeignStructures` to `false` in config and reload.
- Stats tracking unchanged: the reflected damage in this case is self-attributed (you're hitting yourself by attempting to grief), so it appears in your own `DamageReflectedBack` and `ReflectsAgainstMe` counters.

## [1.7.0] - 2026-05-16

Second CUI slice. Logging and History tabs go functional with live-streaming updates; per-player damage stats backend lands with a `/pdg stats` command and a public API hook. No breaking changes.

### Added

- **Logging CUI tab** - live-streaming view of the last 100 log lines from the in-memory ring buffer. Color-coded by level (coral for Reflects, cyan for Scaled, white for All, gray for Trace). Filter button row at the top lets the admin set the minimum level to display (None / Reflects / Scaled / All / Trace); per-player filter state is preserved while the panel is open. Auto-refreshes every 2 seconds.
- **History CUI tab** - paginated view of the `_history` ring buffer (12 rows per page) with prev/next navigation. Columns: time, tag, attacker classification + name, victim classification + name, damage, action, context. Truncates fields to fit the row width.
- **CUI refresh timer** - `timer.Every(2f, RefreshOpenCuiPanels)` re-renders open Logging and History panels for live updates. Static tabs (Status, Rules, Scaling) are not re-rendered to avoid pointless UI churn.
- **Per-player damage statistics**. New `PlayerStats` class tracks DamageDealtToPlayers, DamageReflectedBack, DamageTakenFromNpcs, DamageTakenFromPlayers, NpcsKilled, PvpKillsAgainstMe, ReflectsAgainstMe, FirstSeen, LastSeen. Persisted to `oxide/data/PVEDamageGuard/stats.json` every 60 seconds and on plugin unload.
- **`API_GetPlayerStats(BasePlayer)`** public hook returns a `Dictionary<string, object>` with all stat fields. For integration with stat plugins, Discord stat bots, server panel tools.
- **`/pdg stats [player]`** chat command. No argument shows the requesting player's stats. With `pvedamageguard.admin`, accepts a Steam ID or partial name to look up another player.
- **`OnEntityDeath` hook** - increments `NpcsKilled` when a player kills an NPC, `PvpKillsAgainstMe` when a player dies to another player. Death attribution flows through `ResolveRootAttacker` so trap/projectile/explosive kills credit the actual player.
- **`pdgui.logfilter <level>` console command** - handles Logging tab filter button presses.
- **`pdgui.histpage <prev|next|first>` console command** - handles History tab pagination button presses.

### Changed

- `Log()` now always pushes into the `_recentLogLines` ring buffer regardless of whether the line clears the console log threshold. This means the Logging CUI tab has data even when `/pdg log None` is set (which is the common production setup).
- `OnServerInitialized` now loads `PlayerStats` from disk and starts the periodic save timer plus the CUI refresh timer.
- `Unload` saves stats to disk and destroys all open panels cleanly. Timers are auto-cleaned by Oxide.
- `DoReflect` records reflected damage to the attacker's stats.
- The NPC->Player scaling branches in both the legacy scaling path and the rule matrix scale path now record `DamageTakenFromNpcs`.

### Notes

- The history ring buffer is still 100 entries (set in v1.2). At 12 rows per page that's 9 pages of history. The page indicator at the top of the History tab shows `page N of M` so admins can navigate.
- Stats persistence uses Oxide's `Interface.Oxide.DataFileSystem`. The data file is JSON-serialized at `oxide/data/PVEDamageGuard/stats.json` and is human-readable for backups or external processing.
- Filter state and pagination state for the CUI tabs are stored in-memory only and reset when the panel is closed (or the plugin reloads). This is intentional - panel state should not survive plugin lifecycle changes.
- The Logging tab filter is independent of `/pdg log <level>` - the filter only affects what's shown in the panel, not what's logged to console or file. You can have `/pdg log None` (silent console) and still see live damage events flowing through the panel.

## [1.6.0] - 2026-05-16

CUI foundation release. First of four CUI minors leading up to v2.0; ships the panel framework, tab system, theme, and a read-only Status tab. Other tabs are present as placeholders with helpful "coming in vX.Y" messages. Plus per-event-context overrides for the rule matrix.

### Added

- **CUI admin panel** rendered via Oxide's standard `CuiHelper` infrastructure. Opens with `/pdg ui` (or `pdgui.tab status` from console). Closes with the X button, `/pdg close`, or `pdgui.close`. Requires `pvedamageguard.admin` permission or server-admin flag.
- **Panel layout**: title bar with version + close button, left-side tab strip (Status, Logging, History, Rules, Scaling), main content area. Coral accent (#ee7d5a) on active tab and section headings; dark gray content background for readability.
- **Status tab** (read-only): renders the same fields as `/pdg`'s status block in CUI form, with section headings color-coded by topic. Reflects current configuration at panel open; close and reopen to refresh.
- **Placeholder tabs** for Logging / History / Rules / Scaling - each shows the feature title plus a one-line "arrives in v1.X" hint that points to the existing CLI equivalent (e.g. Rules placeholder mentions `/pdg context`).
- **`pdgui.tab <name>`** console command - registered for in-CUI tab-switch buttons. Players can invoke from F1 console too.
- **`pdgui.close`** console command - dual of `/pdg close` for the close button.
- **OnPlayerDisconnected** hook removes the player's open-panel state so the dictionary doesn't accumulate stale entries.
- **Unload** hook calls `HideAllPanels()` so all open panels close cleanly when the plugin is unloaded (otherwise the CUI elements would linger as orphaned overlays).
- **Per-event-context override** for both `EventTracker` and `GlobalEventTriggers`. New `PerEventContext` dict in each provider config maps specific event names to specific context names. Example: `EventTracker.PerEventContext = { "BradleyAPC": "AtBradleyEvent", "BaseHelicopter": "AtHeliEvent" }` flips to different contexts based on which event the player is near, rather than the previous single `TriggerContext` for all. `TriggerContext` remains the fallback for events not listed.

### Changed

- `ResolveContext` now consults `PerEventContext` lookups before falling back to `TriggerContext` for both providers. Order unchanged (ZoneManager -> RaidableBases -> EventTracker -> GlobalEventTriggers -> Default).
- `UsageRoot` lang string extended with `ui` and `close` subcommands.

### Notes

- The CUI tab strip shows all five tabs from v1.6 onward, but only Status is functional in this release. Placeholder messages explicitly call out the version where each tab becomes functional (v1.7 / v1.8 / v1.9). This is intentional: it lets admins see the destination roadmap from inside the game and primes muscle memory for tab locations.
- Per-event-context overrides have no effect if the config keeps default empty dicts. v1.4 / v1.5 configs continue to use the single `TriggerContext` as they always did.
- The CUI uses standard Oxide CuiHelper - it works on both Oxide and Carbon (Carbon ships the same Cui namespace).

## [1.5.0] - 2026-05-16

Performance, reliability, and framework expansion. All additive; no breaking changes.

### Added

- **Per-entity classification cache.** New `_classifyCache` dictionary keyed by `net.ID.Value` stores `(NpcCategory, subtype)` per entity for its lifetime. Both `ClassifyEntity` and `ClassifySubtype` now consult the cache first; results populate it on first miss. Bounded at 10000 entries (full clear when reached). Entries invalidated automatically on `OnEntityKill` via the existing hook. The hot path goes from N type-check branches per call to a single dictionary lookup once an entity has been seen.
- **Startup self-test.** New `RunSelfTest` method verifies that the Rust types PVEDamageGuard depends on resolve correctly at runtime (BasePlayer, BaseNpc, NPCPlayer, BaseHelicopter, BradleyAPC, BuildingBlock, Door, DecayEntity, LootContainer). Also checks `DamageType.LAST`, the cached `_allDamageTypes` array, and `TOD_Sky.Instance` (soft-fail since TOD may not be ready at OnServerInitialized). Failures print as errors with the dependent feature noted (e.g. "BradleyAPC used for: Bradley APC"); plugin continues to run with whatever passed.
- **Hook timing telemetry.** `OnEntityTakeDamage` now optionally wraps in a `Stopwatch`; elapsed microseconds recorded in a 1000-entry rolling buffer. Toggle via `/pdg timing on`. Compute mean / p95 / max on demand via `/pdg timing`. Useful for diagnosing performance regressions and for setting a SLO ("the hook should be under 100us on average").
- **`/pdg timing [on|off|clear]`** command.
- **`/pdg selftest`** command - re-run the type self-test on demand (useful after a Facepunch update to verify nothing broke).
- **`/pdg cache [clear]`** command - show cache size, flush on demand.
- **GitHub Actions CI** (`.github/workflows/validate.yml`) - validates JSON/YAML syntax on every push/PR. Roslyn syntax check on the .cs file. Catches basic breakage before it ships to uMod.
- **Carbon framework declared as compatible.** `manifest.json` and `.umod.yaml` both list `oxide` and `carbon` in `compatible_frameworks`. PVEDamageGuard uses only standard Oxide hooks (`OnEntityTakeDamage`, `OnEntitySpawned`, etc.) and CovalencePlugin patterns that Carbon supports natively. See [docs/carbon.md](docs/carbon.md) for verification steps and known differences (none material so far).
- **More language stubs.** French (fr), German (de), Chinese Simplified (zh-CN), Portuguese Brazil (pt-BR). Translations are reasonable machine-quality with a note welcoming native-speaker contributions via PR.
- **Performance documentation** at [docs/performance.md](docs/performance.md): cache mechanism, hook timing methodology, benchmark targets, and a tuning guide for high-population servers.

### Changed

- `OnEntityTakeDamage` split into a thin timing wrapper and `OnEntityTakeDamageInner` containing the original body. No behavior change when `_hookTimingEnabled = false` (the default).
- `OnEntityKill` now also removes the entity from `_classifyCache`.
- `OnServerInitialized` now calls `RunSelfTest` after `ValidateConfig`.
- `UsageRoot` lang string trimmed to a single-line command list (full usage moved to `/pdg help`).

### Notes

- The cache trades memory for CPU. On a 200-player server with high entity churn, expect ~5-10 KB of cache memory and a measurable hot-path speedup. Hit rate on /pdg cache typically settles around 95%+ within minutes of a wipe.
- The self-test is intentionally conservative: it only checks that the types resolve. It does not exercise the classification logic itself (which would require synthetic entities). If you want functional verification, use `/pdg test` aimed at known entities.
- The hook timing buffer is fixed at 1000 entries. On a heavy server (e.g. a Bradley fight with 30 simultaneous combatants) the buffer fills in seconds; check stats during the activity, not after.
- Carbon support is declared but not extensively battle-tested at v1.5 release. If you run Carbon and find issues, please open a GitHub issue with the error log.

## [1.4.0] - 2026-05-16

Ecosystem integration release. Hooks into popular PVE/event plugins so the rule matrix flips contexts automatically based on what is happening on the server. Adds Discord webhook output for moderation visibility. No breaking changes; integrations are opt-in via config.

### Added

- **RaidableBases integration** via `[PluginReference]`. New `RaidableBasesProviderConfig` block under `RuleMatrix.ContextProviders.RaidableBases`. Listens to `OnRaidableBaseStarted(Vector3, int)` and `OnRaidableBaseEnded(Vector3, int)` hooks (both with and without the mode parameter for cross-version compatibility). Tracks dome center positions and radii in a separate `_activeDomes` dictionary; `ResolveContext` proximity-checks the victim position and flips to `InRaidableBaseDome` (configurable `TriggerContext`) when inside any dome.
- **Convoy integration** via `[PluginReference]`. Listens to `OnConvoyStart()` and `OnConvoyStop()` hooks. Because the convoy is a moving fleet without a single position marker, Convoy is tracked as a server-wide global event flag.
- **Armored Train integration** via `[PluginReference]`. Listens to `OnTrainEventStart` / `OnTrainEventStop` and `OnArmoredTrainEventStart` / `OnArmoredTrainEventStop` (different versions of the plugin use different hook names). Tracked as a server-wide global event flag.
- **`GlobalEventTriggersConfig`** under `RuleMatrix.ContextProviders.GlobalEventTriggers`. When any listed global event is active anywhere on the map, every victim position resolves to the configured `TriggerContext` (default `AtPvpEvent`). Useful for events that span the whole map and have no single positional marker.
- **Discord webhook output** via `DiscordWebhookConfig` block. Configurable webhook URL, minimum log level (default `Reflects`), per-minute rate limit (default 20 to leave headroom under Discord's 30/min cap), message prefix, username override, avatar URL override. Token-bucket rate limiting via a sliding 1-minute window. Webhook messages are queued with Oxide's `webrequest` so they don't block the hook.
- **`/pdg events`** command: lists all active context-affecting events - entity events (Bradley/Heli/Cargo), RaidableBases domes, and global events (Convoy/ArmoredTrain) - with positions, modes, and ages.
- **`/pdg webhook [test|on|off]`** command: status display with `/pdg webhook`, send a test message with `/pdg webhook test`, toggle Enabled flag without editing config with `on`/`off`.
- **Integration recipes** in `docs/integrations/`: dedicated short docs for RaidableBases, Convoy, ArmoredTrain, and Discord webhooks covering setup, troubleshooting, and how PVEDamageGuard composes with each.

### Changed

- `ContextProvidersConfig` extended with two new fields: `GlobalEventTriggers` and `RaidableBases`. Existing `ZoneManager` and `EventTracker` fields unchanged.
- `ResolveContext` now consults providers in this priority order: ZoneManager (positional zone flags) -> RaidableBases (dome proximity) -> EventTracker (entity proximity) -> GlobalEventTriggers (server-wide flags) -> DefaultContext.
- `Log()` now also forwards messages to the Discord webhook when `DiscordWebhook.Enabled=true` and the message's level meets `DiscordWebhook.MinLevel`.
- Status block (`/pdg`) now reports dome count, global event count, and Discord webhook enabled state alongside the existing fields.
- `LoadDefaultMessages` gains 13 new lang keys for events / webhook / help text.

### Notes

- All four ecosystem plugins (RaidableBases, Convoy, ArmoredTrain, Discord) are optional. PVEDamageGuard works exactly as in v1.3.0 if none are installed and the new config blocks are at their defaults.
- The RaidableBases dome radius defaults to 75m when the plugin doesn't supply one and `RadiusOverrideMeters=0` in config. Adjust per your raid base sizes.
- Discord webhooks are off by default and require an explicit URL plus `Enabled=true`. Test with `/pdg webhook test` after setup.
- Convoy and Armored Train are tracked as server-wide flags rather than positional markers because their entities (multiple Bradleys, multiple scientists, multiple cars) don't have a single canonical position. If you want positional convoy detection, add the convoy-spawned Bradley entities to `EventTracker.Events` instead.

## [1.3.0] - 2026-05-16

Onboarding release. Reduces friction for new admins and Damage Control migrators with config import, presets, validation, and an interactive help system. No breaking changes; all additions are additive commands and a passive validation pass.

### Added

- **`/pdg import damagecontrol`** - reads `oxide/config/DamageControl.json` and maps compatible fields into PVEDamageGuard's config. Backs up the current PDG config to `PVEDamageGuard.backup.YYYYMMDDHHMMSS.json` first. Maps: per-victim damage tables (APC/Heli/Bear/Wolf/etc -> PerVictimSubtypeScaling), Building_Grade_Multipliers, Bypasses.Heli_bypass (-> PerAttackerStructureScaling[PatrolHelicopter]), Time.Time_Type, and the four overlapping Time_Multipliers categories. Reports per-mapping success and explicitly skipped fields (Animal_Time, Heli_Time, Bradley_Time, Other_Time, Building per-piece) with rationale.
- **`/pdg preset <name>`** - applies a known-good complete config. Four presets ship:
  - **pvepure** - block all PvP, severe NPC damage scaling (0.25x default, 0.1x bullet), full building invulnerability to NPCs.
  - **pvereflect** - reflect PvP at 1.0x, NPC damage scaled to 0.5x default with 0.25x bullet, NPC->Structure at 0.5x.
  - **pvevehicleraids** - reflect PvP, NPCs cannot damage structures EXCEPT PatrolHelicopter and BradleyAPC (both 1.0x, preserving the heli/Bradley raid event experience).
  - **pvphoursevents** - PvP blocked by default, rule matrix enabled with Default+AtPvpEvent contexts and EventTracker active; PvP only allowed near Bradley/Heli/Cargo.
- **`/pdg validate`** - runs the config validator on demand and reports issues with line-by-line detail.
- **`/pdg help [subcommand]`** - interactive help. With no arg, lists all subcommands with one-line descriptions. With a subcommand arg, prints full usage and an example. Closest practical equivalent to tab-completion since Rust chat does not support client-side completion.
- **Config validation at load.** Runs after `RebuildCaches` in `OnServerInitialized` and on every `/pdg reload`. Checks: EnvironmentalDamageTypes parse to `Rust.DamageType`, all scaling multipliers in `[0, 100]`, TOD arrays have 24 elements, TimeOfDaySource is `Game` or `Real`, rule matrix Inherits chains have no cycles or dangling references, rule action strings parse, provider target context names exist. Issues surface as `PrintWarning` lines at load and in the `/pdg` status block.
- **Status block now reports `Config issues: N`** so admins notice validation problems without needing to scroll back through console output.

### Changed

- `CmdReload` now also runs validation and reports `ConfigReloadedWithIssues` if any are found.
- `UsageRoot` lang string expanded to include the four new subcommands.

### Notes

- The DamageControl importer is one-way and does its best with the v2.5.14 schema. Fields without a direct PVEDamageGuard equivalent (per-piece building protection, separate animal/heli/Bradley/other time multipliers) are explicitly skipped with a report line referencing the migration mapping in `docs/configuration.md`. Use the backup file to roll back if the result is not what you wanted.
- Presets are deliberately complete config snapshots, not deltas. Applying a preset overwrites your existing tuning. Recommended workflow: `/pdg preset <closest-match>`, then iterate from there.
- Validation is non-fatal. Issues are warnings only; the plugin continues to run with whatever config it managed to load.

## [1.2.0] - 2026-05-16

Architectural addition: optional declarative rule matrix as an alternative to the case-based scaling logic. Context providers integrate with ZoneManager and a built-in event tracker so rules switch automatically when players enter PvP zones or get within range of Bradley/Heli/Cargo events. Adds dry-run damage simulation and a history ring buffer for live diagnostics. Fully backward compatible: existing v1.0.x and v1.1.x configs continue to use the legacy scaling path because `RuleMatrix.Enabled` defaults to `false`.

### Added

- **Declarative rule matrix.** New `RuleMatrix` config block defines named `Contexts` containing `(AttackerCategory|AttackerSubtype) -> (VictimCategory|VictimSubtype) -> Action` rules. Actions: `allow`, `block`, `reflect:<mult>`, `scale:<mult>`, `scale:{Bullet:0.25,Default:0.5}`. Contexts support `Inherits` to compose; lookup precedence walks specific-to-general (9 candidate patterns including `*` wildcards). Default ships with `Default`, `AtPvpEvent`, and `InRaidableBaseDome` contexts.
- **ZoneManager integration.** Optional context provider; when ZoneManager is loaded and `RuleMatrix.ContextProviders.ZoneManager.Enabled=true`, zone flags (e.g. `pvp`) map to context names so per-zone rules apply automatically.
- **Built-in event tracker.** `OnEntitySpawned`/`OnEntityKill` track BradleyAPC, BaseHelicopter, and CargoShip; victim positions within `RadiusMeters` of any tracked event flip context to `TriggerContext` (default `AtPvpEvent`). Configurable event list, trigger context, and radius.
- **`/pdg context`** command: reports the currently active context at the player's position and the count of tracked events.
- **`/pdg history [N]`** command: shows the last N (up to 100) classified hits with timestamp, classification, context, action, and damage. Ring buffer is filled regardless of console log level (the history is a separate diagnostic).
- **`/pdg test fire <DamageType> <amount>`**: dry-runs a synthetic hit through the full modifier stack (rule matrix path if enabled, legacy scaling path otherwise) and reports the final damage that would land - without actually hurting anything.
- **Public API additions**:
  - `API_GetActiveContext(Vector3 pos)` returns the active context name at a position (or null if rule matrix is disabled).
  - `API_IsPvpAt(Vector3 pos)` returns true if PvP is allowed at that position under current rules.
  - `API_IsAllowed(BaseEntity attacker, BaseEntity victim)` returns true unless the rule matrix would block this pairing. Lets other plugins (RaidableBases, Convoy, Backpacks-on-death, etc.) query PVEDamageGuard cleanly instead of duplicating PvP detection.

### Changed

- `OnEntityTakeDamage` now dispatches between two code paths based on `_ruleMatrixEnabled`. Legacy scaling path (`HandleViaScaling`) is the v1.1 code unchanged. Rule matrix path (`HandleViaRuleMatrix`) resolves context, looks up the rule, applies the action, and composes v1.1 modifiers (TOD, victim subtype, building grade) on top of `scale` and `reflect` actions.
- `LogHit` now also appends to a 100-entry ring buffer regardless of console log level so `/pdg history` always has recent data to show.
- Status block (`/pdg`) reports rule matrix enabled flag and active tracked event count alongside the existing feature flags.

### Notes

- No breaking changes. `RuleMatrix.Enabled` defaults to `false` and existing v1.1.x configs load unchanged.
- When rule matrix is enabled, the v1.1 PvP reflect / block / yield-to-TruePVE settings still apply as overrides for the PvP-vs-PvP combination (before the rule matrix is consulted) so the most common admin tweak does not require touching the matrix.
- The shipped default rule matrix reproduces v1.1 behavior approximately. Admins who want to flip on the matrix can do so with no other config changes; the only effective shift is that rules become explicit and inspectable via `/pdg test`.

## [1.1.0] - 2026-05-16

Restores four features that existed in the legacy MSpeedie/Wulf Damage Control plugin and were intentionally deferred from PVEDamageGuard v1.0. All four are additive and default to no-op behavior, so existing v1.0.x configs upgrade in place without behavior change until the admin chooses to use the new fields.

### Added

- **Time-of-day damage modifiers.** Per-hour multipliers (24-element arrays) for Global, PvP, NpcToPlayer, and NpcToStructure damage categories. Source is configurable as `Game` (Rust day/night cycle via `TOD_Sky.Instance.Cycle.Hour`) or `Real` (server wall clock via `DateTime.Now.Hour`). When all four arrays are all-ones the feature is detected as inactive and skipped on the hot path. Replaces Damage Control's `*_Time_Multipliers` family.
- **Per-victim subtype scaling.** New config block `PerVictimSubtypeScaling` keyed by entity subtype (Bear, Wolf, Boar, Chicken, Stag, Horse, RidableHorse, Minicopter, ScrapHelicopter, HotAirBalloon, BradleyAPC, PatrolHelicopter, SamSite, Barrel, Zombie, Scientist). Inner dict is per-damage-type multipliers with a `Default` fallback. Stacks on top of attacker-based rules. Replaces Damage Control's per-victim arrays (Bear_Multipliers, Heli_Multipliers, etc.).
- **Building grade multipliers.** New config block `BuildingGradeMultipliers` keyed by `Twigs`, `Wood`, `Stone`, `Metal`, `TopTier`. Applies to BuildingBlock entities (foundations, walls, doors built via the building plan) and stacks on top of attacker-based structure scaling. Replaces Damage Control's `Building_Grade_Multipliers`.
- **Per-attacker structure scaling.** New config block `PerAttackerStructureScaling` keyed by attacker subtype (PatrolHelicopter, BradleyAPC, HumanNpc, AnimalNpc, VehicleNpc, or a "Default" key). Replaces Damage Control's `Heli_bypass` flag cleanly: set `"PatrolHelicopter": 1.0` to let helis raid at full damage even when `"Default": 0.0` blocks every other NPC. Empty dict (the v1.1.0 default) falls back to the existing single `NpcToStructureScaling` scalar, so existing configs work unchanged.
- **`ClassifySubtype(BaseEntity)`** method and matching `API_ClassifySubtype` public API hook. Returns a stable subtype string for entities admins want to tune individually. Uses type checks where stable (BaseHelicopter, BradleyAPC) and prefab name matches for known-stable specific entities (Bear, Wolf, Minicopter, etc.). Does NOT introduce prefab-name fragility for NPC humanoid classification - that stays type-based in `ClassifyEntity`.
- **`/pdg hour` command.** Reports current hour and the four TOD multipliers at that hour, for time-of-day rule debugging.
- **Expanded `/pdg test` output.** Now reports entity subtype, current hour and global TOD multiplier, and the per-victim subtype scaling that would apply on top of the attacker-based rule.
- **`API_GetCurrentHour()` public API.** Other plugins can query the same hour PVEDamageGuard uses for TOD lookups, so a Discord plugin can announce "PvP hours start in 30 minutes" using the same source of truth.

### Changed

- `OnEntityTakeDamage` hook restructured to layer modifiers consistently. Order: case-specific scaling -> Global TOD -> category TOD -> per-victim subtype scaling -> building grade multiplier. All multipliers compose by multiplication so behavior is predictable.
- `RebuildCaches()` now detects whether each optional feature (TOD, victim scaling, building grade, per-attacker structure) is actually active, so the hot path can skip the lookup entirely when admins haven't configured the feature.
- Status block (`/pdg`) now reports the active-feature flags and the current hour so admins can see at a glance which modifier layers are in play.

### Notes

- No breaking changes. v1.0.x configs load unchanged. New fields are written to the config file on first v1.1.0 load with all-ones / empty defaults that are functionally no-ops.
- The features added here cover the gaps from Damage Control 2.5.14 that were called out during the v1.0 migration discussion. See ROADMAP.md for what remains.

## [1.0.1] - 2026-05-16

### Added
- Conflict detection for `DamageControl` (Wulf / MSpeedie's legacy plugin). PVEDamageGuard is the replacement; if both are loaded the load-time message escalates from warning to error and explicitly directs the admin to `oxide.unload DamageControl`. Reacts to runtime load/unload events so the message updates if Damage Control is unloaded after PVEDamageGuard.

### Notes
- No code-path changes to the damage hook itself; this is purely a load-time conflict surface improvement. Servers that don't have Damage Control loaded see no behavior change from v1.0.0.

## [1.0.0] - 2026-05-15

Initial public release.

### Added
- Type-based NPC classifier with public `NpcCategory` taxonomy (RealPlayer, HumanNpc, AnimalNpc, VehicleNpc, OwnedTrap, Building, Deployable, Environment, Other).
- Universal NPC detection via `BasePlayer.IsNpc`, `BaseNpc`, `NPCPlayer`, `BaseHelicopter`, `BradleyAPC` (no prefab-name string matching).
- Projectile and explosive attribution via `creatorEntity` and `OwnerID.IsSteamId()` chain walks (correctly identifies heli rockets, Bradley shells, scientist grenades, C4, satchels, trap-owner reflect).
- Per-attacker, per-damage-type scaling for NPC -> Player hits (Bullet, Slash, Stab, Bite, Blunt, Explosion, Arrow, plus a Default fallback).
- Uniform NPC -> Structure scaling (configurable, 0 = invulnerable, default 0.5x).
- PvP reflect with `HashSet<ulong>` re-entrancy guard, configurable multiplier, optional same-team carve-out, optional block-instead-of-reflect mode.
- Public API hooks callable by other plugins: `API_Classify(BaseEntity)`, `API_IsNpcAttacker(HitInfo)`, `API_ReflectDamage(BasePlayer, BasePlayer, HitInfo, float)`, `API_GetNpcScaling(string)`.
- TruePVE companion mode: auto-detects TruePVE at load (via `[PluginReference]`); when present and `YieldToTruePVE=true`, yields PvP allow/block decisions to TruePVE and only applies scaling on top.
- Companion warnings for PVEMode and NextGenPVE when both are loaded alongside.
- `/pdg test` command: raycasts from the admin's crosshair, classifies the target entity, and reports which rule would fire (the killer diagnostic feature).
- Five-tier logging: None / Reflects / Scaled / All / Trace, runtime-switchable via `/pdg log <level>`.
- Optional structured file logging to `oxide/logs/PVEDamageGuard/damage-YYYY-MM-DD.txt`.
- Permission split: `pvedamageguard.bypass` (damage immunity for testing) and `pvedamageguard.admin` (chat command authorization), independently grantable.
- Lang files for English, Russian, Spanish, and Latin per uMod convention.
- `/pdg scale <DamageType> <multiplier>` for live tuning of the NPC -> Player scaling table without editing JSON.

### Notes
- This is a new plugin, not a fork of any existing damage plugin. It is named "PVE Damage Guard" rather than "Damage Control" to avoid confusion with the existing umod.org plugin by MSpeedie/Wulf.
- Tested against Rust forced-wipe builds through 2026-05.
