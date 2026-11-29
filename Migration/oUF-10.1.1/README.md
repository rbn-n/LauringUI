# oUF embed and migration sources

LauringUI embeds upstream oUF commit `8d989fcf3de2869c7a3d3fb7a09caabdf1ac5579` (`14.3.1-1-g8d989fc`). The embed consists of the scripts listed in upstream `oUF.xml`, that manifest, and `LICENSE.txt`. The standalone TOC and packager are omitted. The upstream version token therefore reports `devel`. LauringUI loads the XML through `Libs/Load_Libs.xml`, so upstream initializes `ns.oUF` in the parent addon's namespace.

## Archived source

This directory is outside the addon load path. The source is from LauringUI commit `dce18f96c47c3730becc3f5119f3c5f83745b5da`.

| File | Migration use |
| --- | --- |
| `RaidAuras.lua` | Siweia's shared raid scan. Preserve encounter priorities, corner buffs, debuff indicators, and dispel highlighting when porting the layout to Forever aura containers. |
| `HealPredictionAndAbsorb.lua` | Preserve the two incoming-heal bars, player/other colors, clipping, and plate fade when porting to upstream Health. LibHealComm and ChatThrottleLib remain in the library manifest during this stage. |
| `MasterLooterIndicator.lua` | Retains the former element for appearance and behavior comparisons with upstream's Forever implementation. |
| `inline-changes.patch` | Differences in shared Lua files between upstream tag `10.1.1` and the former bundle. Paths are relative to the old upstream tree. Use these hunks for porting individual behaviors, including raid-health polling, vehicle combo points, rune colors, pet happiness, cast handling, eventless units, and Blizzard-frame handling. The patch includes version drift as well as project edits. |
| `LICENSE` | License and attribution accompanying the former bundle. |

## Remaining integration work

Port the header arguments, active-unit access, and nameplate driver callbacks first. Then migrate prediction, health update settings, smoothing, power and role callbacks, tags, auras, and cast timing. Replace the plate combat-log interrupt subscription with the unit cast callback. The layout still assigns the legacy prediction and raid-aura fields. Their archived handlers are deliberately unloaded pending those migrations.
