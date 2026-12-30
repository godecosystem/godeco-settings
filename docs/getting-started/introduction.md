---
title: Introduction
description: What Godeco Settings provides and how it fits a Godot project.
---

Godeco Settings is a headless, typed settings API for Godot 4.8 projects. It builds an ordered runtime registry from project-owned resources, stores values in a `ConfigFile`, and emits live change signals.

The addon does not impose a layout or UI toolkit. Your project decides how to present controls and apply game-specific values. It also includes optional integrations for audio buses, FPS, fullscreen mode, and InputMap actions.

<!-- godeco:tree -->
```text
addons/
  godeco_settings/
    scripts/
      core/
      resources/
      settings/
        base/
        extensions/
        integrations/
        providers/
    demo/
    showcase/
project.godot
godeco_settings.config.tres
```

The project-owned `godeco_settings.config.tres` resource is the source of truth for sections and setting definitions. The addon folder contains runtime code and bundled fallback resources.

## Core concepts

- A `GodecoSettingsConfig` defines the save path, autosave behavior, ordered sections, and optional providers.
- A `GodecoSettingsSection` is an ordered category. Sections can contain settings and nested sections.
- A setting resource declares an ID, optional label and description, and typed developer default.
- The `GodecoSettings` autoload duplicates definitions into runtime objects and exposes them by full path.
- `GodecoSettingsSession` captures drafts for Apply, Undo, and Discard workflows.

> [!NOTE]
> Engine integrations and persisted values are separate concerns. Persistence does not mean every setting is automatically meaningful in your game; connect to `value_changed` or read `GodecoSetting.get_value()` where your game logic needs the value.

## When to use it

Use Godeco Settings when settings need stable IDs, typed defaults, validation, persisted values, live signals, or an Apply/Undo menu. Use ordinary exported variables or project-specific resources when no such lifecycle is needed.

Continue with [Quick Start](quick-start.md), or review the [Settings Schema](../settings/schema.md) before creating a configuration.
