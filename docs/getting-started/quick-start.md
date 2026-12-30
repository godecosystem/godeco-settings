---
description: Install Godeco Settings and create a working typed setting.
---

## Setup

<!-- godeco:steps -->

1. **Copy the Addon**

   Copy `addons/godeco_settings` into your project. The addon development target is Godot 4.8.

2. **Enable the Plugin**

   Open **Project > Project Settings > Plugins** and enable **Godeco Settings**.

   Enabling it adds the `godecosystem/settings/config_path` Project Setting and installs the `GodecoSettings` autoload.

3. **Create the Project Configuration**

   In the Godot FileSystem dock, create a `GodecoSettingsConfig` resource and save it as `res://godeco_settings.config.tres`. This is the default project-owned location.

   Keep the resource outside `addons/godeco_settings` so addon upgrades do not replace it.

4. **Add a Section**

   On the config, add a `GodecoSettingsSection` to **Sections**. Set its ID to `gameplay`.

   Add a child `GodecoBoolSetting` to the section's **Settings** array. Set the setting ID to `screen_shake` and its default to `true`.

   The resulting full path is `gameplay.screen_shake`.

5. **Set the Save Location**

   The default config save path is `user://settings.cfg`. Leave it unchanged for a first project, or set it to another `*.cfg` path on the config.

   `auto_save` is off by default. The quick-start therefore writes it explicitly.

6. **Read and Update the Setting**

   Add this script to a scene node:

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

   Run the scene once. The setting changes from its default to `false`, and `GodecoSettings.save()` writes `screen_shake=false` under the `gameplay` section in the configured ConfigFile.
   Later runs may begin with the saved `false` value because persistence loads existing values before the script runs.

> [!NOTE]
> A setting does not apply a project-specific effect merely because it has a value. Read it in game code or connect `value_changed`.

> [!WARNING]
> If `GodecoSettings.get_setting()` reports no setting, verify that the resource is valid, saved at `res://godeco_settings.config.tres`, and contains the `gameplay` section and `screen_shake` setting.

See [Persistence](../saving-and-editing/persistence.md) for autosave and save-failure behavior, or [Binding Controls](../building-a-settings-ui/binding-controls.md) to add UI.
