# Changelog

## 0.1.0 - Unreleased

Initial public alpha.

- Added typed resource definitions, ordered sections, and runtime discovery.
- Added ConfigFile persistence with delayed autosave and explicit flushing.
- Added stable option IDs with automatic migration from integer saves.
- Added ordered, extensible `GodSettingChoice` resources with labels, descriptions, icons, free-form
  metadata, and support for project-defined subclasses.
- Added aliases for renamed setting and section IDs.
- Added provider-generated settings and automatic InputMap integration.
- Added structured initialization diagnostics.
- Added optional AudioServer, Engine FPS, and DisplayServer integrations.
- Changed the FPS integration to stable 30, 60, 90, 120, 144, 240, and No Limit presets with
  migration from legacy raw integer saves.
- Added a portable tabbed options menu, a practical game-jam configuration, and a separate
  all-setting-types showcase.
