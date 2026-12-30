---
title: Introduction
description: What Godeco Settings provides and how it fits into a Godot project.
---

## Why use Godeco Settings

Almost every game needs options like volume, screen shake, difficulty, or remappable keys. Writing custom save and load code for each option gets repetitive fast, especially once you add Apply and Undo buttons or need to recover from a broken save file.

Godeco Settings handles the settings data for you. Define each option once in a Godot resource, read or change it anywhere in your game, and save player choices to a config file automatically or whenever your game chooses.

The addon never forces a menu layout, theme, or UI toolkit. You build the menu with whatever Godot controls you want. For common engine options, you can also use built-in setting types that control audio buses, frame rate limits, window modes, and Input Map actions directly.

## Where your settings live

Your game's settings live in a `GodecoSettingsConfig` resource that belongs to your project, saved by default at `res://godeco_settings.config.tres`. Keep this file outside `addons/godeco_settings/` so updating the addon never overwrites your game's options.

If you want to explore working UI examples, the addon also includes optional sample scenes at `res://addons/godeco_settings/demo/settings_demo.tscn` and `res://addons/godeco_settings/showcase/settings_showcase.tscn`. You can copy ideas from them or delete those folders without affecting the core addon.

## How the pieces fit together

- `GodecoSettingsConfig` — the main resource file for your game's options. It sets where player choices are saved, whether autosave is turned on, your list of sections, and any optional setting generators.
- `GodecoSettingsSection` — a named category such as `gameplay` or `audio`. Sections keep your options in order and can contain both settings and nested subsections.
- Setting resources (such as `GodecoBoolSetting` or `GodecoSliderSetting`) — each one defines a single option with an ID, a default value, and an optional display name and description.
- `GodecoSettings` autoload — when the game starts, this global node makes live working copies of your sections and settings, loads saved player choices into them, and lets your scripts look up any option by its full path (such as `gameplay.screen_shake`).
- `GodecoSettingsSession` — a temporary editing copy of your settings for menus that have Apply, Undo, or Discard buttons. Changes stay in the draft until the player confirms them.

> [!NOTE]
> Saving a setting does not automatically make your game react to it. Built-in audio, FPS, fullscreen, and keybind settings update Godot directly, while your own gameplay options (like screen shake or difficulty) need your game code to read `get_value()` or connect to `value_changed`.

## When to use it

Reach for Godeco Settings when your game needs player-facing options that have reliable save keys, type-checked defaults, live change signals, or an Apply and Undo menu. If a value is only for internal tuning in the editor and players never change or save it, a regular `@export` variable or plain `Resource` is simpler.

Continue with [Quick Start](quick-start.md) to set up your first option, or read [Settings Config](../settings/schema.md) to plan your sections and settings.
