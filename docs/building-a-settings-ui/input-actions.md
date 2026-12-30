---
title: Input Actions
description: Generate and bind remappable GodecoKeybindSetting resources.
---

Add a `GodecoInputActionsProvider` to `GodecoSettingsConfig.providers` to generate keybind settings from project InputMap actions.

Set `section_id` to the full destination section path:

```gdscript
var provider := GodecoInputActionsProvider.new()
provider.section_id = &"controls.keyboard"

var config := GodecoSettingsConfig.new()
var controls := GodecoSettingsSection.new()
controls.id = &"controls"
var keyboard := GodecoSettingsSection.new()
keyboard.id = &"keyboard"
controls.sections.append(keyboard)
config.sections.append(controls)
config.providers.append(provider)
```

A missing top-level section is created automatically. A nested destination such as `controls.keyboard` must already exist.

The provider includes project actions registered in Project Settings, excluding prefixes listed in `excluded_prefixes`. The default excludes `ui_`.

## Explicit metadata

Generated definitions have IDs and action IDs equal to the InputMap action name. To provide a custom label or description, add an explicit `GodecoKeybindSetting` with the same local ID:

```gdscript
var jump := GodecoKeybindSetting.new()
jump.id = &"player_jump"
jump.action_id = &"player_jump"
jump.display_name = "Jump"
jump.description = "Jump with keyboard or controller."
```

Add this setting to the destination section. It takes precedence over the generated `player_jump` setting. An explicit setting can use a different local ID by setting `action_id` to the action it manages; an empty `action_id` uses the local setting ID.

## Binding values

Keybind runtime values are arrays of up to two primary/secondary slots followed by optional additional events:

```gdscript
func set_primary_binding(captured_event: InputEventKey) -> void:
    var jump: GodecoSetting = GodecoSettings.get_setting(&"controls.keyboard.player_jump")
    if jump != null:
        var events: Array = jump.get_value()
        events[0] = captured_event
        if not jump.set_value(events):
            push_error("The binding was rejected.")
```

`null` leaves a slot unbound. Reset restores a deep copy of the original InputMap events and removes the ConfigFile override.

```gdscript
GodecoSettings.reset_value(&"controls.keyboard.player_jump")
GodecoSettings.reset_section(&"controls")
```

> [!NOTE]
> The provider is optional. It only registers actions that exist in Project Settings and have not already been claimed by a keybind setting.

> [!WARNING]
> Clearing a binding does not clear other bindings on the same action. Your UI should validate conflicts if duplicate bindings should be rejected; the provider and core API do not reject duplicate input events.
