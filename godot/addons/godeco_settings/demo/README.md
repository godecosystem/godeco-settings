# Godeco Settings UI examples

These example scenes demonstrate the settings API using built-in Godot controls.

## Practical settings menu

Open `settings_demo.tscn` and run the current scene for a practical options menu with Gameplay, Display, Audio, and Controls tabs.
It includes difficulty, subtitles, camera and screen-shake options, window mode, an FPS limit and counter, display preferences, volume controls, mouse and controller preferences, and remappable actions.
The keyboard table has independent primary and secondary slots; clearing one preserves the other and any additional bindings.
Duplicate inputs show a warning but remain allowed. Escape cancels capture.
Gameplay, brightness, interface-scale, mouse, and controller preferences are stored examples; the demo does not apply their gameplay or visual effects.

The launcher uses an isolated controller and `user://god-settings-demo.cfg`.
Its namespaced InputMap actions are created only when absent and only launcher-created actions are removed on exit.
Master volume changes Godot's Master bus.
Gameplay, music, UI, and dialogue volumes control temporary demo-owned buses that route to Master and are removed on exit; the demo does not play audio on them.
In a game, configure those settings to use the project's actual audio buses instead.
Use **Show Saved Config** to write the current values and reveal that file in the OS file manager.

The demo scene contains the editable header, footer, and dialogs.
Its `SettingsPanel` node uses `settings_panel.gd` to create one top tab per configured section, display child sections as groups, and support every shipped setting family.
Use the scene and script as a starting point for a project's own settings menu.
It edits a session draft by default: Apply activates and saves changes; closing a modified menu offers Apply, Discard, or Cancel.
Undo restores the session baseline and Reset restores developer defaults, at setting, section, and global scope.
Buttons are disabled when their action would have no effect.
Enable `apply_immediately` on the panel for immediate edits; enable `auto_save` in the configuration if those edits should also be saved automatically.
External edits cause a conflict rather than being silently overwritten; close and reopen the panel to start a new session.
It does not pause the tree, change scenes, or reference a demo config.
Gameplay settings such as `difficulty` are persisted values; project code applies their meaning through `get_value()` or `value_changed`.
Option entries are `GodecoSettingChoice` resources, so this panel also displays their icons and description tooltips while project-specific metadata remains available to custom UI.
The panel disconnects its setting observers when it leaves the tree, so it can be safely freed while a longer-lived settings controller remains active.

## All setting types

Open `showcase/settings_showcase.tscn` to inspect primitive, extension, and engine-integration editors in one place.
The showcase inherits the demo's menu layout but uses `user://god-settings-showcase.cfg` and its own namespaced action.
Its **Show Saved Config** button reveals the separate file so the two ConfigFile outputs can be compared directly.

Both examples use only built-in Godot controls.
Projects can replace the presentation while keeping the public settings API, or delete the entire `examples` directory without affecting the runtime.
