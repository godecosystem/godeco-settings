## Godeco Settings

Every game with an options menu ends up writing the same boilerplate: storing defaults, validating player choices, saving to a file, and wiring Apply and Undo buttons. **Godeco Settings** handles that entire data layer for **Godot 4.8** so you define each option once, read or update it anywhere, and build your menu with whatever Godot `Control` nodes fit your game.

## Why choose Godeco Settings

- **Define options once in the Inspector**: Organize settings into ordered sections and nested subsections inside a project-owned `GodecoSettingsConfig` resource (`res://godeco_settings.config.tres`).
- **Bring your own UI**: Never forces a menu layout, theme, or UI toolkit—connect your own sliders, checkboxes, and buttons to live `value_changed` signals.
- **Built-in Godot engine settings**: Includes ready-to-use setting types for audio buses (`GodecoAudioSetting`), frame rate limits (`GodecoFPSSetting`), window modes (`GodecoFullscreenSetting`), and remappable Input Map keybinds (`GodecoKeybindSetting` and `GodecoInputActionsProvider`).
- **Apply, Undo, and Discard menus**: Use `GodecoSettingsSession` to edit a temporary draft copy of settings and commit or discard changes in one call.
- **Reliable persistence**: Automatically loads saved player choices at startup, supports autosave or manual saves, and recovers cleanly from missing or broken save files.
- **Sample scenes included**: Explore working tabbed and all-types menus in `demo/settings_demo.tscn` and `showcase/settings_showcase.tscn`, or delete them cleanly when you do not need them.

## Quick installation

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Download a release ZIP or copy `godot/addons/godeco_settings` into your project at `res://addons/godeco_settings`.

2. **Enable the plugin in Godot 4.8**

   Open **Project > Project Settings > Plugins** and enable **Godeco Settings**. This registers the `GodecoSettings` autoload and adds the `godecosystem/settings/config_path` Project Setting.

3. **Create your settings configuration file**

   Create a `GodecoSettingsConfig` resource at `res://godeco_settings.config.tres` outside `addons/` so addon updates never overwrite your game's options.

## Documentation

Read the full guides on the [Godecosystem documentation site](https://godecosystem.github.io/godecosystem/docs/settings), or browse them in this repository:

- [Introduction](docs/getting-started/introduction.md) — what Godeco Settings provides and how its pieces fit together.
- [Quick Start](docs/getting-started/quick-start.md) — set up your first option and read it in game code.
- [Packaged addon README](godot/addons/godeco_settings/README.md) — full API reference, setting types, and upgrade notes.

## Testing

This repository holds the addon source in `godot/addons/godeco_settings`, its documentation in `docs/`, and the Godot 4.8 development project in `godot/project.godot`.

The **Test and build** workflow runs automatically on every push and pull request, executing the test suite and uploading a packaged addon ZIP.

To run the same checks locally, install Godot 4.8 and make sure `godot` is on your `PATH`, then run from the repository root:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_settings/tests/run_probes.gd
```

## Releases

Run the **Prepare release** workflow manually on `main` to test the addon and create a draft release on GitHub. Review the draft before publishing it.

- The first release is `v1.0.0`.
- Later version numbers follow Conventional Commits, defaulting to a patch bump when no larger bump is requested.
- The packaged plugin gets stamped with the release version automatically without changing source files.
- Resolve any existing draft releases or conflicting tags before running the workflow again.

## Part of Godecosystem

Godeco Settings is part of the [Godecosystem](https://github.com/godecosystem) suite of Godot 4.8 addons: [Commands](https://github.com/godecosystem/godeco-commands), [Git Version](https://github.com/godecosystem/godeco-git-version), [Router](https://github.com/godecosystem/godeco-router), [Settings](https://github.com/godecosystem/godeco-settings), and [UI](https://github.com/godecosystem/godeco-ui).
