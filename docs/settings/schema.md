---
title: Settings Config
description: Organize your game's sections, settings, paths, and save options in a config resource.
---

## Configuration resource

Before your game can read or save options, it needs a list of what those options are and where to store them. A `GodecoSettingsConfig` resource holds that whole setup in one place: your save file path, autosave settings, ordered sections, and any optional setting generators.

| Field | Type | Default | What it does |
| --- | --- | --- | --- |
| `save_path` | `String` | `user://settings.cfg` | Where player choices are saved in a Godot config file |
| `auto_save` | `bool` | `false` | Saves automatically whenever a setting changes |
| `auto_save_delay` | `float` | `0.2` | Seconds to wait before saving so rapid edits (like dragging a slider) write to disk once |
| `sections` | `Array[GodecoSettingsSection]` | `[]` | Top-level categories in the order you want them listed |
| `providers` | `Array[GodecoSettingsProvider]` | `[]` | Optional generators that create settings automatically, such as Input Map keybinds |

When the game starts, the plugin loads the config file set in **Project Settings** under `godecosystem/settings/config_path` (default: `res://godeco_settings.config.tres`). If that setting is not present, it also checks the older `god_settings/config_path` setting; when both exist, `godecosystem/settings/config_path` wins.

> [!WARNING]
> If the file at `godecosystem/settings/config_path` is missing, the addon logs a warning and falls back to `res://addons/godeco_settings/default.config.tres`, which has no settings.

## Sections

Use `GodecoSettingsSection` to group related options into categories such as `gameplay`, `display`, or `audio`. Sections can also contain child sections for sub-groups like `gameplay.screen_shake`.

| Field | Type | What it does |
| --- | --- | --- |
| `id` | `StringName` | Short internal name; must be unique among sibling sections |
| `display_name` | `String` | Label shown in menus; if left blank, Godot uses the capitalized `id` |
| `description` | `String` | Optional helper text for the category |
| `settings` | `Array[GodecoSetting]` | Settings inside this section, in display order |
| `sections` | `Array[GodecoSettingsSection]` | Nested child sections, in display order |

Every section and setting must have a non-empty `id`. Sibling settings in the same section cannot share an `id`, though different sections can both have a setting with the same short name (such as `enabled`).

You usually build this structure in the Godot Inspector, or you can assemble it in code like this:

```gdscript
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

This creates a setting at the full path `gameplay.screen_shake.enabled`.

## Paths and order

Full paths join each section ID and setting ID with periods (`.`). If an ID itself contains a literal period or backslash, escape it with a backslash in the path:

```gdscript
GodecoSettings.get_setting(&"controls.aim\\.axis")
GodecoSettings.get_section(&"gameplay.screen_shake")
GodecoSettings.get_settings(&"gameplay")
```

- `GodecoSettings.get_settings(&"gameplay")` returns all settings in `gameplay` and its nested subsections in order.
- Calling `GodecoSettings.get_settings()` with no argument returns every setting in the config.
- The order of your `sections` and `settings` arrays controls the order returned by `get_sections()` and `get_settings()`, so arranging items in the Inspector sets your menu order too.

> [!NOTE]
> Once settings are loaded when the game starts, their IDs and full paths are locked. If you rename a section or setting ID later, it becomes a new path with its default value, and any saved value under the old path stays untouched in the player's config file.
