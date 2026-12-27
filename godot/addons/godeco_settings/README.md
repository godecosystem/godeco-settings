# Godeco Settings

Godeco Settings is a headless, typed settings API with ConfigFile persistence and live change signals.
It provides optional engine integrations without imposing controls, layout, or a UI toolkit.
Its development project targets Godot 4.8.

The planned first release is `1.0.0`.
Saved values remain available while their paths are unchanged.

## Installation

1. Copy `addons/godeco_settings` into the project.
2. Enable **Godeco Settings** under **Project > Project Settings > Plugins**.
3. Create a project-owned `GodecoSettingsConfig` resource at `res://godeco_settings.config.tres`.

The plugin registers `godecosystem/settings/config_path` in Project Settings when another location is needed and installs the `GodecoSettings` autoload.
Existing `god_settings/config_path` values remain supported when the new setting is absent; the new setting takes precedence when both exist.
If the configured resource is missing, the addon warns and uses its bundled `default.config.tres`, which contains no settings.
Projects using the former default `res://settings_config.tres` should rename it or configure its existing path.
Disabling the plugin removes its autoload but preserves the configured path.
Disable the plugin before deleting its folder so Godot can perform that cleanup.
Project schema files live outside the addon directory, so addon upgrades cannot overwrite them.
For selected-scene or selected-resource exports, include the configured resource and its dependencies in the export preset.

### Upgrading from the earlier snapshot

The earlier snapshot used `God`-prefixed class names and a `GodSettings` autoload.
Update project scripts and serialized resource class names to their `Godeco` equivalents, and remove the old autoload if it remains after upgrading.
Existing `god_settings/config_path` settings remain supported, and save paths are unchanged.

Configurations from the interim dictionary-based schema must be converted to the arrays described below, with IDs on the individual resources.
Update calls that used short setting IDs to use full paths.
Existing saved values in unchanged top-level sections retain their storage locations.
Custom setting subclasses must use the public hook names documented below.
Discovery methods return ordered arrays rather than dictionaries; use each resource's `id` or `path`, or call `get_setting(path)` for a direct lookup.
Custom providers return arrays of definitions with IDs instead of dictionaries keyed by ID.

## Folder structure

- `scripts/core/` — the `GodecoSettings` autoload.
- `scripts/resources/` — `GodecoSettingsConfig` and `GodecoSettingsSection`.
- `scripts/settings/base/` — `GodecoSetting` and the primitive types (`Bool`, `Int`, `Float`, `Color`).
- `scripts/settings/extensions/` — `GodecoOptionSetting`, `GodecoSettingChoice`, `GodecoSliderSetting`, and
  `GodecoKeybindSetting`.
- `scripts/settings/integrations/` — the optional `GodecoAudioSetting`, `GodecoFPSSetting`, and
  `GodecoFullscreenSetting` engine integrations.
- `scripts/settings/providers/` — `GodecoSettingsProvider` and `GodecoInputActionsProvider`.
- `icons/` — the `GodecoSettingsConfig` editor icon.
- `examples/` — the optional tabbed menu and all-types showcase (see below).

## Schema

`GodecoSettingsConfig` defines the save path, autosave behavior, ordered sections, and optional providers.
Providers generate settings without requiring a resource for every definition.
The config contains an ordered `Array[GodecoSettingsSection]`.
Each section contains ordered arrays of settings and child sections, plus an optional display name and description.
Enter a non-empty `id` on each section and setting.
IDs must be unique among siblings of the same kind, so different sections can both contain an `enabled` setting.
Settings also have an optional display name and description, and a typed default value.
In the Inspector, arrange resources in their intended display order before saving.

For example, the following schema creates `gameplay.screen_shake.enabled`:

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

Blank display names resolve to `String(id).capitalize()`.
Configuration resources are immutable definitions.
The autoload duplicates them into runtime sections and settings, then loads current values into those copies.

Built-in types:

- `GodecoBoolSetting`, `GodecoIntSetting`, `GodecoFloatSetting`, and `GodecoColorSetting`
- `GodecoOptionSetting`, exposing an integer index while persisting a stable choice ID
- `GodecoSliderSetting`, containing `min_value`, `max_value`, and `step`
- `GodecoKeybindSetting`, containing captured InputMap defaults
- `GodecoFullscreenSetting`, preset-based `GodecoFPSSetting`, and bus-configurable `GodecoAudioSetting`

The audio, FPS, fullscreen, and keybind types also apply values to Godot's engine systems.
Use the other setting types when the project should apply values itself.

Setting scripts are grouped by responsibility: `base` contains `GodecoSetting` and primitive typed settings, `extensions` contains reusable specialized behavior, `integrations` applies values to engine systems, and `providers` generates setting definitions such as InputMap actions.

### Stable options

Option runtime values remain integer indices for convenient use with `OptionButton`.
Each ordered `GodecoSettingChoice` contains a stable ID, label, optional description and icon, and a free-form metadata dictionary.
ConfigFile stores the selected choice ID, so labels can be renamed and choices can be reordered without changing saved meaning.
Every option must define at least one choice, and choice IDs must be non-empty and unique.
Legacy saves that contain integer indices are accepted and rewritten.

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

Use `get_choice(index)`, `get_choice_by_id(id)`, or `get_selected_choice()` to access rich choice data.
Projects that need typed metadata can subclass `GodecoSettingChoice` and add exported fields; subclass instances remain valid entries in `GodecoOptionSetting.choices`.

`GodecoFPSSetting` provides 30, 60, 90, 120, 144, 240, and No Limit presets.
Like other options, its runtime value is the selected index and its saved value is a stable ID.
Legacy raw FPS integers are migrated to the matching preset; No Limit applies `Engine.max_fps = 0`.
FPS and fullscreen hide their inherited choice array in the Inspector because their fixed indices map directly to engine behavior.
Regular `GodecoOptionSetting` resources keep choices editable.

## Discovery API

```gdscript
var settings: Array[GodecoSetting] = GodecoSettings.get_settings(&"gameplay")
for setting: GodecoSetting in settings:
	print(setting.path, setting.parent_section.id, setting.get_value())
```

`get_sections()` returns an ordered array of top-level sections.
`get_section()` takes a full section path; `get_settings()` returns an ordered array of settings, including descendants of the selected section.
Omit the section path to discover all settings.
Call `section.get_all_settings()` to discover the settings in a section and its descendants.
`get_setting()`, `has_setting()`, and `reset_value()` require full setting paths; short IDs are not resolved.
`reset_section()` resets the entire subtree, while `reset_all()` resets every setting.
Registered section and setting resources expose their full path through `path`.
Their `id` comes from the resource; `path` is assigned at registration.
Array order determines section and setting display order and survives saving and reloading.
Runtime section `settings` and `sections` are ordered arrays; the registry also builds dictionaries for full-path lookups.
Registered IDs and paths cannot be changed because the lookup and save keys depend on them.

Registered settings and sections expose `parent_section`; top-level sections have no parent.
`is_default()` on a setting, section, or the registry compares current values with their defaults.
Section comparisons include descendants.
Sections emit `setting_changed(setting)` for changes in their subtree; the registry emits the same signal for any registered setting.
Runtime `is_default()` does not indicate whether a value has been saved.

Paths separate local IDs with `.`.
For an ID containing a literal period or backslash, escape that character with a backslash in the path.
For example, the ID `aim.axis` under `controls` is addressed in GDScript as `&"controls.aim\\.axis"`.
All setting types use the same value API.

Runtime settings expose `get_value`, `set_value`, `reset`, and `value_changed`. `set_value` returns `false` when validation rejects a value, allowing controls to restore the current value.
Values that normalize to the current value are accepted without reapplying, emitting, or saving.

```gdscript
var setting: GodecoSetting = GodecoSettings.get_setting(&"display.show_fps")
if setting != null:
	setting.value_changed.connect(_on_show_fps_changed)
	if not setting.set_value(true):
		push_warning("The value was rejected")
```

## Editing sessions

Use `GodecoSettingsSession` when a menu needs Apply or Undo.
The session copies current values into drafts without applying engine integrations.
Settings and sections in the session expose `is_modified()` relative to the session baseline and `is_default()` relative to developer defaults.
Each section includes its descendants in both checks and emits `setting_changed(setting)` for changes in its subtree.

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

In the default mode, `apply()` applies and saves the draft, then replaces its baseline.
If saving fails, the session restores previous active values and retains the draft for retry.
`setting.undo()`, `session.undo_section(path)`, and `session.undo_all()` restore the baseline, while resets use developer defaults.
Call `close()` when finished to disconnect the session.

Pass `true` as the second argument to `configure()` for immediate application.
In that mode, each edit and undo updates the active setting; the controller's existing autosave configuration controls persistence.
The opening baseline is retained until `apply()` is called.
Sessions report `conflict_changed` when an active value changes outside the session; `has_conflicts()` blocks Apply to avoid overwriting it.
Close and reopen the menu to use the newer values.

## Building UI

Render specialized subclasses before their parents because option settings are integers and sliders are floats:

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

A checkbox can bind in both directions without knowing anything about persistence:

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
	checkbox.toggled.connect(setting.set_value)
	setting.value_changed.connect(
		func(value: bool) -> void: checkbox.set_pressed_no_signal(value)
	)
	return checkbox
```

Use each `GodecoSettingChoice` in `GodecoOptionSetting.choices` to populate labels, descriptions, and icons in an `OptionButton`, and copy `GodecoSliderSetting.min_value`, `max_value`, and `step` onto a slider.
The addon deliberately leaves layout, styling, localization, and key-capture UX to the project.

## Input actions

Add a `GodecoInputActionsProvider` to `GodecoSettingsConfig.providers` to turn every project InputMap action into a generated `GodecoKeybindSetting`.
Set its exported `section_id` to the full section path your project uses.
A missing top-level section is created automatically; nested destination sections must already exist.
Add an explicit keybind definition to supply display metadata; set its `action_id` when the InputMap action differs from the setting's local ID.
An empty `action_id` uses the local ID.
Configured keybinds take precedence, and a provider skips actions already managed by another keybind.
Users never need to create a resource for every keybind.

Only overridden bindings are persisted.
Reset restores a deep copy of the original events and erases the ConfigFile override.
Built-in `ui_*` actions are excluded.
Keybind values are arrays with independent primary and secondary slots at indices `0` and `1`.
Either slot can be `null`; later entries retain additional bindings and are applied to InputMap.
Earlier event arrays are accepted and padded with empty slots when necessary.

```gdscript
var jump: GodecoSetting = GodecoSettings.get_setting(&"controls.jump")
if jump != null:
	jump.set_value([new_event])
	jump.reset()

GodecoSettings.reset_section(&"controls")
```

The provider is optional and separate from the registry.
Projects that delete the keybind setting and InputMap provider can continue using the rest of Godeco Settings.
Custom providers return an ordered `Array[GodecoSetting]`, with each definition's local `id` set.

## Saving

`auto_save` is off by default; enable it to save after changes.
When enabled, `auto_save_delay` is visible in the Inspector and defaults to `0.2` seconds, coalescing rapid edits such as slider drags into one disk write.
Call `save()` for an immediate write or `flush()` to write only when data is dirty.
Dirty data is flushed when the controller exits only if `auto_save` is enabled.
With `auto_save` disabled, the project must call `save()` or `flush()` explicitly.

Save failures leave the controller dirty so a later `save()` or `flush()` can retry.
Connect to `save_failed(error: Error)` to be notified when a manual or automatic save fails.

Missing files and individual missing or invalid values use defaults.
If an existing save file cannot be read, the addon uses defaults and backs up the original before writing a replacement.
Backups use the `.backup` suffix, with a number appended when necessary to preserve earlier backups.
If the backup fails, saving is blocked until the backup succeeds and can be retried later.

## Schema changes

Changing a setting or section key changes its path.
The new path loads its default; values at old paths are left untouched in the save file.

Custom value formats can override `decode_value()` and `encode_value()`.
Decoded values still pass through normal validation and normalization before they are applied.

## Errors and initialization

Configuration and registration errors appear in Godot's output.
`is_initialized()` reports whether initialization finished, including when it encountered errors.
When startup order matters, connect to `initialization_finished` before adding a manually configured controller to the tree.

## Custom settings

Extend the nearest typed setting, or extend `GodecoSetting` directly for a new value type.
Override `get_registration_error()` for definition validation, `prepare_runtime()` to capture engine state, `is_valid_value(value)` and `normalize_value(value)` for values, and `apply_value(value)` for side effects.
Override `copy_value()` for mutable custom values and `copy_runtime_to()` for non-exported runtime state needed by editing sessions.
Override `should_store_value(value)` when default-equivalent values should be omitted from storage.
Override `encode_value()` and `decode_value()` when runtime and persisted representations differ.
Fixed-choice settings expose labels through `get_choices()` so generic consumers do not need concrete type checks.
Option-aware consumers can use the rich choice lookup methods instead.

Keep runtime state outside definition resources.
Godeco Settings duplicates each definition, assigns its full path, prepares the runtime copy, loads and normalizes its stored value, connects persistence, and only then exposes it through the registry.

Treat exported schema fields as definition-time metadata.
Runtime copies lock their IDs after registration so registry and ConfigFile keys cannot diverge.

## Optional UI example

Open `res://addons/godeco_settings/examples/ui/settings_demo.tscn` for a ready-to-use tabbed options menu with practical Gameplay, Display, Audio, and Controls settings.
The demo scene contains its editable header, footer, and dialogs; its menu script generates tabs from configured sections.
Use it as a starting point for a project's own menu and navigation.

Open `res://addons/godeco_settings/examples/ui/showcase/settings_showcase.tscn` to inspect every shipped setting family.
Both launchers use isolated controllers, namespaced actions, and separate save files; the headless core never imports either example.

## Testing

From the Godot project root, run the isolated behavior probes with:

```powershell title="addons/godeco_settings/tests/run_probes.gd"
godot --headless --path . --script res://addons/godeco_settings/tests/run_probes.gd
```

The runner discovers every `.gd` probe directly inside `tests/probes/`, runs each in an isolated headless Godot process, terminates a probe after 60 seconds, and reports all failures before returning a non-zero exit code.

## Support

The development project targets Godot 4.8.
Bug reports should include the Godot version, a minimal settings config, relevant errors, and reproduction steps.
See [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) for checks to perform before publishing.
