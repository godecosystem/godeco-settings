# Godeco Settings

Godeco Settings is a headless, typed settings API with ConfigFile persistence and live change signals.
It provides optional engine integrations without imposing controls, layout, or a UI toolkit.

This project is currently a `0.1.0` alpha. Saved-data compatibility is a design goal, but public APIs
may still change before `1.0.0`.

## Installation

1. Copy `addons/godeco-settings` into the project.
2. Enable **Godeco Settings** under **Project > Project Settings > Plugins**.
3. Create a project-owned `GodSettingsConfig` resource. The default path is
   `res://settings_config.tres`.

The plugin registers `god_settings/config_path` in Project Settings when another location is needed
and installs the `GodSettings` autoload. Disabling the plugin removes both entries. Disable the
plugin before deleting its folder so Godot can perform that cleanup. Project schema files live
outside the addon directory, so addon upgrades cannot overwrite them.

## Folder structure

- `scripts/core/` — the `GodSettings` autoload.
- `scripts/resources/` — `GodSettingsConfig`, `GodSettingsSection`, and `GodSettingsDiagnostic`.
- `scripts/settings/base/` — `GodSetting` and the primitive types (`Bool`, `Int`, `Float`, `Color`).
- `scripts/settings/extensions/` — `GodOptionSetting`, `GodSettingChoice`, `GodSliderSetting`, and
  `GodKeybindSetting`.
- `scripts/settings/integrations/` — the optional `GodAudioSetting`, `GodFPSSetting`, and
  `GodFullscreenSetting` engine integrations.
- `scripts/settings/providers/` — `GodSettingsProvider` and `GodInputActionsProvider`.
- `icons/` — the `GodSettingsConfig` editor icon.
- `examples/` — the optional tabbed menu and all-types showcase (see below).

## Schema

`GodSettingsConfig` defines the save path, autosave behavior, ordered sections, and optional
providers. Providers generate settings without requiring a resource for every definition.
Each `GodSettingsSection` has an ID, optional display name and description, and an ordered array of
settings. Each `GodSetting` has a globally unique ID, optional display name and description, and a
typed default value.

Blank display names resolve to `String(id).capitalize()`. Configuration resources are immutable
definitions. The autoload duplicates them into runtime sections and settings, then loads current
values into those copies.

Built-in types:

- `GodBoolSetting`, `GodIntSetting`, `GodFloatSetting`, and `GodColorSetting`
- `GodOptionSetting`, exposing an integer index while persisting a stable choice ID
- `GodSliderSetting`, containing `min_value`, `max_value`, and `step`
- `GodKeybindSetting`, containing captured InputMap defaults
- `GodFullscreenSetting`, preset-based `GodFPSSetting`, and bus-configurable `GodAudioSetting`

Setting scripts are grouped by responsibility: `base` contains `GodSetting` and primitive typed
settings, `extensions` contains reusable specialized behavior, `integrations` applies values to
engine systems, and `providers` generates setting definitions such as InputMap actions.

### Stable Options

Option runtime values remain integer indices for convenient use with `OptionButton`. Each ordered
`GodSettingChoice` contains a stable ID, label, optional description and icon, and a free-form
metadata dictionary. ConfigFile stores the selected choice ID, so labels can be renamed and choices
can be reordered without changing saved meaning. Every option must define at least one choice, and
choice IDs must be non-empty and unique. Saves created before `0.1.0` that contain integer indices
are accepted and rewritten.

```gdscript
var low := GodSettingChoice.new(&"low", "Low")
low.description = "Prioritize performance."
low.metadata = {&"render_scale": 0.75}

quality.choices = [
	low,
	GodSettingChoice.new(&"medium", "Medium"),
	GodSettingChoice.new(&"high", "High"),
]
quality.default_value = 1
```

Use `get_choice(index)`, `get_choice_by_id(id)`, or `get_selected_choice()` to access rich choice
data. Projects that need typed metadata can subclass `GodSettingChoice` and add exported fields;
subclass instances remain valid entries in `GodOptionSetting.choices`.

`GodFPSSetting` provides 30, 60, 90, 120, 144, 240, and No Limit presets. Like other options, its
runtime value is the selected index and its saved value is a stable ID. Legacy raw FPS integers are
migrated to the matching preset; No Limit applies `Engine.max_fps = 0`. FPS and fullscreen hide
their inherited choice array in the Inspector because their fixed indices map directly to engine
behavior. Regular `GodOptionSetting` resources keep choices editable.

## Discovery API

```gdscript
for section: GodSettingsSection in GodSettings.get_sections():
	print(section.display_name)
	for setting: GodSetting in section.settings:
		print(setting.display_name, setting.get_value())
```

The singleton exposes `get_sections`, `get_section`, `get_settings`, `get_setting`, `has_setting`,
section/all reset methods, and `save`. Pass a section ID to `get_settings` to receive only that
category. All setting types use the same value API.

Runtime settings expose `get_value`, `set_value`, `reset`, and `value_changed`. `set_value` returns
`false` when validation rejects a value, allowing controls to restore the current value.
Values that normalize to the current value are accepted without reapplying, emitting, or saving.

```gdscript
var setting: GodSetting = GodSettings.get_setting(&"show_fps")
setting.value_changed.connect(_on_show_fps_changed)
if not setting.set_value(true):
	push_warning("The value was rejected")
```

## Building UI

Render specialized subclasses before their parents because option settings are integers and sliders
are floats:

```gdscript
func create_control(setting: GodSetting) -> Control:
	if setting is GodKeybindSetting:
		return create_keybind_control(setting)
	if setting is GodOptionSetting:
		return create_option_control(setting)
	if setting is GodSliderSetting:
		return create_slider_control(setting)
	if setting is GodBoolSetting:
		return create_checkbox(setting)
	if setting is GodColorSetting:
		return create_color_control(setting)
	if setting is GodIntSetting or setting is GodFloatSetting:
		return create_number_control(setting)
	return create_unsupported_control(setting)
```

A checkbox can bind in both directions without knowing anything about persistence:

```gdscript
func create_checkbox(setting: GodBoolSetting) -> CheckBox:
	var checkbox := CheckBox.new()
	checkbox.text = setting.display_name
	checkbox.tooltip_text = setting.description
	checkbox.button_pressed = setting.get_value()
	checkbox.toggled.connect(setting.set_value)
	setting.value_changed.connect(
		func(value: bool) -> void: checkbox.set_pressed_no_signal(value)
	)
	return checkbox
```

Use each `GodSettingChoice` in `GodOptionSetting.choices` to populate labels, descriptions, and
icons in an `OptionButton`, and copy
`GodSliderSetting.min_value`, `max_value`, and `step` onto a slider. The addon deliberately leaves
layout, styling, localization, and key-capture UX to the project.

## Input Actions

Add a `GodInputActionsProvider` to `GodSettingsConfig.providers` to turn every project InputMap
action into a generated `GodKeybindSetting`. Set its exported `section_id` to the section name your
project uses. Add an explicit
keybind definition with the same action ID to supply display metadata; configured definitions are
registered first and providers only fill missing IDs. Users never need to create a resource for
every keybind.

Only overridden bindings are persisted. Reset restores a deep copy of the original events and erases
the ConfigFile override. Built-in `ui_*` actions are excluded.

```gdscript
var jump: GodSetting = GodSettings.get_setting(&"jump")
jump.set_value([new_event])
jump.reset()

GodSettings.reset_section(&"controls")
```

The provider is optional and separate from the registry. Projects that delete the keybind setting
and InputMap provider can continue using the rest of God Settings.

## Saving

`auto_save` enables persistence after changes. `auto_save_delay` defaults to `0.2` seconds and
coalesces rapid edits such as slider drags into one disk write. Call `save()` for an immediate write
or `flush()` to write only when data is dirty. Dirty data is also flushed when the controller exits
the scene tree. Set `auto_save` to `false` when the project owns save timing.

Save failures leave the controller dirty so a later `save()` or `flush()` can retry.

## Migrations

Add previous setting keys to `GodSetting.legacy_ids` and previous section names to
`GodSettingsSection.legacy_ids`. The registry checks canonical IDs first, migrates the first legacy
match, writes the current encoded representation, and removes the old key. IDs and aliases must be
globally unambiguous.

Custom value formats can override `_decode_value()` and `_encode_value()`. Decoded values still pass
through normal validation and normalization before they are applied.

## Diagnostics

Registration problems continue to appear in Godot's output and are also available through
`GodSettings.get_diagnostics()`. Each `GodSettingsDiagnostic` includes severity, code, message, and
available section, setting, and provider IDs. Use `is_initialized()` when startup order matters, or
connect to `initialization_finished` before adding a manually configured controller to the tree.

## Custom Settings

Extend the nearest typed setting, or extend `GodSetting` directly for a new value type. Override
`_get_registration_error()` for definition validation, `_prepare_runtime()` to capture engine state,
`_is_valid(value)` and `_normalize(value)` for values, and `_apply(value)` for side effects. Override
`_should_store_value(value)` when default-equivalent values should be omitted from storage. Override
`_encode_value()` and `_decode_value()` when runtime and persisted representations differ.
Fixed-choice settings expose labels through `get_choices()` so generic consumers do not need
concrete type checks. Option-aware consumers can use the rich choice lookup methods instead.

Keep runtime state outside definition resources. God Settings duplicates each definition, prepares
the runtime copy, loads and normalizes its stored value, connects persistence, and only then exposes
it through the registry.

Treat exported schema fields as definition-time metadata. Runtime copies lock their IDs after
registration so registry and ConfigFile keys cannot diverge.

## Optional UI Example

Open `res://addons/godeco-settings/examples/ui/settings-demo.tscn` for a ready-to-use tabbed options
menu with practical Gameplay, Display, Audio, and Controls settings. Instance
`settings-panel.tscn`, call `setup(GodSettings)`, and connect `close_requested` to embed the same
menu in a project. The panel creates one tab per configured section and does not own pausing,
routing, or scene changes.

Open `res://addons/godeco-settings/examples/ui/showcase/settings-showcase.tscn` to inspect every shipped
setting family. Both launchers use isolated controllers, namespaced actions, and separate save
files; the headless core never imports either example.

Run the isolated behavior probes with:

```powershell
godot --headless --path . --script res://addons/godeco-settings/tests/run-probes.gd
```

The runner discovers every `.gd` probe directly inside `tests/probes/`, runs each in an isolated
headless Godot process, terminates a probe after 60 seconds, and reports all failures before
returning a non-zero exit code.

## Support Policy

The `0.x` series targets the Godot version declared by the host project and receives fixes on a
best-effort basis. Breaking API changes may occur in minor alpha releases and will be recorded in
`CHANGELOG.md`; persisted-format migrations will be provided when practical. Bug reports should
include the Godot version, a minimal settings config, diagnostics, and reproduction steps.

See `RELEASE_CHECKLIST.md` for the checks required before publishing an alpha build.
