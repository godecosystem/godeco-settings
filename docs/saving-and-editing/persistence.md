---
title: Persistence
description: Control ConfigFile storage, autosave, dirty state, and save failures.
---

Godeco Settings reads and writes the `GodecoSettingsConfig.save_path` with `ConfigFile`. Section paths form ConfigFile sections, and setting IDs form keys.

For `gameplay.screen_shake.enabled`, for example, a saved file contains the equivalent of:

```ini
[gameplay.screen_shake]
enabled=true
```

## Defaults and sparse storage

Missing save files, missing keys, and invalid stored values use developer defaults. Option choices are stored by stable choice ID instead of integer index. Keybind settings store only overridden events.

Changing an ID or path creates a new storage key. Old values remain in the file and are not migrated.

> [!NOTE]
> Runtime `is_default()` compares the current value with the developer default. It does not indicate whether that value has been saved.

## Autosave

`auto_save` is false by default. With it disabled, call `save()` or `flush()` explicitly.

```gdscript
var error: Error = GodecoSettings.save()
if error != OK:
    push_error("Could not save settings: %d" % error)

var flush_error: Error = GodecoSettings.flush()
if flush_error != OK:
    push_error("Could not flush settings: %d" % flush_error)
```

- `save()` always attempts a write and returns an `Error`.
- `flush()` writes only if the controller is dirty.
- `auto_save_delay` defaults to `0.2` seconds and coalesces rapid edits.
- At scene exit, the controller flushes only if `auto_save` is enabled.

`begin_batch()` and `end_batch()` can coalesce storage scheduling for bulk edits. Sessions use batching internally when applying.

## Save failures

Connect to `GodecoSettings.save_failed` to handle manual or automatic failures:

```gdscript
GodecoSettings.save_failed.connect(_on_save_failed)

func _on_save_failed(error: Error) -> void:
    push_error("Settings save failed: %d" % error)
```

Failed writes do not clear pending dirty changes. A later `save()` can retry; `flush()` retries only when changes are dirty. In an editing session, a failed `apply()` restores active values and preserves the draft.

If an existing save file cannot be read, the addon uses defaults and backs up the original using `.backup`, with a numeric suffix for later backups. Backup failure blocks replacement until it can be retried.

> [!CAUTION]
> For selected-scene or selected-resource exports, include the configured settings resource and any resource dependencies in the export preset.

> [!WARNING]
> The addon does not create a project-owned schema automatically. A missing configured resource falls back to a resource containing no settings.
