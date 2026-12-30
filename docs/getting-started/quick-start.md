---
title: Quick Start
description: Install Godeco Settings and create your first working game option.
---

## Requirements

- A Godot 4.8 project.
- The `addons/godeco_settings` folder from the addon.

## Install and configure

Follow these steps to install Godeco Settings, add a single on/off option for screen shake, change it from a script, and save the player's choice so it stays saved the next time the game runs.

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Copy `addons/godeco_settings` into your Godot project's `addons/` folder.

2. **Enable the plugin**

   Open **Project > Project Settings > Plugins** and turn on **Godeco Settings**.

   Enabling the plugin adds the `godecosystem/settings/config_path` Project Setting and registers the `GodecoSettings` autoload.

3. **Create your settings configuration file**

   In Godot's **FileSystem** dock, right-click `res://`, create a new `GodecoSettingsConfig` resource, and save it as `res://godeco_settings.config.tres`.

   Keep this file outside `addons/godeco_settings/` so future addon updates do not overwrite your game's settings. If you prefer to store it in another folder, open **Project > Project Settings** (turn on **Advanced Settings** if needed) and set **Godecosystem > Settings > Config Path** (`godecosystem/settings/config_path`) to the new path.

## Add your first setting

<!-- godeco:steps -->

1. **Add a section and a setting**

   Open `res://godeco_settings.config.tres` in the Inspector and add a `GodecoSettingsSection` to **Sections**. Set its **Id** to `gameplay`.

   Inside that section's **Settings** array, add a `GodecoBoolSetting`. Set its **Id** to `screen_shake` and its **Default Value** to `true`.

   Together, those IDs give this setting the full path `gameplay.screen_shake`.

2. **Check the save file location**

   By default, `save_path` is set to `user://settings.cfg`. Leave it as-is for now, or change it to another `.cfg` path in the Inspector.

   `auto_save` is off by default, so the script below saves explicitly with `GodecoSettings.save()`.

## Read and save in code

<!-- godeco:steps -->

1. **Add a script**

   Attach this script to any node in a test scene:

   ```gdscript title="quick_start.gd"
   extends Node

   func _ready() -> void:
       if not GodecoSettings.is_initialized():
           await GodecoSettings.initialization_finished

       var setting: GodecoSetting = GodecoSettings.get_setting(&"gameplay.screen_shake")
       if setting == null:
           return

       setting.value_changed.connect(_on_screen_shake_changed)
       _on_screen_shake_changed(setting.get_value())

       if not setting.set_value(false):
           push_error("Godeco Settings rejected the value.")

       var error: Error = GodecoSettings.save()
       if error != OK:
           push_error("Could not save settings: %d" % error)

   func _on_screen_shake_changed(value: Variant) -> void:
       if not value is bool:
           push_error("Screen shake must be a boolean.")
           return
       print("Screen shake: ", value)
   ```

2. **Run the scene**

   The Output panel prints `Screen shake: true` and then `Screen shake: false`, and `GodecoSettings.save()` writes `screen_shake=false` under `[gameplay]` in `user://settings.cfg`.

3. **Run it again**

   The addon loads the saved file before your script runs, so the setting starts at `false` right away.

> [!NOTE]
> Giving a setting a value does not automatically change your gameplay. Read `get_value()` or listen to `value_changed` in your game scripts to apply the option.

> [!WARNING]
> If `GodecoSettings.get_setting(&"gameplay.screen_shake")` returns `null`, double-check that your config resource is saved at `res://godeco_settings.config.tres` and contains the `gameplay` section with the `screen_shake` setting inside it.

Next, read [Saving Settings](../saving-and-editing/persistence.md) to learn about autosave and error handling, or [Connecting Controls](../building-a-settings-ui/binding-controls.md) to connect your settings to a UI menu.
