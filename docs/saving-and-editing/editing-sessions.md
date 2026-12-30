---
title: Editing Sessions
description: Implement Apply, Undo, reset, conflicts, and immediate-edit workflows.
---

Use `GodecoSettingsSession` when a menu should separate draft edits from active settings.

```gdscript
var session: GodecoSettingsSession = GodecoSettingsSession.new()
var error: Error = session.configure(GodecoSettings)
if error != OK:
    push_error("Could not open settings: %d" % error)
```

The settings controller must be initialized before `configure()` is called. Wait for `GodecoSettings.initialization_finished` when startup order matters.

```gdscript
func open_session() -> GodecoSettingsSession:
    if not GodecoSettings.is_initialized():
        await GodecoSettings.initialization_finished

    var session := GodecoSettingsSession.new()
    if session.configure(GodecoSettings) != OK:
        push_error("Could not open settings.")
        return null
    return session
```

The session duplicates runtime values and runtime state. Draft edits do not change active settings or engine integrations until they are applied.

## Draft state

Session settings expose the same public value API as runtime settings:

- `set_value(value)` changes the draft
- `reset()` restores the developer default
- `undo()` restores the session baseline
- `is_modified()` checks the baseline
- `is_default()` checks the developer default

Sections expose `is_modified()` and `is_default()` across their descendants.

```gdscript
var draft: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
if draft != null:
    draft.set_value(false)

session.undo_section(&"gameplay")
session.reset_all()
```

Reset is not Undo: reset uses developer defaults, while Undo uses the value captured when the session opened or last applied.

## Apply

Call `apply()` to activate and save the complete draft:

```gdscript
func apply_settings(session: GodecoSettingsSession) -> bool:
    if session.has_conflicts():
        push_error("Settings changed outside this session.")
        return false

    var error: Error = session.apply()
    if error != OK:
        push_error("Could not apply settings: %d" % error)
        return false
    return true
```

If saving fails, active values are restored and the draft remains available for retry. Successful Apply replaces the baseline.

> [!WARNING]
> Apply is blocked while an active setting changed outside the session. Close and reopen the session to capture the newer values.

## Automatic editing

Pass `true` as the second argument to apply each edit immediately:

```gdscript
func open_automatic_session() -> GodecoSettingsSession:
    if not GodecoSettings.is_initialized():
        await GodecoSettings.initialization_finished

    var automatic := GodecoSettingsSession.new()
    if automatic.configure(GodecoSettings, true) != OK:
        push_error("Could not open automatic settings.")
        return null

    var draft: GodecoSetting = automatic.get_setting(&"gameplay.screen_shake.enabled")
    if draft != null:
        draft.set_value(false)
    return automatic
```

Automatic mode still retains the opening baseline until `apply()` is called. The controller's existing autosave configuration controls persistence.

Call `close()` when finished. Closing disconnects the session from the controller and blocks later draft edits.
