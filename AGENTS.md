# LauringUI Development Instructions

## Project Context
- LauringUI is a World of Warcraft user interface addon written in Lua.
- The existing implementation targets WoW Anniversary TBC.
- The current migration target is World of Warcraft Forever.
- Target client version: 1.60.1.
- Target client build: 71139.
- Target interface version: 16001.
- Target Lua version: 5.1 with WoW-specific extensions.
- Do not assume that Anniversary TBC, Classic Era, Retail, Midnight, and Forever APIs are interchangeable.

## Workspace
- Addon repository: `C:/Development/WoW/LauringUI`
- Reference directory: `C:/Development/WoW/References`
- Treat all reference repositories as read-only.
- Restrict implementation changes to the LauringUI repository.
- Do not update, modify, or switch reference repository branches without explicit permission.

## Reference Sources

### Target Client
- `../References/WoWBlzCode/`
  - Primary Blizzard UI source and API reference.
  - Forever 1.60.1, build 71139.
  - Exact target client build match.
  - Prioritize this reference when sources disagree.
- `../References/WoW-UI-Source-Forever/`
  - Additional Blizzard Forever UI implementation reference.
  - Forever 1.60.1, build 71139.
  - Exact target client build match.
- `../References/WoW-Addons/`
  - Generated API documentation, Lua type definitions, and development references.
  - Forever build 70790, interface 16001.
  - Verify version-specific information against build 71139.

### Legacy and Supplementary References
- `../References/WoW-UI-Source-Anniversary/`
  - Anniversary TBC 2.5.6, build 70577.
  - Reference for understanding legacy Anniversary functionality and APIs.
- `../References/WoW-UI-Source/`
  - Retail 12.1.5, build 70961.
  - Use only as a supplementary implementation reference.
- `../References/oUF/`
  - Upstream oUF source.
  - Declares support for Forever interface 16001.
  - Verify actual Forever compatibility before adopting upstream changes.
- https://warcraft.wiki.gg/wiki/World_of_Warcraft_API
  - Supplementary API documentation.

## MCP Tools
- Use the configured `wowaddons` MCP server for targeted Forever API lookups.
- `forever_api(name)`: Look up exact API signatures, arguments, return values, structures, events, and legacy replacements.
- `forever_api_search(query)`: Discover APIs and identify deprecated or undocumented functions.
- `addon_guide()`: Look up Forever-specific addon development requirements.
- The MCP server currently documents build 70959.
- Resolve discrepancies using the target client source for build 71139.

## API Verification
- Verify unfamiliar, changed, deprecated, or version-specific APIs before implementation.
- Verify function signatures, arguments, return values, event payloads, and restrictions.
- Prefer targeted API lookups and source searches over reading entire reference directories.
- Inspect Blizzard's implementation when API behaviour or usage is unclear.
- Do not assume that an API exists in Forever merely because it exists in another WoW client.
- Do not invent API functions, events, constants, enums, or return values.
- Distinguish documented API behaviour from inferred implementation details.
- Treat missing documentation as uncertainty rather than proof that an API does not exist.
- Report unresolved API discrepancies and limitations.
- Use the wowaddons MCP server for quick API discovery and signature lookups.
- Use local source references for build-specific verification and implementation details.
- Search for specific symbols and relevant implementations before reading large files.
- Do not repeatedly verify an API that has already been verified during the current task unless new information warrants it.

## Migration
- Identify removed, deprecated, changed, and restricted APIs.
- Preserve existing functionality, configuration, and visual appearance wherever possible.
- Replace legacy APIs with verified Forever equivalents.
- Avoid compatibility layers for clients that are no longer targeted unless explicitly requested.
- Do not silently remove or disable existing functionality.
- Report features that cannot be preserved due to client restrictions.
- Migrate incrementally and keep changes focused on the relevant module.
- Avoid unrelated redesigns during migration.
- Preserve SavedVariables and existing user configurations wherever possible.
- Introduce configuration migrations when required to preserve existing settings.
- Do not begin migrating unrelated modules without explicit instructions.
- Identify shared dependencies before migrating individual modules.
- Distinguish mandatory compatibility changes from optional improvements.
- Do not introduce optional improvements during migration unless explicitly requested.

## Lua Conventions
- Use syntax and functionality supported by the Forever Lua runtime.
- Follow existing LauringUI naming, formatting, and architectural conventions.
- Prefer local variables and functions where appropriate.
- Prefer early returns and guard clauses.
- Avoid unnecessary global variables and namespace pollution.
- Avoid unnecessary table creation, closures, string allocations, and repeated computations in frequently executed code.
- Do not localize every global function indiscriminately.
- Reuse existing tables and objects where appropriate.
- Avoid unnecessary defensive nil checks that conceal underlying implementation errors.
- Use explicit nil checks when nil and false have different meanings.

## Architecture
- Inspect existing module architecture before implementing changes.
- Preserve the existing addon namespace and module initialization patterns.
- Reuse existing LauringUI utilities, configuration, database, and media functionality.
- Avoid introducing duplicate helpers or parallel implementations.
- Keep module-specific functionality within the appropriate module.
- Verify initialization dependencies and TOC file loading order.
- Avoid introducing unnecessary cross-module dependencies.
- Do not introduce new libraries without explicit permission.

## WoW API Restrictions
- Respect combat lockdown and protected frame restrictions.
- Avoid introducing taint or insecure modifications to protected UI elements.
- Verify whether APIs, return values, and frame operations are restricted in Forever.
- Account for secret values and restricted combat information where applicable.
- Do not perform arithmetic, comparisons, table indexing, or conditional logic on secret values where prohibited.
- Prefer supported native UI methods when displaying restricted values.
- Do not attempt to bypass Blizzard's addon restrictions.
- Do not assume that Retail restrictions apply identically to Forever.
- Investigate the root cause of taint and protected-action errors rather than suppressing them.

## Events and Frames
- Prefer event-driven updates over continuous OnUpdate handlers.
- Use OnUpdate only when continuous updates are necessary.
- Register only events supported by the target client.
- Verify event arguments and unit filtering.
- Use unit-specific event registration where appropriate and supported.
- Avoid duplicate event registrations and redundant frame updates.
- Reuse frames, textures, font strings, and other UI objects where practical.
- Avoid unnecessary frame creation and allocation during combat.
- Respect frame lifecycle, visibility, and initialization requirements.
- Ensure frame dimensions and required attributes are initialized before use.

## Performance
- Pay particular attention to UnitFrames, Nameplates, Auras, and frequently executed event handlers.
- Avoid repeated API calls when results can safely be reused.
- Avoid unnecessary allocations in high-frequency update paths.
- Avoid repeated layout calculations when configuration has not changed.
- Cache stable information where appropriate.
- Do not cache dynamic information without a reliable invalidation strategy.
- Avoid excessive event processing and unnecessary updates to unchanged UI elements.
- Prioritize correctness and maintainability over speculative micro-optimizations.

## oUF
- Inspect the bundled oUF implementation before modifying UnitFrames or Nameplates.
- Treat the bundled oUF version as the existing implementation baseline.
- Compare bundled functionality with upstream oUF when investigating compatibility issues.
- Follow oUF element lifecycle, event registration, update, and override conventions.
- Prefer supported oUF extension points over direct library modifications.
- Do not modify the bundled oUF library without a justified requirement.
- Do not replace or upgrade oUF without verifying Forever compatibility.
- Review upstream changes before adopting them.

## Verification
- Validate Lua syntax using compatible tools when available.
- Verify TOC declarations, dependencies, and file loading order.
- Review changes for API compatibility, taint, combat lockdown, secret-value restrictions, and performance issues.
- Verify that existing configuration and SavedVariables remain compatible.
- Identify changes requiring in-game testing.
- Provide specific in-game testing instructions when runtime verification is required.
- Never claim that in-game behaviour has been verified unless it has actually been tested.

## Development Tools
- Lua interpreter: 5.1.5.
- Lua compiler (luac): 5.1.5.
- Lua Language Server: 3.19.2.
- Use the project-specific `.luarc.json` for static analysis.
- Validate modified Lua files using `luac -p`.
- Run syntax validation across all tracked Lua files after significant migration changes.
- Use LuaLS diagnostics to identify potential compatibility issues and regressions.
- Treat LuaLS diagnostics as investigation leads, not definitive proof of API incompatibility.
- Verify suspected API incompatibilities against the target client build.
- Do not modify valid code solely to eliminate false-positive diagnostics.
- Do not suppress diagnostics globally to conceal implementation problems.
- If validation tools cannot run inside the sandbox, report the limitation and request permission when necessary.

### Pre-Migration Validation Baseline
- All 171 tracked Lua files passed Lua 5.1 syntax validation.
- LuaLS reported 2,905 diagnostics across 164 files.
- Error-level diagnostics: 0.
- Undefined-global diagnostics: 2,104.
- Undefined-field diagnostics: 99.
- Generated Forever API definitions target build 70790 and are incomplete.
- Compare subsequent validation results against this baseline rather than expecting zero diagnostics.