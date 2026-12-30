---
title: Godeco Settings
description: Define, save, and connect game options in Godot without repetitive boilerplate.
---

## Overview

Building an options menu from scratch usually means writing the same save, load, validation, and reset code over and over for every volume slider, graphics toggle, and keybind. Godeco Settings takes care of that data layer for you. Define each option once in a Godot resource, read or change it anywhere in your game, and save player choices to a config file.

Your project still has full control over how the menu looks and which Godot UI controls it uses. When you want ready-made behavior for common engine options, the addon also includes optional setting types that directly control audio buses, frame rate limits, window modes, and Input Map actions.

To get started, copy `addons/godeco_settings` into your project and enable **Godeco Settings** under **Project > Project Settings > Plugins**. The addon targets Godot 4.8 and runs in the background as an autoload without adding an editor dock.

## Start here

- [Introduction](getting-started/introduction.md) — learn what Godeco Settings handles and how its pieces fit together.
- [Quick Start](getting-started/quick-start.md) — install the addon, add your first setting, and save a value in minutes.

## Reference

- [Settings Config](settings/schema.md) — organize sections, settings, paths, and save options in a config resource.
- [Setting Types](settings/setting-types.md) — pick from toggles, numbers, sliders, dropdowns, keybinds, and built-in engine settings.
- [Saving Settings](saving-and-editing/persistence.md) — control config file saving, autosave, and recovery from bad save files.
- [Editing Sessions](saving-and-editing/editing-sessions.md) — build menus with Apply, Undo, Discard, and Reset buttons.

## Building UI

- [Connecting Controls](building-a-settings-ui/binding-controls.md) — wire up Godot checkboxes, sliders, and dropdowns to your settings.
- [Input Actions](building-a-settings-ui/input-actions.md) — turn your project's Input Map actions into remappable keybind settings.

## Customization

- [Custom Settings](customization/custom-settings.md) — create your own setting types and custom setting generators.
