# PROJECT BLACKOUT — Architecture baseline

## Engine
- Godot 4.8-stable
- GDScript (typed)
- Mobile renderer baseline
- PC + Android targets

## Architectural rules
1. Gameplay systems must not read hardware-specific input directly.
2. `InputRouter` is the device-agnostic input facade.
3. Global services are limited to GameManager, SceneManager, SettingsManager and InputRouter.
4. Scene-local systems remain children of their owning scenes.
5. Weapon, bot and gameplay tuning data will use custom Resources.
6. No gameplay logic in UI scripts.
7. No large monolithic scripts.
8. Each phase must pass functional, integration, regression and performance checks.

## Input actions
- move_forward / move_back / move_left / move_right
- fire / aim / reload
- jump / crouch / sprint / slide
- switch_weapon / interact / pause

Touch controls should call `InputRouter.set_virtual_action()` and
`InputRouter.submit_virtual_look()` rather than implementing separate gameplay logic.

## Rendering
Mobile renderer is the baseline for Android and PC. Compatibility is a fallback profile.
Forward+ is not part of the initial production baseline.

## Current phase
Phase 01 only. No player controller, weapon implementation, bot AI or production map is included yet.
