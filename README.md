# Godeco Settings

This development project contains the [Godeco Settings addon](godot/addons/godeco-settings/README.md).
The addon has not yet been published.

Open `godot/project.godot` in Godot 4.8 to develop the addon or try its example scenes.
The plugin is not enabled by default because it requires a project-owned settings configuration.

## Testing

With Godot 4.8 on `PATH`, import the project and run its probes:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco-settings/tests/run-probes.gd
```
