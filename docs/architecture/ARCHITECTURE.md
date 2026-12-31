# PROJECT BLACKOUT — Arquitetura Base (Fase 01)

## Baseline Tecnológico (Projeto Nativo)
- **Engine:** Godot 4.8-stable
- **Linguagem:** GDScript tipado
- **Renderizador de referência:** Mobile (`renderer/rendering_method="mobile"`)
- **Fallback Web:** Compatibility (`renderer/rendering_method.web="gl_compatibility"`)
- **Física 3D:** `GodotPhysics3D` (gravidade `9.8`, vetor `(0, -1, 0)`)
- **Display:** `1280x720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, orientação landscape (`0`)
- **Plataformas-alvo:** PC (Windows) e Android

## Separação Nativo vs. Protótipo Web
- O jogo principal reside exclusivamente em `project.godot`, `scenes/`, `scripts/`, `resources/`, `assets/`, `shaders/` e `tests/`.
- Os arquivos em `src/`, `index.html`, `package.json`, `vite.config.ts` e `tsconfig.json` pertencem **apenas ao protótipo visual Web (React/Three.js)** usado como referência de interface, cenário industrial e hierarquia de diagnóstico.
- Nenhuma lógica de jogo deve depender de JavaScript, TypeScript ou React.

## Regras Arquiteturais
1. Sistemas de gameplay não devem ler hardware diretamente; usam `InputRouter`.
2. `InputRouter` é a fachada agnóstica a dispositivo (teclado/mouse, gamepad e touch virtual).
3. Autoloads globais ficam restritos a quatro serviços: `GameManager`, `SceneManager`, `SettingsManager` e `InputRouter`.
4. Sistemas locais de cena permanecem filhos das suas respectivas cenas.
5. Dados de armas, bots e balanceamento usarão `Resource` customizados (Fase 02+).
6. Nenhuma lógica de gameplay dentro de scripts de UI.
7. Sem scripts monolíticos.
8. Cada fase deve passar por verificação funcional, integração, regressão e desempenho antes do avanço.

## Autoloads Oficiais
| Autoload | Script | Responsabilidade |
|---|---|---|
| `GameManager` | `res://scripts/core/game_manager.gd` | Estado global (`BOOT`, `MENU`, `LOADING`, `IN_MATCH`, `PAUSED`, `RESULTS`), `previous_state` e sinal `game_state_changed`. |
| `SceneManager` | `res://scripts/core/scene_manager.gd` | Transições centralizadas com validação de `PackedScene`, bloqueio de concorrência aguardando `process_frame`, restauração de estado em erro e sinais `started`/`finished`/`failed`. |
| `SettingsManager` | `res://scripts/core/settings_manager.gd` | Persistência em `user://blackout_settings.cfg`, validação de tipos finitos e `quality_preset` (`low`/`medium`/`high`), recuperação de corrupção, `reset_to_defaults()` e sinal `settings_changed`. |
| `InputRouter` | `res://scripts/input/input_router.gd` | Fachada unificada de ações/vetores, filtro de echo de teclado e drift de analógico, leitura dinâmica de gamepads conectados, `is_action_just_released()`, `get_action_strength()` e API virtual de touch. |

## Mapeamento InputMap Auditado (Godot 4.8)
Valores baseados nos enums oficiais `@GlobalScope.Key` e `@GlobalScope.JoyButton` / `JoyAxis` do Godot 4:

| Ação | Teclado / Mouse | Gamepad (SDL) | Observação |
|---|---|---|---|
| `move_forward` | `W` (`87`), `Up` (`4194320`) | Left Stick Y− (`axis 1`, `-1.0`) | Eixo adicionado na auditoria |
| `move_back` | `S` (`83`), `Down` (`4194322`) | Left Stick Y+ (`axis 1`, `1.0`) | Eixo adicionado na auditoria |
| `move_left` | `A` (`65`), `Left` (`4194319`) | Left Stick X− (`axis 0`, `-1.0`) | Eixo adicionado na auditoria |
| `move_right` | `D` (`68`), `Right` (`4194321`) | Left Stick X+ (`axis 0`, `1.0`) | Eixo adicionado na auditoria |
| `fire` | Mouse Left (`1`) | RT / R2 (`axis 5`, `1.0`) | Corrigido (era L3 `button 7`) |
| `aim` | Mouse Right (`2`) | LT / L2 (`axis 4`, `1.0`) | Corrigido (colidia com `pause` em `button 6`) |
| `reload` | `R` (`82`) | `X` (`button 2`) | Corrigido (era Back `button 4`) |
| `jump` | `Space` (`32`) | `A` (`button 0`) | OK |
| `crouch` | `C` (`67`) | `B` (`button 1`) | OK |
| `sprint` | `Shift` (`4194325`) | `L3` (`button 7`) | Separado de `slide` |
| `slide` | `Ctrl` (`4194326`) | `R3` (`button 8`) | Separado de `sprint` e `crouch` |
| `switch_weapon` | `Q` (`81`) | `Y` (`button 3`) | OK |
| `interact` | `E` (`69`) | `RB` / `R1` (`button 10`) | Separado de `reload` |
| `pause` | `Esc` (`4194305`) | `Start` (`button 6`) | Sem conflito com `aim` |

Nota: controles touch devem invocar `InputRouter.set_virtual_action()` e `InputRouter.submit_virtual_look()` sem criar lógica de gameplay paralela. Sensibilidade e inversão de eixo Y serão aplicadas pelo controlador de câmera na Fase 02.

## Escopo Atual
Somente Fase 01 (fundação técnica). Sem player controller, armas, combate, IA de bots ou mapa de produção.
