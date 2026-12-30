---
title: Connecting Controls
description: Connect Godot checkboxes, sliders, and dropdowns to your game settings.
---

## Connect controls to settings

Once your settings are defined, you need a menu so players can view and change them. Godeco Settings stays out of your layout and styling—just wire up any Godot `Control` using three things:

- Read the current value with `setting.get_value()`.
- Save a player's change with `setting.set_value(new_value)`.
- Update the control when the setting changes elsewhere (such as **Reset** or **Undo**) by connecting to `setting.value_changed`.

If you build controls automatically from a list of settings, check specialized setting types before their parent types. A `GodecoSliderSetting` is also a `GodecoFloatSetting`, and a `GodecoOptionSetting` is also a `GodecoIntSetting`, so checking the more specific types first prevents them from falling back to a plain number field:

```gdscript
func create_editor(setting: GodecoSetting) -> Control:
    if setting is GodecoKeybindSetting:
        return create_keybind_editor(setting as GodecoKeybindSetting)
    if setting is GodecoOptionSetting:
        return create_option_editor(setting as GodecoOptionSetting)
    if setting is GodecoSliderSetting:
        return create_slider_editor(setting as GodecoSliderSetting)
    if setting is GodecoBoolSetting:
        return create_bool_editor(setting as GodecoBoolSetting)
    if setting is GodecoColorSetting:
        return create_color_editor(setting as GodecoColorSetting)
    if setting is GodecoIntSetting or setting is GodecoFloatSetting:
        return create_number_editor(setting)
    return Label.new()
```

Each helper function (`create_bool_editor`, `create_slider_editor`, `create_option_editor`, and so on) belongs in your menu script, as shown in the examples below.

## Checkbox

Use `set_pressed_no_signal()` when syncing from the setting back to the `CheckBox` so the control does not fire `toggled` in a loop:

```gdscript
func create_bool_editor(setting: GodecoBoolSetting) -> CheckBox:
    var checkbox := CheckBox.new()
    checkbox.text = setting.display_name
    checkbox.tooltip_text = setting.description
    checkbox.button_pressed = setting.get_value()
    checkbox.toggled.connect(_on_checkbox_toggled.bind(setting, checkbox))
    setting.value_changed.connect(_on_checkbox_setting_changed.bind(checkbox))
    return checkbox

func _on_checkbox_toggled(value: bool, setting: GodecoBoolSetting, checkbox: CheckBox) -> void:
    if not setting.set_value(value):
        checkbox.set_pressed_no_signal(setting.get_value())

func _on_checkbox_setting_changed(value: Variant, checkbox: CheckBox) -> void:
    if value is bool:
        checkbox.set_pressed_no_signal(value)
```

## Slider

Copy `min_value`, `max_value`, and `step` from the `GodecoSliderSetting` onto your `HSlider`, and use `set_value_no_signal()` when updating the slider from `value_changed`:

```gdscript
func create_slider_editor(setting: GodecoSliderSetting) -> HSlider:
    var slider := HSlider.new()
    slider.min_value = setting.min_value
    slider.max_value = setting.max_value
    slider.step = setting.step
    slider.value = setting.get_value()
    slider.value_changed.connect(_on_slider_changed.bind(setting, slider))
    setting.value_changed.connect(_on_slider_setting_changed.bind(slider))
    return slider

func _on_slider_changed(value: float, setting: GodecoSliderSetting, slider: HSlider) -> void:
    if not setting.set_value(value):
        slider.set_value_no_signal(setting.get_value())

func _on_slider_setting_changed(value: Variant, slider: HSlider) -> void:
    if value is float:
        slider.set_value_no_signal(value)
```

## Dropdown options

Loop through `setting.choices` to fill an `OptionButton` with each choice's label, tooltip description, and optional icon:

```gdscript
func create_option_editor(setting: GodecoOptionSetting) -> OptionButton:
    var editor := OptionButton.new()
    for index: int in setting.choices.size():
        var choice: GodecoSettingChoice = setting.get_choice(index)
        editor.add_item(choice.label, index)
        editor.set_item_tooltip(index, choice.description)
    editor.select(setting.get_value())
    editor.item_selected.connect(_on_option_selected.bind(setting, editor))
    setting.value_changed.connect(_on_option_setting_changed.bind(editor))
    return editor

func _on_option_selected(index: int, setting: GodecoOptionSetting, editor: OptionButton) -> void:
    if not setting.set_value(index):
        editor.select(setting.get_value())

func _on_option_setting_changed(value: Variant, editor: OptionButton) -> void:
    if value is int:
        editor.select(value)
```

> [!NOTE]
> `GodecoOptionSetting` and `GodecoFPSSetting` use integer indices (`0`, `1`, `2`, ...) in `get_value()` and `set_value()` so they match `OptionButton` directly. Each `GodecoSettingChoice.id` is the stable name written to the save file.

> [!TIP]
> If your menu has **Apply** and **Undo** buttons, pass draft settings from a `GodecoSettingsSession` into these functions instead of live settings from `GodecoSettings`. See [Editing Sessions](../saving-and-editing/editing-sessions.md).
