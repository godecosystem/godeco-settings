## Godeco Settings

Every game with an options menu ends up needing the same boilerplate: storing defaults, checking player input, and saving choices to a file. The [Godeco Settings addon](godot/addons/godeco_settings/README.md) handles that data for you so you can define each option once, use its value in your game, and save it to a config file without writing custom save and load code for every setting.

This repository holds the addon source, its documentation, and the Godot 4.8 project used to build and test it. Open `godot/project.godot` in Godot 4.8 to work on the addon or try the example menus.

> [!NOTE]
> The plugin is turned off in this development project until you create a settings configuration file for the project. The addon has not been published yet.

## Testing

The **Test and build** workflow runs automatically on every push and pull request. It runs the automated test suite and uploads a packaged addon ZIP.

To run the same checks locally, install Godot 4.8 and make sure the `godot` command works in your terminal. Then run these commands from the repository root:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_settings/tests/run_probes.gd
```

## Releases

Run the **Prepare release** workflow manually on `main` to test the addon and create a draft release on GitHub. Review the draft before publishing it.

- The first planned release is `v1.0.0`.
- Later version numbers follow Conventional Commits, defaulting to a patch bump when no larger bump is requested.
- The packaged plugin gets stamped with the release version automatically without changing source files.
- Resolve any existing draft releases or conflicting tags before running the workflow again.
