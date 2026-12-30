---
title: Custom Settings
description: Create your own setting types and custom setting generators when the built-in ones are not enough.
---

## Create a custom setting type

Sometimes your game needs an option with its own preset choices, special validation, or automatic engine behavior that none of the built-in types cover. You can create a custom setting script by extending the closest built-in setting class (such as `GodecoOptionSetting` or `GodecoSliderSetting`), or by extending `GodecoSetting` directly for a completely new value type.

Here is a reusable difficulty setting built on `GodecoOptionSetting`:

```gdscript title="difficulty_setting.gd"
@tool
class_name DifficultySetting
extends GodecoOptionSetting

func _init() -> void:
    id = &"difficulty"
    choices = [
        GodecoSettingChoice.new(&"story", "Story"),
        GodecoSettingChoice.new(&"normal", "Normal"),
        GodecoSettingChoice.new(&"expert", "Expert"),
    ]
    default_value = 1
```

Once your script has a `class_name`, you can add it to any section in `res://godeco_settings.config.tres` directly from the Inspector. When the game starts, `GodecoSettings` makes a live working copy of each setting resource so your saved `.tres` file is never modified while playing.

## Methods you can override

Override any of these methods on your custom setting subclass to control how it validates, applies, and saves values:

| Method | When to override it |
| --- | --- |
| `get_registration_error()` | Return an error message if the setting's Inspector fields are misconfigured |
| `prepare_runtime()` | Capture live game or engine state right after the setting is copied at startup |
| `is_valid_value(value)` | Return `false` to reject invalid values |
| `normalize_value(value)` | Clean up or snap an accepted value (for example, clamping a number) |
| `apply_value(value)` | Apply the value to your game or engine (such as updating audio volume) whenever it loads or changes |
| `copy_value(value)` | Return a deep copy if your value is an `Array` or `Dictionary` that can be edited in place, so drafts stay isolated |
| `copy_runtime_to(draft)` | Copy temporary in-game fields (that are not `@export` properties) into a `GodecoSettingsSession` draft copy |
| `should_store_value(value)` | Return `false` to skip writing a value to the save file (for example, when it matches the default) |
| `encode_value(value)` | Convert the in-game value into the format you want written to the `.cfg` file |
| `decode_value(value)` | Convert a value read from the `.cfg` file back into the in-game value |
| `get_choices()` | Return choice labels as a `PackedStringArray` for index-based settings |

## Create a setting generator

If you want to generate settings automatically at startup—such as a list of installed mods, available languages, or custom actions—subclass `GodecoSettingsProvider` and add it to `GodecoSettingsConfig.providers`:

```gdscript title="custom_provider.gd"
@tool
class_name ExampleProvider
extends GodecoSettingsProvider

func _init() -> void:
    id = &"example"
    section_id = &"gameplay"

func get_setting_definitions() -> Array[GodecoSetting]:
    var definitions: Array[GodecoSetting] = []
    var setting := GodecoBoolSetting.new()
    setting.id = &"example_toggle"
    setting.default_value = true
    definitions.append(setting)
    return definitions
```

Return an ordered `Array[GodecoSetting]` with each setting's short `id` filled in. Any setting you added manually to that section in `GodecoSettingsConfig` takes priority over a generated setting with the same `id`.

> [!NOTE]
> Never store live engine handles or temporary in-game state in `@export` fields on a setting resource. Capture that state in `prepare_runtime()` and pass it to editing sessions in `copy_runtime_to()`.
