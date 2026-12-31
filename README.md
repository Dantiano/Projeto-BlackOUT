# PROJECT BLACKOUT

Godot 4.8-stable foundation for a 3D arcade FPS targeting PC and Android.

## Open
1. Install Godot 4.8-stable (standard build).
2. Extract this folder.
3. Import `project.godot` in Godot Project Manager.
4. Open and run the project (F5).

## Current scope
This package contains the Phase 01 foundation only:
- project settings and Mobile renderer baseline
- core autoloads
- device-agnostic InputRouter
- persistent settings manager
- diagnostic boot scene
- architecture and acceptance checklist

It does NOT yet contain player movement, weapons, combat, bots, production maps or touch HUD.

## Important
Windows and Android export presets are intentionally not generated yet because SDK/JDK paths and local export-template installation are machine-specific. Configure them in Project > Export after installing the official export templates and Android build prerequisites.

## Validation status
Package structure and UTF-8 text files inspected. Godot editor import/parser/runtime validation has not yet been performed.

## Version
Godot 4.8-stable. Do not open and resave this project in an older Godot release.
