---
title: Setting Types
description: Pick the right setting resource for toggles, numbers, sliders, dropdowns, keybinds, and Godot engine options.
---

## Available setting types

Different game options need different kinds of values: an on/off toggle for subtitles, a range slider for mouse sensitivity, a dropdown for graphics quality, or a keybind for jumping. Pick a built-in setting type so each option validates its own values automatically.

Every setting type shares the same basic methods: `get_value()`, `set_value(value)`, and `reset()`.

| Type | Value in code | Main fields | What it is for |
| --- | --- | --- | --- |
| `GodecoBoolSetting` | `bool` | `default_value` | On/off toggles |
| `GodecoIntSetting` | `int` | `default_value` | Whole numbers |
| `GodecoFloatSetting` | `float` | `default_value` | Decimal numbers |
| `GodecoColorSetting` | `Color` | `default_value` | Color choices |
| `GodecoOptionSetting` | `int` index | `choices`, `default_value` | Dropdown or list choices; saves a stable choice ID |
| `GodecoSliderSetting` | `float` | `min_value`, `max_value`, `step`, `default_value` | Numbers limited to a range with step snapping |
| `GodecoKeybindSetting` | `Array` of `InputEvent` | `action_id` | Remappable Input Map actions |
| `GodecoAudioSetting` | `float` (`0.0` to `1.0`) | `bus_name`, range fields | Volume slider that updates a Godot audio bus |
| `GodecoFPSSetting` | `int` index | Fixed presets | Frame rate cap that updates `Engine.max_fps` |
| `GodecoFullscreenSetting` | `int` mode | Fixed modes | Window mode that updates Godot's window |

## Basic and slider types

Use `GodecoBoolSetting`, `GodecoIntSetting`, `GodecoFloatSetting`, `GodecoColorSetting`, and `GodecoSliderSetting` for your own gameplay and UI options:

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

`GodecoSliderSetting` rejects any value outside `min_value` and `max_value`, snaps valid values to `step` starting from `min_value`, and keeps the final number inside the range.

## Dropdown options

Use `GodecoOptionSetting` when the player picks from a fixed list of choices, such as graphics quality or difficulty. Each entry in `choices` is a `GodecoSettingChoice` with a stable `id`, a display `label`, an optional `description` and `icon`, and a `metadata` dictionary for extra data your game needs.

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

While the game is running, `get_value()` returns the selected index (`0`, `1`, and so on), which plugs straight into a Godot `OptionButton`. In the save file, the addon writes the choice's `id` (such as `"high"`) instead of the index or label. That way you can rename labels or reorder choices later without breaking players' saved settings. Older save files that stored integer indices are still loaded and converted automatically.

Use `get_choice(index)`, `get_choice_by_id(id)`, or `get_selected_choice()` to read the full `GodecoSettingChoice` resource.

> [!IMPORTANT]
> Every `GodecoOptionSetting` must have at least one choice, and every choice `id` must be non-empty and unique within that option.

## Built-in Godot engine settings

Four setting types automatically update Godot when the game loads and whenever the player changes them:

- `GodecoAudioSetting` — controls a Godot audio bus (such as `Master`). The bus must already exist in your project's audio bus layout, and the slider range must stay between `0.0` and `1.0`.
- `GodecoFPSSetting` — offers fixed presets for 30, 60, 90, 120, 144, 240, and No Limit. Choosing No Limit sets `Engine.max_fps = 0`.
- `GodecoFullscreenSetting` — switches between Windowed, Fullscreen, and Borderless window modes.
- `GodecoKeybindSetting` — updates a Godot Input Map action. Only player-changed bindings are written to the save file.

> [!NOTE]
> Only the audio, FPS, fullscreen, and keybind types change Godot automatically. All other setting types store and validate values for your own game scripts to read with `get_value()` or `value_changed`.
