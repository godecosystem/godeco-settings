---
title: Settings Schema
description: Define sections, settings, paths, and persistence configuration.
---

`GodecoSettingsConfig` is the project-owned resource that describes the settings registry.

| Field | Type | Default | Purpose |
| --- | --- | --- | --- |
| `save_path` | `String` | `user://settings.cfg` | ConfigFile destination |
| `auto_save` | `bool` | `false` | Save after runtime changes |
| `auto_save_delay` | `float` | `0.2` | Seconds to coalesce autosave writes |
| `sections` | `Array[GodecoSettingsSection]` | `[]` | Ordered top-level categories |
| `providers` | `Array[GodecoSettingsProvider]` | `[]` | Optional generated definitions |

The plugin reads the resource path from `godecosystem/settings/config_path`. Its default is `res://godeco_settings.config.tres`. If that setting is absent, the plugin also recognizes the legacy `god_settings/config_path`; the new setting wins when both exist.

> [!WARNING]
> If the configured resource is missing, the addon warns and loads `res://addons/godeco_settings/default.config.tres`, which has no settings.

## Sections

Create sections and nested sections with `GodecoSettingsSection`.

| Field | Type | Purpose |
| --- | --- | --- |
| `id` | `StringName` | Local key; unique among sibling sections |
| `display_name` | `String` | Optional label; blank uses the capitalized ID |
| `description` | `String` | Optional category text |
| `settings` | `Array[GodecoSetting]` | Ordered settings in this section |
| `sections` | `Array[GodecoSettingsSection]` | Ordered child sections |

IDs must be non-empty. Setting IDs must be unique among siblings; the same local ID may appear under different sections.

```gdscript title="Create a nested schema"
var config := GodecoSettingsConfig.new()

var gameplay := GodecoSettingsSection.new()
gameplay.id = &"gameplay"

var screen_shake := GodecoSettingsSection.new()
screen_shake.id = &"screen_shake"

var enabled := GodecoBoolSetting.new()
enabled.id = &"enabled"
enabled.default_value = true

screen_shake.settings.append(enabled)
gameplay.sections.append(screen_shake)
config.sections.append(gameplay)
config.save_path = "user://settings.cfg"
```

This creates `gameplay.screen_shake.enabled`.

## Paths and order

Paths separate IDs with periods. Escaping is only needed when an ID itself contains a period or backslash.

```gdscript
GodecoSettings.get_setting(&"controls.aim\\.axis")
GodecoSettings.get_section(&"gameplay.screen_shake")
GodecoSettings.get_settings(&"gameplay")
```

`get_settings()` includes descendants of the selected section. With no section argument, it returns every setting. Array order determines display order and is retained by the registry.

> [!NOTE]
> Runtime IDs and paths cannot be changed after registration. Changing a setting or section key changes its full path; values under the old key remain untouched.
