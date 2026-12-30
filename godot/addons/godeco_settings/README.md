## Godeco Settings

Building a settings menu usually means writing the same save, load, validation, and reset code for every volume slider, graphics toggle, and keybind. Godeco Settings takes care of that data layer so you can define each option once, read or change it anywhere in your game, and save player choices to a config file.

The addon never forces a menu layout, theme, or UI toolkit—you build the UI with whatever Godot controls you want. When you need common engine options, it also includes optional setting types that directly control Godot audio buses, frame rate limits, window modes, and Input Map actions.

Its development project targets Godot 4.8. The planned first release is `1.0.0`, and saved values remain compatible as long as their setting paths stay the same.

## Installation

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Copy `addons/godeco_settings` into your Godot project's `addons/` folder.

2. **Enable the plugin**

   Open **Project > Project Settings > Plugins** and turn on **Godeco Settings**.

   This adds the `godecosystem/settings/config_path` Project Setting (if you ever want a custom file path) and registers the `GodecoSettings` autoload.

3. **Create your settings configuration file**

   In Godot's **FileSystem** dock, create a `GodecoSettingsConfig` resource and save it at `res://godeco_settings.config.tres`.

   Keep this file outside `addons/godeco_settings/` so future addon updates do not overwrite your game's settings. To store the file in another folder, open **Project > Project Settings** and set **Godecosystem > Settings > Config Path** (`godecosystem/settings/config_path`) to the new path.

> [!WARNING]
> If the file at `godecosystem/settings/config_path` is missing, the addon logs a warning and falls back to `res://addons/godeco_settings/default.config.tres`, which has no settings. Projects migrating from the older default `res://settings_config.tres` should rename it or point `godecosystem/settings/config_path` to it.

> [!NOTE]
> Disabling the plugin removes the `GodecoSettings` autoload while keeping your config path setting. Always disable the plugin before deleting `addons/godeco_settings/` so Godot can clean up the autoload. When exporting selected scenes or resources, include your `GodecoSettingsConfig` file and its dependencies in the export preset.

Existing `god_settings/config_path` Project Settings are still recognized if `godecosystem/settings/config_path` is not set; when both exist, the new setting wins.

### Upgrading from the earlier snapshot

If you are upgrading from the pre-1.0 `GodSettings` snapshot:

- Rename `God`-prefixed class names in your scripts and `.tres` files to `Godeco`, and remove the old `GodSettings` autoload if it is still listed in Project Settings. Existing `god_settings/config_path` values and save file paths still work.
- Convert older dictionary-based config resources to the ordered `sections` and `settings` arrays described below, with an `id` set on each section and setting resource.
- Update calls that used short setting IDs to use full paths (such as `&"gameplay.screen_shake"`). Saved values in unchanged top-level sections keep their existing save keys.
- Update custom setting subclasses to use the public override methods listed under **Custom settings**.
- Discovery methods (`get_sections()`, `get_settings()`) now return ordered arrays instead of dictionaries; use each item's `id` or `path`, or call `get_setting(path)` for direct lookup. Custom providers also return an ordered `Array[GodecoSetting]` instead of a dictionary.

## Addon layout

| Folder | Contents |
| --- | --- |
| `scripts/core/` | `GodecoSettings` autoload and `GodecoSettingsSession` |
| `scripts/resources/` | `GodecoSettingsConfig` and `GodecoSettingsSection` |
| `scripts/settings/base/` | `GodecoSetting` and basic types (`Bool`, `Int`, `Float`, `Color`) |
| `scripts/settings/extensions/` | `GodecoOptionSetting`, `GodecoSettingChoice`, `GodecoSliderSetting`, and `GodecoKeybindSetting` |
| `scripts/settings/integrations/` | Optional `GodecoAudioSetting`, `GodecoFPSSetting`, and `GodecoFullscreenSetting` engine settings |
| `scripts/settings/providers/` | `GodecoSettingsProvider` and `GodecoInputActionsProvider` |
| `icons/` | Editor icon for `GodecoSettingsConfig` |
| `demo/` | Optional tabbed options menu example (`settings_demo.tscn`) |
| `showcase/` | Optional all-types example scene (`settings_showcase.tscn`) |

## Schema

`GodecoSettingsConfig` holds your save file path, autosave options, ordered top-level `sections`, and optional `providers` (generators that add settings automatically without creating a `.tres` resource for each one).

Each `GodecoSettingsSection` holds an ordered `settings` array, an ordered `sections` array for nested subsections, and an optional `display_name` and `description`. Every section and setting needs a non-empty `id` that is unique among siblings of the same kind—so two different sections can both have an `enabled` setting. Arrange sections and settings in the Inspector in the order you want them to appear in your menu.

For example, this code creates a setting at the full path `gameplay.screen_shake.enabled`:

```gdscript
var config := GodecoSettingsConfig.new()
var gameplay := GodecoSettingsSection.new()
gameplay.id = &"gameplay"
var screen_shake := GodecoSettingsSection.new()
screen_shake.id = &"screen_shake"
var enabled := GodecoBoolSetting.new()
enabled.id = &"enabled"
enabled.default_value = true
screen_shake.settings.append(enabled)
gameplay.sections.append(screen_shake)
config.sections.append(gameplay)
```

If `display_name` is left blank, it defaults to `String(id).capitalize()`. When the game starts, `GodecoSettings` makes live working copies of your config's sections and settings and loads saved player choices into those copies, leaving your `.tres` resource untouched.

### Built-in setting types

| Type | What it stores | Built-in engine behavior |
| --- | --- | --- |
| `GodecoBoolSetting`, `GodecoIntSetting`, `GodecoFloatSetting`, `GodecoColorSetting` | Basic toggle, integer, float, or color | None (your game reads and applies the value) |
| `GodecoOptionSetting` | Selected dropdown index (`int`); saves a stable choice ID | None |
| `GodecoSliderSetting` | `float` clamped and snapped to `min_value`, `max_value`, and `step` | None |
| `GodecoKeybindSetting` | `Array` of `InputEvent` bindings | Updates Godot's `InputMap` |
| `GodecoAudioSetting` | `float` volume (`0.0` to `1.0`) | Updates a Godot audio bus |
| `GodecoFPSSetting` | Preset index (`30`, `60`, `90`, `120`, `144`, `240`, or No Limit) | Updates `Engine.max_fps` |
| `GodecoFullscreenSetting` | Window mode index (Windowed, Fullscreen, Borderless) | Updates Godot's window mode |

### Stable dropdown options

`GodecoOptionSetting` uses integer indices (`0`, `1`, `2`, ...) while the game is running so it plugs straight into a Godot `OptionButton`. Each entry in `choices` is a `GodecoSettingChoice` with a stable `id`, a `label`, an optional `description` and `icon`, and a `metadata` dictionary for extra data.

Because the save file stores each choice's `id` instead of its index or label, you can rename labels or reorder choices later without changing what players saved. Older saves that stored integer indices are still loaded and converted automatically. Every option must have at least one choice, and every choice `id` must be non-empty and unique.

```gdscript
var low := GodecoSettingChoice.new(&"low", "Low")
low.description = "Prioritize performance."
low.metadata = {&"render_scale": 0.75}

quality.choices = [
	low,
	GodecoSettingChoice.new(&"medium", "Medium"),
	GodecoSettingChoice.new(&"high", "High"),
]
quality.default_value = 1
```

Use `get_choice(index)`, `get_choice_by_id(id)`, or `get_selected_choice()` to read the full `GodecoSettingChoice`. If you want typed metadata fields, subclass `GodecoSettingChoice` with your own `@export` properties and place instances in `GodecoOptionSetting.choices`.

`GodecoFPSSetting` includes fixed presets for `30`, `60`, `90`, `120`, `144`, `240`, and No Limit (`Engine.max_fps = 0`). Older saves with raw FPS numbers are migrated to the matching preset. Both `GodecoFPSSetting` and `GodecoFullscreenSetting` hide their `choices` array in the Inspector because their fixed indices map directly to Godot engine modes; regular `GodecoOptionSetting` resources stay fully editable.

## Finding and reading settings

```gdscript
var settings: Array[GodecoSetting] = GodecoSettings.get_settings(&"gameplay")
for setting: GodecoSetting in settings:
	print(setting.path, setting.parent_section.id, setting.get_value())
```

- `get_sections()` returns your top-level sections in display order.
- `get_section(path)` looks up a section by its full path.
- `get_settings(section_path)` returns all settings in that section and its nested subsections in order; omit the path to get every setting. `section.get_all_settings()` does the same on a single section.
- `get_setting(path)`, `has_setting(path)`, and `reset_value(path)` always require the full path (short IDs are not looked up).
- `reset_section(path)` resets every setting in that section and its nested subsections; `reset_all()` resets every setting.
- Every loaded section and setting exposes its full `path` and its `parent_section` (`null` for top-level sections). IDs and paths are locked after startup so lookups and save keys stay consistent.
- `is_default()` on a setting, a section (including nested subsections), or `GodecoSettings` compares current values against your defaults. It does not check whether values have been saved to disk.
- Sections emit `setting_changed(setting)` whenever any setting inside them (or their subsections) changes; `GodecoSettings` emits the same signal for any setting.

Full paths join local IDs with `.`. If an ID contains a literal period or backslash, escape it with a backslash—for example, `aim.axis` under `controls` is `&"controls.aim\\.axis"`.

Every setting exposes `get_value()`, `set_value(value)`, `reset()`, and the `value_changed` signal. `set_value()` returns `false` if validation rejects the value so your UI control can snap back to the current value. Setting a value that matches the current value does nothing (no re-apply, signal, or save).

```gdscript
var setting: GodecoSetting = GodecoSettings.get_setting(&"display.show_fps")
if setting != null:
	setting.value_changed.connect(_on_show_fps_changed)
	if not setting.set_value(true):
		push_warning("The value was rejected")
```

## Editing sessions

Use `GodecoSettingsSession` when your menu has **Apply**, **Undo**, or **Cancel** buttons. A session makes a draft copy of your current settings without triggering engine integrations until the player confirms.

Draft settings and sections expose `is_modified()` (compared to when the menu opened or last applied) and `is_default()` (compared to your defaults). Sections check their nested subsections too and emit `setting_changed(setting)` on draft edits.

```gdscript
func apply_example() -> void:
	var session := GodecoSettingsSession.new()
	if session.configure(GodecoSettings) != OK:
		push_error("Could not open settings")
		return
	var setting: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
	if setting != null:
		setting.set_value(false)
		if session.is_modified():
			var error: Error = session.apply()
			if error != OK:
				push_error("Could not apply settings: %d" % error)
	session.close()
```

- In the default mode, `apply()` copies all draft values to the live settings, saves them to disk, and updates the starting point for future **Undo** actions. If saving fails, previous live values are restored and the draft stays intact so the player can retry.
- `setting.undo()`, `session.undo_section(path)`, and `session.undo_all()` revert to the values from when the menu opened (or last applied), while `reset()` restores your default values.
- Pass `true` as the second argument to `configure()` to apply each edit and undo immediately while still keeping the opening values for **Undo** until `apply()` is called. In immediate mode, `GodecoSettingsConfig.auto_save` controls whether changes save automatically.
- If another script changes a live setting while a session is open, `conflict_changed` fires and `has_conflicts()` blocks `apply()` so the menu will not silently overwrite that newer value. Close and reopen the menu to pick up the updated values.
- Always call `session.close()` when the menu closes to disconnect the session.

## Building UI

When creating controls from a generic `GodecoSetting`, check specialized subclasses before their parent classes (for example, `GodecoOptionSetting` extends `GodecoIntSetting`, and `GodecoSliderSetting` extends `GodecoFloatSetting`):

```gdscript
func create_control(setting: GodecoSetting) -> Control:
	if setting is GodecoKeybindSetting:
		return create_keybind_control(setting)
	if setting is GodecoOptionSetting:
		return create_option_control(setting)
	if setting is GodecoSliderSetting:
		return create_slider_control(setting)
	if setting is GodecoBoolSetting:
		return create_checkbox(setting)
	if setting is GodecoColorSetting:
		return create_color_control(setting)
	if setting is GodecoIntSetting or setting is GodecoFloatSetting:
		return create_number_control(setting)
	return create_unsupported_control(setting)
```

Here is a two-way checkbox connection that stays in sync with resets and undo:

```gdscript
func create_checkbox(setting: GodecoBoolSetting) -> CheckBox:
	var value: Variant = setting.get_value()
	if not value is bool:
		push_error("Expected an initialized boolean setting.")
		return null
	var checkbox := CheckBox.new()
	checkbox.text = setting.display_name
	checkbox.tooltip_text = setting.description
	checkbox.button_pressed = value
	checkbox.toggled.connect(_on_checkbox_toggled.bind(setting, checkbox))
	setting.value_changed.connect(_on_checkbox_setting_changed.bind(checkbox))
	return checkbox

func _on_checkbox_toggled(value: bool, setting: GodecoBoolSetting, checkbox: CheckBox) -> void:
	if not setting.set_value(value):
		var current_value: Variant = setting.get_value()
		if current_value is bool:
			checkbox.set_pressed_no_signal(current_value)

func _on_checkbox_setting_changed(value: Variant, checkbox: CheckBox) -> void:
	if value is bool:
		checkbox.set_pressed_no_signal(value)
```

For dropdowns, read `GodecoOptionSetting.choices` to populate labels, tooltips, and icons on an `OptionButton`. For sliders, copy `min_value`, `max_value`, and `step` from `GodecoSliderSetting`. Layout, themes, localization, and key-capture UI are completely up to your project.

## Input actions

Add a `GodecoInputActionsProvider` to `GodecoSettingsConfig.providers` to automatically generate a `GodecoKeybindSetting` for every project action in Godot's Input Map (skipping built-in `ui_*` actions by default).

- Set `section_id` on the provider to the destination section path. A missing top-level section is created automatically; a nested destination section must already exist.
- Add a manual `GodecoKeybindSetting` whenever you want a custom label, description, or menu position. Manual keybinds always win over generated ones, and you can set `action_id` when the Input Map action name differs from the setting's `id` (leaving `action_id` empty uses `id`).
- Only player-changed bindings are saved. Resetting restores a fresh copy of the original Input Map events and erases the override from the save file.
- Keybind values are arrays with independent primary (`0`) and secondary (`1`) slots, plus any extra events after index `1`. Either slot can be `null`, and shorter arrays are padded automatically.

```gdscript
var jump: GodecoSetting = GodecoSettings.get_setting(&"controls.jump")
if jump != null:
	jump.set_value([new_event])
	jump.reset()

GodecoSettings.reset_section(&"controls")
```

`GodecoInputActionsProvider` and `GodecoKeybindSetting` are optional—if your game does not need remappable controls, you can remove them without affecting the rest of the addon.

## Saving

`auto_save` is off by default. With it off, call `GodecoSettings.save()` to write right away or `GodecoSettings.flush()` to write only when there are unsaved changes.

When `auto_save` is enabled, `auto_save_delay` appears in the Inspector (default `0.2` seconds) so rapid edits—like dragging a slider—combine into a single disk write, and any unsaved changes are flushed automatically when the game closes.

- If a save fails, pending changes remain marked as unsaved so a later `save()` or `flush()` can retry. Connect to `GodecoSettings.save_failed(error: Error)` to handle manual or automatic save errors.
- Missing save files and individual missing or invalid values fall back to your defaults.
- If an existing save file is corrupted or unreadable, the addon loads defaults and backs up the broken file using a `.backup` suffix (adding a number if an earlier backup exists) before writing a fresh file. If the backup fails, saving stays paused until the backup succeeds.

## Schema changes

Renaming a section or setting `id` changes its full path. The new path loads its default value, and any value saved under the old path stays untouched in the player's save file.

If you need a custom save format for a setting, override `encode_value()` and `decode_value()`. Values returned by `decode_value()` still pass through normal validation and cleanup before they are applied.

## Errors and initialization

Configuration and startup errors are printed to Godot's Output panel. `GodecoSettings.is_initialized()` tells you whether startup has finished (even if errors occurred). When startup order matters, wait for `GodecoSettings.initialization_finished` before reading settings.

## Custom settings

Extend the closest built-in setting type, or extend `GodecoSetting` directly for a new value type. Override only the methods you need:

- `get_registration_error()` — check Inspector fields and return an error message if misconfigured.
- `prepare_runtime()` — capture live engine or project state right after startup copies the resource.
- `is_valid_value(value)` and `normalize_value(value)` — reject invalid values and clean up or snap accepted ones.
- `apply_value(value)` — run your side effect when the value loads or changes.
- `copy_value(value)` and `copy_runtime_to(draft)` — deep-copy mutable values and copy non-exported runtime fields into editing sessions.
- `should_store_value(value)` — return `false` to skip writing default-equivalent values to disk.
- `encode_value(value)` and `decode_value(value)` — convert between in-game values and `.cfg` values.
- `get_choices()` — return choice labels as a `PackedStringArray` for index-based settings.

At startup, `GodecoSettings` copies each setting resource, assigns its full path, runs `prepare_runtime()`, loads and validates any saved value, connects saving, and then exposes it through `get_setting()`. Keep live runtime state out of `@export` fields so your saved `.tres` resource stays clean.

## Optional UI examples

- Open `res://addons/godeco_settings/demo/settings_demo.tscn` for a ready-to-use tabbed options menu with **Gameplay**, **Display**, **Audio**, and **Controls** tabs. Its script builds tabs and controls automatically from your sections, so you can use it as a starting point for your own menu.
- Open `res://addons/godeco_settings/showcase/settings_showcase.tscn` to see every built-in setting type in one place.

Both examples run with their own separate controllers, input actions, and save files, and the core addon never depends on them. You can delete `demo/` and `showcase/` at any time.

## Testing

From the Godot project root, run the automated test suite with:

```powershell
godot --headless --path . --script res://addons/godeco_settings/tests/run_probes.gd
```

The runner finds every `.gd` test script in `tests/probes/`, runs each one in its own headless Godot process with a 60-second timeout, prints all failures, and returns a non-zero exit code if anything failed.

## Support

The development project targets Godot 4.8. When reporting a bug, include your Godot version, a minimal `GodecoSettingsConfig`, any Output errors, and steps to reproduce the issue.
