# oUF embed and migration sources

LauringUI embeds upstream oUF commit `8d989fcf3de2869c7a3d3fb7a09caabdf1ac5579` (`14.3.1-1-g8d989fc`). The embed consists of the scripts listed in upstream `oUF.xml`, that manifest, and `LICENSE.txt`. The standalone TOC and packager are omitted. The upstream version token therefore reports `devel`. LauringUI loads the XML through `Libs/Load_Libs.xml`, so upstream initializes `ns.oUF` in the parent addon's namespace.

## Archived source

This directory is outside the addon load path. The source is from LauringUI commit `dce18f96c47c3730becc3f5119f3c5f83745b5da`.

| File | Migration use |
| --- | --- |
| `RaidAuras.lua` | Siweia's shared raid scan. Preserve encounter priorities, corner buffs, debuff indicators, and dispel highlighting when porting the layout to Forever aura containers. |
| `HealPredictionAndAbsorb.lua` | Archived implementation of the two incoming-heal bars, colors, clipping, and plate fade. |
| `MasterLooterIndicator.lua` | Retains the former element for appearance and behavior comparisons with upstream's Forever implementation. |
| `inline-changes.patch` | Differences in shared Lua files between upstream tag `10.1.1` and the former bundle. Paths are relative to the old upstream tree. Use these hunks for porting individual behaviors, including raid-health polling, vehicle combo points, rune colors, pet happiness, cast handling, eventless units, and Blizzard-frame handling. The patch includes version drift as well as project edits. |
| `LICENSE` | License and attribution accompanying the former bundle. |

## Health, power and roles on Forever

Raid health follows oUF's health and connection events. Existing profiles retain `FrequentHealth` and `HealthFrequency`. The raid panel no longer offers polling controls. General settings control native exponential interpolation for unit health, power and nameplate health. Smoothing defaults to enabled, matching the previous layout. The account retains `SmoothAmount`. Build 71139 exposes immediate and exponential interpolation without an adjustable coefficient.

Health and power tags retain their names and arguments. With restricted values, compact amounts use the client's abbreviation rules. Current/max and percentage modes can display both values at full capacity, missing amounts use whole numbers with zero suppressed, and missing percentages can display 0.0. Eclipse direction appears after the client sends its first direction event. Restricted signed Eclipse values use the native display value.

Group frames use Blizzard's role helper with LauringUI textures and the saved role mode. A hidden damage icon can reserve its width when the role is restricted. Plates use their normal selection color when threat information is restricted.

## Native heal prediction

The Health element displays the player's incoming heals in green followed by other healers' incoming heals in cyan. The calculator clamps their combined extent to missing health and uses incoming heals at their full value even when a heal absorb is present. The prediction overlay clips to the visible health bar during smoothing and inherits personal nameplate fades.

LauringUI now uses only the heals reported by the Forever client. Removing LibHealComm-4.0 and its bundled ChatThrottleLib ends LauringUI's LHC40 broadcasts. Other addons relying on those messages need their own provider. HoT ticks and delayed heals appear only when the client includes them in its predictions.

## Remaining integration work

Migrate auras and cast timing. Replace the plate combat-log interrupt subscription with the unit cast callback. The layout still assigns the legacy raid-aura fields. Their archived handler is unloaded pending migration.
