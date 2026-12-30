---
title: Setting Types
description: Choose primitive, specialized, and engine-integrating setting resources.
---

All setting resources inherit `GodecoSetting` and expose `get_value()`, `set_value()`, `reset()`, `value_changed`, and `is_default()`.

| Type | Runtime value | Main fields | Behavior |
| --- | --- | --- | --- |
| `GodecoBoolSetting` | `bool` | `default_value` | Primitive toggle |
| `GodecoIntSetting` | `int` | `default_value` | Primitive integer |
| `GodecoFloatSetting` | `float` | `default_value` | Primitive float |
| `GodecoColorSetting` | `Color` | `default_value` | Primitive color |
| `GodecoOptionSetting` | `int` index | `choices`, `default_value` | Stable choice ID persists |
| `GodecoSliderSetting` | `float` | `min_value`, `max_value`, `step`, `default_value` | Range and snapping |
| `GodecoKeybindSetting` | `Array` of events | `action_id` | Captures InputMap events |
| `GodecoAudioSetting` | `float` linear volume | `bus_name`, range fields | Applies decibels to an audio bus |
| `GodecoFPSSetting` | `int` index | Fixed presets | Applies `Engine.max_fps` |
| `GodecoFullscreenSetting` | `int` mode | Fixed modes | Applies the window mode |

## Primitive and range types

```gdscript
var invert_y := GodecoBoolSetting.new()
invert_y.id = &"invert_y"
invert_y.default_value = false

var sensitivity := GodecoSliderSetting.new()
sensitivity.id = &"sensitivity"
sensitivity.min_value = 0.1
sensitivity.max_value = 3.0
sensitivity.step = 0.1
sensitivity.default_value = 1.0
```

`GodecoSliderSetting` rejects values outside the range, then snaps accepted values relative to `min_value` and clamps the result to the range.

## Options

`GodecoOptionSetting` exposes an integer index at runtime. Each choice is a `GodecoSettingChoice` with a stable ID, label, description, icon, and metadata dictionary.

```gdscript
var quality := GodecoOptionSetting.new()
quality.id = &"quality"
quality.choices = [
    GodecoSettingChoice.new(&"low", "Low"),
    GodecoSettingChoice.new(&"high", "High"),
]
quality.default_value = 1

var choice: GodecoSettingChoice = quality.get_choice_by_id(&"low")
```

At runtime use `get_choice(index)`, `get_choice_by_id(id)`, or `get_selected_choice()`. ConfigFile stores choice IDs rather than labels or indices. Legacy integer option values are migrated when the matching index is decoded.

Every option needs at least one choice, and choice IDs must be non-empty and unique.

## Engine integrations

- `GodecoAudioSetting` requires an existing bus. Its range must remain from `0.0` to `1.0`.
- `GodecoFPSSetting` presets are 30, 60, 90, 120, 144, 240, and No Limit. No Limit sets `Engine.max_fps = 0`.
- `GodecoFullscreenSetting` supports Windowed, Fullscreen, and Borderless modes.
- `GodecoKeybindSetting` captures InputMap events. Only overridden bindings are persisted.

> [!NOTE]
> Audio, FPS, fullscreen, and keybind settings apply values to Godot systems during initialization and edits. Boolean, integer, float, color, option, and slider types do not automatically apply project-specific behavior.
