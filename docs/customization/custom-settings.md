---
title: Custom Settings
description: Extend typed setting resources with validation, normalization, and engine behavior.
---

Extend the nearest typed setting for a domain-specific primitive, or extend `GodecoSetting` for a custom runtime representation.

## Example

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

Use custom resource scripts in a project-owned schema. The addon duplicates definitions for runtime use.

## Public hooks

| Hook | Default purpose |
| --- | --- |
| `get_registration_error()` | Validate definition metadata before duplication |
| `prepare_runtime()` | Capture engine or resource state after duplication |
| `is_valid_value(value)` | Reject values outside the domain |
| `normalize_value(value)` | Convert an accepted value to canonical form |
| `apply_value(value)` | Apply the normalized value to your project or engine |
| `copy_value(value)` | Deep-copy mutable runtime values for sessions |
| `copy_runtime_to(draft)` | Copy non-exported runtime state into a draft |
| `should_store_value(value)` | Omit default-equivalent or transient values |
| `encode_value(value)` | Convert runtime values to ConfigFile values |
| `decode_value(value)` | Convert ConfigFile values to runtime values |
| `get_choices()` | Return generic labels for index-based settings |

## Custom provider

A provider generates ordered definitions during registry initialization:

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

`GodecoSettingsProvider.get_setting_definitions()` returns definitions with local IDs. Configured settings take precedence over generated settings.

> [!NOTE]
> Keep engine handles and other runtime-only state outside exported definition resources. Use `prepare_runtime()` and `copy_runtime_to()` for state required by sessions.
