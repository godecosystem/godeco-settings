# Godeco Settings

This development project contains the [Godeco Settings addon](godot/addons/godeco_settings/README.md).
The addon has not yet been published.

Open `godot/project.godot` in Godot 4.8 to develop the addon or try its example scenes.
The plugin is not enabled by default because it requires a project-owned settings configuration.

## Testing

The **Test and build** workflow runs on pushes and pull requests, runs the probes, and uploads an addon ZIP.

With Godot 4.8 on `PATH`, import the project and run its probes:

```powershell title="godot/addons/godeco_settings/tests/run_probes.gd"
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_settings/tests/run_probes.gd
```

## Releases

Run **Prepare release** manually on `main` to test and create a draft release; review and publish it on GitHub.
The first release is `v1.0.0`; later versions follow Conventional Commits, with other changes defaulting to a patch.
The packaged plugin is stamped with the release version without changing the source.
Resolve existing drafts or conflicting tags before preparing another release.
