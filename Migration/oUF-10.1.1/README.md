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

## Standard auras on Forever

Unit frames and nameplates use pinned oUF's native aura groups. Boss and arena keep separate buff and debuff anchors. The native buttons own their icon, tooltip, cooldown, remaining-duration text and application count. Blizzard clears the aura assignment on release. Nameplates retain mouse passthrough and the rectangular icon ratio. The saved lists and display settings keep their existing keys.

| Filter or setting | Build 71139 behavior |
| --- | --- |
| All, player-owned, stealable, dispel type, nameplate-show-all | Blizzard evaluates these predicates inside the container. NPC dispel inclusion is additional to the selected plate mode. Name-only plates use the whitelist alone. |
| Spell whitelist and blacklist | The client permits identity matching for helpful auras on assistable units, helpful auras on player-controlled or group units, harmful auras on non-assistable units, and spells flagged never secret. Elsewhere it rejects whitelist candidates and ignores spell exclusions. A blacklisted ID takes precedence on ordinary plates wherever ID matching is allowed. |
| Color by DoT | Health coloring uses readable player-owned harmful spell IDs. During aura restrictions the plate returns to its normal health color. |
| Desaturation | Ownership-specific harmful groups on plates, bosses and arenas can desaturate foreign debuffs. A combined target group displaying all debuffs uses full color to retain its shared debuff limit and flow after the buffs. |
| Ordering and wrapping | Native groups follow filter priority, then aura instance ID. Groups can change the ordering seen with the former index scan. Nameplates and separate boss/arena debuffs use a rectangular grid with exactly the configured icon budget. When that budget does not divide evenly into the available columns, rows can wrap earlier. The plate grid leaves room for timers and counts. |
| Styling changes during restrictions | Native groups continue updating. Edits to existing pooled buttons apply after the aura restriction ends. Blizzard supplies the dispel-border artwork and drives countdown timing. |

## Custom raid indicators on Forever

Party and raid frames use native aura groups for the two bottom-center encounter icons, the three icons at each right corner, and the four bottom-left debuffs (three across, growing upward). The player, group units and party pets use a native dispel slot over Health. oUF changes each container's unit on reassignment. Blizzard releases its buttons and clears their bound icon, duration, count and tooltip when an aura disappears.

- Encounter groups use the configured instance list and priorities 6 through 1. Equal priorities use the native reverse expiration sort, which places permanent effects first. Priority 6 uses a pulsing glow. The archived dispel-mode setting never assigned a center-icon priority; its saved value is retained. Health highlighting has its own switch.
- Identity filtering follows the build 71139 rules above. Most harmful encounter IDs on assistable units cannot produce a custom icon or be blacklisted. Corner rules use exact IDs and the configured ownership flag. Alternate spell ranks sharing a name need their own entries.
- Each display has an independent native assignment. An eligible harmful aura can appear in more than one display. Within a corner, harmful effects precede helpful effects, and all-caster rules precede owner-only rules. The two center icons and each corner share a clipped row across priority or ownership groups. Artwork and text extending beyond those rows may be cropped.
- Blizzard-style debuffs use the client's raid visibility and debuff ordering. Click-through applies to all four icons. The dispel overlay uses the client's current player-dispellable filter and the existing type colors at half opacity. With multiple eligible dispels it selects by aura instance ID.
- Group filters and bounds update when settings change. Size and mouse edits to existing protected buttons finish when aura restrictions lift. No aura scan, expiration arithmetic or spell-ID lookup against live aura data runs in addon Lua.

## Castbars and interrupts on Forever

Unit frames and nameplates use pinned oUF's status bar timer and a native duration text binding. Casts show elapsed and total seconds; channels show remaining and total seconds, to one decimal place. Normal stops follow oUF's next-update hide. The former frame-rate-dependent fade and infinity substitution are gone. Nameplates retain the half-second failure or interruption hold, fading over its final tenth of a second. The animation also ends a hold when the upstream countdown lands exactly on zero. Player latency uses oUF's network-latency estimate. Positive player cast pushback colors the total red; channel pushback uses the updated native duration.

Cast names and icons pass directly to their widgets. Native color selection and shield opacity support restricted interruptibility. Nameplate major-spell glow and player channel tick marks require a readable spell ID. The saved spell list is unchanged. Target names with restricted identity use neutral text color.

Nameplate interruption text uses the interrupter GUID supplied to `PostCastInterrupted` when the GUID and resolved identity are readable. Otherwise the bar displays the localized generic interrupt message. Nameplates no longer subscribe to combat-log interrupts. The shared combat-log dispatch in `Init.lua` remains a separate compatibility issue for consumers of that event.
