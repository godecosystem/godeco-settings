---
title: Input Actions
description: Turn your Godot Input Map actions into remappable keybind settings automatically.
---

## Auto-generate keybinds

If your game has dozens of actions in **Project > Project Settings > Input Map**, creating a separate `GodecoKeybindSetting` resource for every single one gets tedious fast. Instead, add a `GodecoInputActionsProvider` to `GodecoSettingsConfig.providers` and let it generate a keybind setting for each of your project's actions automatically.

Set `section_id` on the provider to the full path of the section where those keybinds should appear:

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

- If `section_id` is a top-level section (such as `&"controls"`) that does not exist yet, the addon creates it automatically.
- If `section_id` is a nested section (such as `&"controls.keyboard"`), that nested section must already exist in your config.
- The provider reads project actions from **Project Settings** and skips any action whose name starts with a prefix in `excluded_prefixes` (by default, `ui_`).

## Customize keybind labels

Auto-generated keybinds use the Input Map action name as both their `id` and `action_id`. When you want a friendlier label, a tooltip description, or a specific position in your menu, add a manual `GodecoKeybindSetting` to that section:

```gdscript
var jump := GodecoKeybindSetting.new()
jump.id = &"player_jump"
jump.action_id = &"player_jump"
jump.display_name = "Jump"
jump.description = "Jump with keyboard or controller."
```

Manual keybind settings always take priority over auto-generated ones, so the provider skips any Input Map action that is already handled by a manual `GodecoKeybindSetting`. If you want the setting's `id` to differ from the Input Map action name, set `action_id` to the exact Input Map action name (leaving `action_id` empty uses the setting's `id`).

## Change and reset bindings

Each keybind setting stores an `Array` of `InputEvent` objects:

- Index `0` is the primary binding slot.
- Index `1` is the secondary binding slot.
- Any extra entries after index `1` are preserved and applied to Godot's `InputMap` as well.
- Setting a slot to `null` leaves that slot unbound without affecting the other slot.

```gdscript
func set_primary_binding(captured_event: InputEventKey) -> void:
    var jump: GodecoSetting = GodecoSettings.get_setting(&"controls.keyboard.player_jump")
    if jump != null:
        var events: Array = jump.get_value()
        events[0] = captured_event
        if not jump.set_value(events):
            push_error("The binding was rejected.")
```

Only player-changed keybinds are written to the save file. Resetting a keybind restores a fresh copy of the original Input Map events and removes the override from the save file:

```gdscript
GodecoSettings.reset_value(&"controls.keyboard.player_jump")
GodecoSettings.reset_section(&"controls")
```

> [!NOTE]
> `GodecoInputActionsProvider` is completely optional. It only adds actions registered in Project Settings that are not already claimed by another `GodecoKeybindSetting`.

> [!WARNING]
> Clearing one slot does not clear other bindings on the same action. Also, the addon allows duplicate keys across different actions—if your game should warn about or block duplicate bindings, check for them in your menu UI.
