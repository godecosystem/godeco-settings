---
title: Editing Sessions
description: Build options menus with Apply, Undo, Discard, Reset, and live-edit workflows.
---

## Why use a session

If your options menu has an **Apply** or **Cancel** button, you do not want every click to immediately change the live game or save to disk. `GodecoSettingsSession` gives your menu a temporary draft copy of all settings. Players can experiment freely, then click **Apply** to activate and save their changes—or **Undo** to go back without touching the live settings.

## Create a session

Create a `GodecoSettingsSession` and connect it to `GodecoSettings` when your menu opens. Wait for `GodecoSettings.initialization_finished` if your menu might open right at game startup:

```gdscript
func open_session() -> GodecoSettingsSession:
    if not GodecoSettings.is_initialized():
        await GodecoSettings.initialization_finished

    var session := GodecoSettingsSession.new()
    var error: Error = session.configure(GodecoSettings)
    if error != OK:
        push_error("Could not open settings: %d" % error)
        return null
    return session
```

In this default mode, changing a draft setting does not affect the live game or update Godot's audio, display, or input systems until you call `apply()`.

## Edit, undo, and reset drafts

Every draft setting in a session uses the same methods as a live setting, plus undo and change tracking:

| Method | What it does |
| --- | --- |
| `set_value(value)` | Changes the draft value |
| `undo()` | Reverts the setting to the value it had when the menu opened (or last applied) |
| `reset()` | Resets the setting to your default value |
| `is_modified()` | Returns `true` if the draft differs from when the menu opened (or last applied) |
| `is_default()` | Returns `true` if the draft matches your default value |

You can also call `is_modified()` and `is_default()` on a section to check that section and all of its nested subsections at once, or undo/reset whole sections:

```gdscript
var draft: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
if draft != null:
    draft.set_value(false)

session.undo_section(&"gameplay")
session.reset_all()
```

> [!TIP]
> **Undo** and **Reset** do different things: **Undo** puts back the value the player started with when the menu opened (or last clicked Apply), while **Reset** puts back your original default value.

## Apply changes

Call `apply()` when the player clicks **Apply** to copy all draft values into the live settings and save them to disk:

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

When `apply()` succeeds, the newly applied values become the new starting point for future **Undo** actions. If saving to disk fails, the session restores the previous live values and keeps the player's draft so they can try again.

> [!WARNING]
> If another script changes a live setting while your menu is open, the session marks a conflict (`has_conflicts()` becomes `true` and `conflict_changed` fires) and blocks `apply()` so the menu does not accidentally overwrite that newer value. Close and reopen the session to pick up the updated values.

## Apply changes immediately

If your menu should preview every change right away (such as a volume slider or fullscreen toggle) while still letting the player click **Undo** to revert to where they started, pass `true` as the second argument to `configure()`:

```gdscript
func open_live_session() -> GodecoSettingsSession:
    if not GodecoSettings.is_initialized():
        await GodecoSettings.initialization_finished

    var session := GodecoSettingsSession.new()
    if session.configure(GodecoSettings, true) != OK:
        push_error("Could not open live settings.")
        return null

    var draft: GodecoSetting = session.get_setting(&"gameplay.screen_shake.enabled")
    if draft != null:
        draft.set_value(false)
    return session
```

In immediate mode, every edit and undo updates the live setting right away, and `GodecoSettingsConfig.auto_save` decides whether those edits are saved automatically. The session still remembers the starting values until you call `apply()`.

> [!IMPORTANT]
> Always call `session.close()` when your settings menu closes. Closing disconnects the session from `GodecoSettings` and stops any further edits on the old draft.
