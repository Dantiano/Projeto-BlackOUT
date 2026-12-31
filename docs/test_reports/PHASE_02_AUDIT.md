# Relatório de Auditoria e Homologação — Fase 02 (FPS Controller)

**Data:** 2026-12-30  
**Repositório:** `https://github.com/Dantiano/Projeto-BlackOUT`  
**Branch / Commit base sincronizado:** `main` (`debf1bba418ca7dc67e381ac7f4884f0f7eae67a`)  
**Engine executada:** `Godot Engine v4.8.stable.official.6b1d9928d`  

---

## 1. Arquivos Inspecionados
- `project.godot`
- `scripts/player/player_controller.gd`
- `scripts/movement/movement_controller.gd`
- `scripts/camera/camera_controller.gd`
- `scripts/ui/touch_controls.gd`
- `scenes/player/player.tscn`
- `scenes/player/player_test.tscn`
- `tests/phase_01_runner.gd`
- `tests/phase_02_runner.gd`
- `docs/test_reports/PHASE_02_IMPLEMENTATION.md`
- `docs/architecture/ARCHITECTURE.md`
- `README.md`

Protótipo visual Web (`src/**`) preservado intacto e isolado via `src/.gdignore`.

---

## 2. Problemas Encontrados (Baseline)

| Severidade | Arquivo | Problema identificado |
|---|---|---|
| **Crítico** | `tests/phase_02_runner.gd` | Falhava ao compilar no Godot 4.8 (`Compile Error: Identifier not found: InputRouter`) porque scripts `extends SceneTree` executados via `--script` não enxergam Autoloads como identificadores globais em tempo de compilação. |
| **Crítico** | `scripts/movement/movement_controller.gd` | O teste de `jump` estava aninhado dentro de `if body.velocity.y < 0.0:`. Quando o jogador estava em piso plano com `velocity.y == 0.0`, o pulo não disparava. Além disso, não verificava `is_crouching` / teto livre antes de pular. |
| **Alto** | `scripts/movement/movement_controller.gd` | Desaceleração horizontal no ar usava `ground_deceleration` (`30.0 m/s²`), matando o momento aéreo ao soltar teclas direcionais após pular. |
| **Alto** | `scripts/movement/movement_controller.gd` | `get_target_speed()` verificava apenas `_is_crouch_requested()` em vez do estado físico `is_crouching`, permitindo correr a `8.0 m/s` enquanto fisicamente agachado sob um obstáculo baixo. |
| **Médio** | `scripts/movement/movement_controller.gd` | `_can_stand()` alocava novos `CapsuleShape3D` e `PhysicsShapeQueryParameters3D` a cada frame de física agachado; faltava guarda nula para `camera_pivot` e `delta <= 0`. |
| **Alto** | `scripts/camera/camera_controller.gd` | `_unhandled_input()` usava `InputRouter.is_action_just_pressed(&"pause")` em vez de `event.is_action_pressed(&"pause")`; clique recapturava mouse mesmo com `OS.has_feature("mobile")`. |
| **Alto** | `scripts/ui/touch_controls.gd` | Layout com posições fixas em pixels (risco de sobreposição em telas menores), código duplicado entre `_button_at()` e `_button_rect()`, ausência de `queue_redraw()` ao pressionar/soltar botões, ausência de knob visual do joystick e ausência de limpeza em `NOTIFICATION_APPLICATION_PAUSED`/`NOTIFICATION_WM_WINDOW_FOCUS_OUT` (entradas presas ao alternar app no Android). `_exit_tree()` também chamava `release_all_virtual_actions()` mesmo quando touch nunca havia sido usado no desktop. |
| **Médio** | `scenes/player/player_test.tscn` | Continha apenas piso plano, sem obstáculo de teto baixo nem rampa para validar agachamento bloqueado e inclinação. |

---

## 3. Correções Realizadas

1. **`scripts/movement/movement_controller.gd`**
   - Pulo retirado de dentro de `if body.velocity.y < 0.0:`, passando a validar `not is_crouching and _can_stand(body)`.
   - Adicionado `@export var air_deceleration: float = 2.0` para preservar momento aéreo.
   - Adicionados estado `is_crouching: bool`, sinal `crouch_state_changed(is_crouched: bool)` e `reset_state()`.
   - `get_target_speed()` agora respeita `is_crouching` mesmo quando a tecla de crouch é solta sob teto baixo.
   - Pré-alocação de `_stand_test_shape` e `_stand_query` em `_ready()` (zero alocação por frame ao checar teto).
   - Guardas para `camera_pivot == null`, `body == null`, `delta <= 0.0` e projeção explícita `direction.y = 0.0`.
2. **`scripts/camera/camera_controller.gd`**
   - `_unhandled_input()` atualizado para `event.is_action_pressed(&"pause")` e guarda `not OS.has_feature("mobile")` na captura de mouse.
   - Adicionadas guardas `body == null or delta <= 0.0` e `reset_look()`.
3. **`scripts/player/player_controller.gd`**
   - Adicionado `reset_state(spawn_transform: Transform3D)` para reiniciar posição, velocidade, postura e câmera sem estados residuais.
4. **`scripts/ui/touch_controls.gd`**
   - Layout escalável com base em `1280×720` (`clampf` entre `0.65` e `1.35`), fonte única de verdade em `_button_rect()`.
   - Adicionados `queue_redraw()` em eventos de botão/resize e desenho do thumb knob do joystick.
   - Adicionado `_notification()` limpando todos os toques em `NOTIFICATION_APPLICATION_PAUSED` e `NOTIFICATION_WM_WINDOW_FOCUS_OUT` via `clear_all_touches()`.
   - `_exit_tree()` só limpa ações virtuais se houver toques ativos.
5. **`scenes/player/player_test.tscn`**
   - Adicionados obstáculo `LowCeiling` (`1.35 m` de altura livre em `z = -6`) e rampa `Ramp` (`20°` em `x = 6, z = -6`), com `load_steps=12`.
6. **`tests/phase_02_runner.gd`**
   - Reescrito para resolver Autoloads via `root.get_node_or_null(...)` e expandido para cobrir normalização diagonal, sprint, pulo em piso plano (`velocity.y == 0`), momento aéreo, agachamento físico sob teto baixo, câmera (yaw/pitch/inversão Y/drenagem de delta stale), multitoque simultâneo, limpeza de toques presos e `reset_state()`.

---

## 4. Testes Executados (Godot 4.8-stable Real)

Comandos:
```bash
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --editor --quit --path .
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_01_runner.gd
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_02_runner.gd
```

### Resultado Consolidado
- **Importação headless (`--editor --quit`):** **OK** (`exit 0`, 0 erros).
- **Regressão Fase 01 (`phase_01_runner.gd`):** **`PASSED=95 | FAILED=0 | NOT_RUN=3`** (`exit 0`).
- **Suíte Fase 02 (`phase_02_runner.gd`):** **`PASSED=40 | FAILED=0 | NOT_RUN=3`** (`exit 0`).

### Evidências Individuais Relevantes (Fase 02)
- `Diagonal movement does not exceed walk_speed (actual=5.20)` — **PASS**
- `Sprint reaches higher speed than walk (actual=8.00)` — **PASS**
- `Jump works even when velocity.y was 0.0 on flat floor (peak_dy=0.64)` — **PASS**
- `Airborne deceleration preserves horizontal momentum (air_z=3.70)` — **PASS**
- `Crouch physically shrinks capsule height (actual=1.12)` — **PASS**
- `Player cannot stand up beneath low ceiling obstacle (actual=1.12)` — **PASS**
- `Forced crouch keeps is_crouching = true` — **PASS**
- `Forced crouch blocks sprint speed under low ceiling` — **PASS**
- `Player stands back up when ceiling is clear (actual=1.80)` — **PASS**
- `Camera pitch clamps at +85 deg / -85 deg` — **PASS**
- `Mouse X rotates player yaw (actual=-10.00)` / `Mouse Y rotates camera pitch (actual=-5.00)` — **PASS**
- `Invert Y reverses pitch direction` — **PASS**
- `CameraController drains stale pointer delta in gamepad mode` — **PASS**
- `Multi-touch joystick presses move_forward` + `button presses fire simultaneously` + `look drag accumulates delta simultaneously` — **PASS**
- `clear_all_touches releases stuck move_forward / fire` — **PASS**
- `reset_state zeroes player velocity / resets camera pitch to 0 / restores standing capsule height` — **PASS**

---

## 5. Limitações e Testes NÃO Executados
- **Gamepad físico:** nenhum controle físico conectado neste container.
- **Execução visual `F6` / GPU real / FPS:** container sem Vulkan/GPU e sem display server.
- **Android (APK + touchscreen real + proporções de tela):** SDK/JDK/templates de exportação e dispositivo Android indisponíveis.
- **Push direto ao GitHub:** container sem credenciais de escrita em `Dantiano/Projeto-BlackOUT`.

---

## 6. Estado Final da Fase 02

**Classificação: APROVADA COM RESSALVAS (núcleo nativo em Godot 4.8-stable headless)**  
Todos os bugs críticos e altos identificados na auditoria foram corrigidos, a regressão da Fase 01 passou (`95/95`) e a suíte expandida da Fase 02 passou (`40/40`). Permanecem pendentes: validação visual com GPU (`F6`), teste com gamepad físico, homologação em dispositivo Android físico e sincronização remota do commit na branch `main`.

**Fase 03 NÃO foi iniciada.**
