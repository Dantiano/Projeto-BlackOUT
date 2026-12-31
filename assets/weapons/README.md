# Weapon Assets (Placeholder Notice)

Este diretório armazenará os modelos 3D finais (`.glb`), texturas PBR e materiais otimizados para o renderer **Mobile** do Godot 4.8.

Na **Fase 03**, as armas utilizam cenas provisórias modulares em `res://scenes/weapons/`:
- `rifle_placeholder.tscn`
- `pistol_placeholder.tscn`

Para substituir um modelo provisório pelo asset final, atualize apenas o campo `model_scene` do respectivo recurso em `res://resources/weapons/` (preservando um nó `MuzzlePoint` do tipo `Marker3D`).
