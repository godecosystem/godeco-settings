# God Settings UI Examples

## Use This Now

Open `settings-demo.tscn` and run the current scene for a practical options menu with Gameplay,
Display, Audio, and Controls tabs. It includes stable difficulty choices, common toggles, window
mode, an FPS limit, Master volume, remappable actions, setting and section resets, and reset all.

The launcher uses an isolated controller and `user://god-settings-demo.cfg`. Its namespaced InputMap
actions are created only when absent and only launcher-created actions are removed on exit.
Use **Show Saved Config** to write the current values and reveal that file in the OS file manager.

`settings-panel.tscn` is the reusable component. Instance it in a project scene, then supply the
autoload and own the close behavior:

```gdscript
func _ready() -> void:
	%OptionsMenu.setup(GodSettings)
	%OptionsMenu.close_requested.connect(_close_options)

func _close_options() -> void:
	%OptionsMenu.hide()
```

The panel creates one top tab per configured section and supports every shipped setting family. It
does not pause the tree, change scenes, or reference a demo config. Gameplay settings such as
`difficulty` are persisted values; project code applies their meaning through `get_value()` or
`value_changed`. Option entries are `GodSettingChoice` resources, so this panel also displays their
icons and description tooltips while project-specific metadata remains available to custom UI.
The panel disconnects its setting observers when it leaves the tree, so it can be safely freed while
a longer-lived settings controller remains active.

## Inspect Every Type

Open `showcase/settings-showcase.tscn` to inspect primitive, extension, and engine-integration
editors in one place. The showcase shares the same panel but uses
`user://god-settings-showcase.cfg` and its own namespaced action. Its **Show Saved Config** button
reveals the separate file so the two ConfigFile outputs can be compared directly.

Both examples use only built-in Godot controls. Projects can replace the presentation while keeping
the public settings API, or delete the entire `examples` directory without affecting the runtime.
