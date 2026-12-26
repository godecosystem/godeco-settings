# Release Checklist

- Confirm `plugin.cfg` and `CHANGELOG.md` use the intended version.
- Run a headless editor import with the supported Godot version.
- Run `tests/run-probes.gd` to execute every probe in `tests/probes/`.
- Launch the practical menu and all-types showcase; test compact and desktop window sizes.
- Verify apply, reset setting, reset section, reset all, key capture, clear, cancel, and persistence.
- Confirm core files do not reference optional concrete setting classes.
- Disable and re-enable the plugin in a disposable project to verify autoload cleanup and restore.
- Review new public API and persisted-format changes for README and changelog coverage.
- Package only addon-owned files and verify `LICENSE` is present.
