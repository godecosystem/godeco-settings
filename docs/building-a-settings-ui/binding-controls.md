---
title: Binding Controls
description: Bind built-in controls to runtime settings and session drafts.
---

Godeco Settings deliberately leaves layout and styling to the project. Bind controls with `get_value()`, `set_value()`, and `value_changed`.

The following dispatch example is illustrative, not standalone code. It assumes that `create_option_editor()`, `create_slider_editor()`, `create_bool_editor()`, and the other project-defined editor factories exist in your UI script.

Render specialized subclasses before their parent classes. For example, a slider is a float, and an option is an integer:

```gdscript
func create_editor(setting: GodecoSetting) -> Control:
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
    if setting is GodecoKeybindSetting:
        return create_keybind_editor(setting as GodecoKeybindSetting)
    return Label.new()
```

## Checkbox

```gdscript
func create_bool_editor(setting: GodecoBoolSetting) -> CheckBox:
    var checkbox := CheckBox.new()
    checkbox.text = setting.display_name
    checkbox.tooltip_text = setting.description
    checkbox.button_pressed = setting.get_value()
    checkbox.toggled.connect(func(value: bool) -> void:
        if not setting.set_value(value):
            checkbox.set_pressed_no_signal(setting.get_value())
    )
    setting.value_changed.connect(func(value: bool) -> void:
        checkbox.set_pressed_no_signal(value)
    )
    return checkbox
```

## Slider

Copy the range and step onto the control:

```gdscript
func create_slider_editor(setting: GodecoSliderSetting) -> HSlider:
    var slider := HSlider.new()
    slider.min_value = setting.min_value
    slider.max_value = setting.max_value
    slider.step = setting.step
    slider.value = setting.get_value()
    slider.value_changed.connect(func(value: float) -> void:
        if not setting.set_value(value):
            slider.set_value_no_signal(setting.get_value())
    )
    setting.value_changed.connect(func(value: float) -> void:
        slider.set_value_no_signal(value)
    )
    return slider
```

## Options

Use choice resources to populate labels, descriptions, icons, and metadata:

```gdscript
func create_option_editor(setting: GodecoOptionSetting) -> OptionButton:
    var editor := OptionButton.new()
    for index: int in setting.choices.size():
        var choice: GodecoSettingChoice = setting.get_choice(index)
        editor.add_item(choice.label, index)
        editor.set_item_tooltip(index, choice.description)
    editor.select(setting.get_value())
    editor.item_selected.connect(func(index: int) -> void:
        if not setting.set_value(index):
            editor.select(setting.get_value())
    )
    setting.value_changed.connect(func(value: int) -> void:
        editor.select(value)
    )
    return editor
```

> [!NOTE]
> `GodecoOptionSetting` and `GodecoFPSSetting` use integer runtime values. `GodecoSettingChoice.id` is the stable persisted identity, not the runtime index.

For Apply/Undo workflows, create controls from `GodecoSettingsSession` settings rather than from active settings. See [Editing Sessions](../saving-and-editing/editing-sessions.md).
