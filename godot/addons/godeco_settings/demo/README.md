## Godeco Settings UI examples

Want to see Godeco Settings running in a real Godot menu before building your own? These two example scenes use only built-in Godot controls, so you can run them right away, borrow parts of their scripts, or delete them completely when you no longer need them.

## Practical settings menu

Open `res://addons/godeco_settings/demo/settings_demo.tscn` and run the scene to try a full options menu with **Gameplay**, **Display**, **Audio**, and **Controls** tabs. It includes difficulty, subtitles, camera and screen-shake options, window mode, an FPS limit and counter, display preferences, volume sliders, mouse and controller options, and remappable keybinds.

### Keybind behavior

The keyboard table gives each action separate primary and secondary slots. Clearing one slot keeps the other slot and any extra bindings intact. Duplicate inputs show a warning while still being allowed, and pressing **Escape** cancels key capture.

### Saved values and audio

The demo runs its own separate settings controller and saves to `user://god-settings-demo.cfg`, so testing it will not touch your game's own settings file. Click **Show Saved Config** to save the current values and open that file in your file manager.

- **Master** volume controls Godot's real `Master` audio bus.
- **Gameplay**, **Music**, **UI**, and **Dialogue** volume sliders control temporary demo audio buses routed to `Master`. The demo removes those temporary buses when it closes and does not play audio through them. In your own game, point each `GodecoAudioSetting` to the buses in your project's audio bus layout.
- Gameplay, brightness, interface scale, mouse, and controller options are sample values only. The demo does not change visuals or gameplay for them—in your own game, read them with `get_value()` or connect to `value_changed`.

### Menu behavior and customization

The scene includes an editable header, footer, and confirmation dialogs. Its `SettingsPanel` node (`settings_panel.gd`) automatically creates a tab for each top-level section, groups nested subsections, and builds a control for every built-in setting type. You can copy this scene and script as a starting point for your own options menu.

- By default, the menu edits a draft copy. **Apply** activates and saves your changes, and closing the menu with unsaved edits asks whether to apply, discard, or cancel.
- **Undo** restores the values from when the menu opened (or the last time you clicked **Apply**). **Reset** restores your default values for one setting, a section, or all settings. Buttons disable themselves automatically when they have nothing to do.
- Turn on `apply_immediately` on `SettingsPanel` if you want each edit to take effect right away. Turn on `auto_save` in the config resource if those live edits should also save automatically.
- If another script changes a setting while the menu is open, the menu reports a conflict instead of silently overwriting that change. Close and reopen the menu to load the newer values.
- The menu does not pause the game or switch scenes, and `SettingsPanel` disconnects from setting signals when removed from the scene tree so you can free the menu while keeping settings active.
- Dropdown options use `GodecoSettingChoice` resources, so the menu shows their icons and description tooltips automatically, and your own menu scripts can read each choice's `metadata` dictionary.

## All setting types showcase

Open `res://addons/godeco_settings/showcase/settings_showcase.tscn` to see every built-in setting type (basic toggles/numbers, sliders, dropdowns, keybinds, and Godot engine integrations) in one place.

The showcase uses the same menu layout as the demo, saves separately to `user://god-settings-showcase.cfg`, and uses its own namespaced input action. Click **Show Saved Config** in both scenes to compare their saved config files side by side.

> [!TIP]
> Both examples are completely optional. You can replace the UI with your own scenes or delete the `demo/` and `showcase/` folders without affecting the core addon.
