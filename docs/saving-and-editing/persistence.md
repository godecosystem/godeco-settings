---
title: Saving Settings
description: Control how player settings are saved, autosaved, and recovered if a save file breaks.
---

## How values are saved

Players expect their volume, graphics, and control choices to still be there the next time they launch your game. Godeco Settings saves and loads player choices in a standard Godot `ConfigFile` at `GodecoSettingsConfig.save_path` (default: `user://settings.cfg`).

Each setting's section path becomes the `[section]` header in the file, and its short ID becomes the key. For example, `gameplay.screen_shake.enabled` is saved like this:

```ini
[gameplay.screen_shake]
enabled=true
```

## Defaults and what gets saved

If the save file does not exist yet—or if a single key is missing or contains an invalid value—the addon safely falls back to the setting's `default_value`.

- Dropdown options (`GodecoOptionSetting` and `GodecoFPSSetting`) save the choice's stable `id` rather than its list index.
- Keybind settings (`GodecoKeybindSetting`) only write bindings that the player actually changed; untouched actions stay out of the save file.
- If you rename a section or setting ID later, the new path starts at its default value. Any value saved under the old path is left alone in the file.

> [!NOTE]
> Calling `is_default()` checks whether a setting currently matches your `default_value`. It does not tell you whether the value has been written to disk yet.

## Manual saving and autosave

`auto_save` is off (`false`) by default so you decide when disk writes happen. When `auto_save` is off, call `save()` or `flush()` from your code:

```gdscript
var error: Error = GodecoSettings.save()
if error != OK:
    push_error("Could not save settings: %d" % error)

var flush_error: Error = GodecoSettings.flush()
if flush_error != OK:
    push_error("Could not flush settings: %d" % flush_error)
```

| Method or setting | What it does |
| --- | --- |
| `GodecoSettings.save()` | Always writes the config file to disk right away and returns an `Error`. |
| `GodecoSettings.flush()` | Writes to disk only if there are unsaved changes. |
| `auto_save = true` | Saves automatically after changes and flushes any unsaved changes when the game closes. |
| `auto_save_delay` (`0.2` s default) | Waits briefly after each change so rapid edits (like dragging a volume slider) combine into a single disk write. |

If your script updates many settings at once while `auto_save` is on, wrap the edits in `GodecoSettings.begin_batch()` and `GodecoSettings.end_batch()` so they trigger one save at the end instead of several. Editing sessions already do this automatically when you call `apply()`.

## Errors and broken files

Connect to `GodecoSettings.save_failed` if you want to show a warning or log an error whenever a manual or automatic save fails:

```gdscript
func _ready() -> void:
    GodecoSettings.save_failed.connect(_on_save_failed)

func _on_save_failed(error: Error) -> void:
    push_error("Settings save failed: %d" % error)
```

If a save fails, the pending changes stay marked as unsaved so a later `save()` or `flush()` can try again. Inside a `GodecoSettingsSession`, a failed `apply()` restores the previous active values and keeps the player's draft intact so they can retry.

If an existing save file is corrupted or cannot be read, the addon loads your default values and backs up the broken file next to it with a `.backup` suffix (adding a number if an earlier backup already exists) before writing a fresh file. If creating the backup fails, saving is paused until the backup can succeed.

> [!CAUTION]
> When exporting with **Export selected scenes** or **Export selected resources**, remember to include your `GodecoSettingsConfig` file (such as `res://godeco_settings.config.tres`) and any resource files it references in your export preset.

> [!WARNING]
> The addon does not create `res://godeco_settings.config.tres` automatically. If that file is missing, your game falls back to an empty config with no settings.
