# PROJECT BLACKOUT — Arquitetura Base (Fases 01–04)

## Baseline Tecnológico
- **Engine:** Godot 4.8-stable
- **Linguagem:** GDScript tipado
- **Renderizador:** Mobile (renderer/rendering_method="mobile")
- **Física:** GodotPhysics3D, gravidade padrão de 9,8 m/s²
- **Plataformas-alvo:** PC (Windows) e Android
- **Entradas:** teclado/mouse, gamepad e touch virtual

## Separação Nativo vs. Protótipo Web
- O jogo principal reside em project.godot, scenes/, scripts/, resources/, assets/, shaders/ e tests/.
- src/, index.html, package.json, vite.config.ts e tsconfig.json pertencem apenas ao protótipo visual Web (React/Three.js).
- Nenhuma lógica de gameplay nativa depende de JavaScript, TypeScript ou React.

## Regras Arquiteturais
1. Sistemas de gameplay não leem hardware diretamente; usam InputRouter.
2. InputRouter é a fachada agnóstica a dispositivo e a única interface de ações para teclado/mouse, gamepad e touch.
3. Autoloads globais ficam restritos a GameManager, SceneManager, SettingsManager e InputRouter.
4. Sistemas locais permanecem filhos das cenas correspondentes.
5. Dados de armas, bots e balanceamento usam Resource customizados.
6. Nenhuma lógica de gameplay dentro de scripts de UI.
7. Responsabilidade única; sem scripts monolíticos.
8. Cada fase exige testes funcionais, integração, regressão e desempenho.

## Autoloads Oficiais
| Autoload | Responsabilidade |
|---|---|
| GameManager | Estado global da aplicação e partida. |
| SceneManager | Transições centralizadas e protegidas contra concorrência. |
| SettingsManager | Persistência e validação das configurações do usuário (inclui `touch_sensitivity`). |
| InputRouter | Ações, vetores, look delta, remapeamento radial suave do analógico direito, detecção de dispositivo e API virtual touch. |

## Fase 01 — Fundação
- Projeto nativo Godot 4.8-stable.
- Autoloads, InputMap, boot scene e SettingsManager.
- Relatórios: `docs/test_reports/PHASE_01_AUDIT.md` e `PHASE_01_RUNTIME_TESTS.md`.
- Resultado registrado: `95/95` aprovados em headless; GPU real, gamepad físico e Android permanecem pendentes.

## Fase 02 — FPS Controller

### Hierarquia do Player (atualizada na Fase 04)
~~~text
Player (CharacterBody3D)
├── CollisionShape3D (CapsuleShape3D)
├── CameraPivot (Node3D, CameraController)
│   └── Camera3D
│       └── ViewmodelRoot (Node3D, ViewmodelController)
│           ├── WeaponPivot (Node3D)
│           │   ├── WeaponModel (Node3D)
│           │   ├── MuzzleFlash (Node3D)
│           │   └── WeaponAnimation (AnimationPlayer)
│           ├── LeftHand (Node3D)
│           ├── RightHand (Node3D)
│           └── ViewmodelAnimation (AnimationPlayer)
├── MovementController (Node)
├── HealthComponent (Node)
├── DamageReceiver (Node)
├── WeaponController (Node)
└── CombatSystem (Node)
    ├── WeaponFireController (Node)
    ├── HitDetection (Node)
    ├── ImpactManager (Node)
    ├── HitFeedback (Node)
    └── CombatEvents (Node)
~~~

### Responsabilidades (Fase 02 + refinamentos)
- `PlayerController`: coordena corpo físico, componentes locais (`MovementController`, `CameraPivot`, `WeaponController`, `HealthComponent`, `CombatSystem`) e `reset_state()`. Bloqueia movimento quando morto.
- `MovementController`: aceleração/desaceleração no chão e no ar (`air_deceleration`), caminhada, corrida, salto em piso plano/inclinado (`peak_dy = 1.12 m`), gravidade e agachamento físico (`is_crouching` + `crouch_state_changed`).
- `CameraController`: yaw no corpo, pitch limitado no pivô, `mouse_sensitivity` e `touch_sensitivity` independentes, look rate por gamepad, inversão Y, drenagem de delta stale, `last_look_input` para sway e captura de mouse unificada com `GameManager.GameState`.
- `TouchControls`: overlay responsivo (`1280×720` escalado `0.65..1.35`), isolamento do joystick esquerdo por `_move_touch_index`, botões `FIRE`, `AIM`, `JUMP`, `CROUCH`, `RUN`, `RELOAD`, `SWAP` e limpeza em perda de foco/pausa.

### Valores iniciais de movimentação
| Parâmetro | Valor |
|---|---:|
| Caminhada | 5,2 m/s |
| Corrida | 8,0 m/s |
| Agachado | 2,8 m/s |
| Aceleração no chão | 24 m/s² |
| Desaceleração no chão | 30 m/s² |
| Aceleração no ar | 7 m/s² |
| Desaceleração no ar | 2 m/s² |
| Impulso de salto | 4,6 m/s |
| Altura cápsula em pé | 1,8 m |
| Altura cápsula agachado | 1,12 m |
| FOV inicial | 80° |
| Limite vertical da câmera | −85° a +85° |

Nota de deadzone: `project.godot` aplica `deadzone = 0.20` no InputMap (`move_*` > `MOVE_DEADZONE = 0.18`, logo efetivo `0.20` sem soma aditiva); `get_look_axis()` lê o eixo bruto com `LOOK_DEADZONE = 0.12` e remapeamento radial contínuo `[0..1]`.

## Fase 03 — Viewmodel e Sistema de Armamento
- `WeaponData` (`scripts/weapons/weapon_data.gd`): Resource orientado a dados (identidade, `model_scene` substituível, `damage_profile`, cadência, munição, tempos de recarga/equip/unequip, recuo visual, offsets de viewmodel/ADS/mãos e nomes de animações).
- `WeaponRuntimeState` (`scripts/weapons/weapon_runtime_state.gd`): estado mutável de munição por arma, isolado do Resource.
- `WeaponController` (`scripts/weapons/weapon_controller.gd`): máquina de estados (`HOLSTERED`, `EQUIPPING`, `IDLE`, `FIRING`, `RELOADING`, `SWITCHING`, `UNEQUIPPING`), bloqueio de transições inválidas e morte do dono, sinais e integração via `InputRouter`.
- `ViewmodelController` (`scripts/viewmodel/viewmodel_controller.gd`): apresentação 1P acoplada à `Camera3D`, luvas táticas provisórias (`LeftHand`/`RightHand`), `WeaponAnimation`/`ViewmodelAnimation`, muzzle flash provisório, breathing idle, bobbing, weapon sway, ADS blend e recuperação suavizada de recuo.
- Relatório: `docs/test_reports/PHASE_03_IMPLEMENTATION.md` (`59/59` aprovados em headless).

## Fase 04 — Combate, Hit Detection e Damage System
- **Camadas de colisão:** `1` = mundo/obstáculos, `2` = corpo do Player, `3` (bit `4`) = corpo de bots, `4` (bit `8`) = `HitboxArea` anatômicas (`head`, `torso`, `arms`, `legs`). Hitscan usa máscara `1 | 8 = 9`.
- **Pipeline unificado (compatível com bots da Fase 05):** `WeaponFireController` → `HitDetection` (`PhysicsRayQueryParameters3D` pré-alocado) → `DamageCalculator` (`DamageProfile` `.tres`) → `DamageReceiver` → `HealthComponent` → `ImpactManager` (pool fixo `<= 16`) / `HitFeedback` (hitmarker + WAV procedural placeholder) / `CombatEvents`.
- **Recursos de dano:** `resources/damage/rifle_damage_profile.tres` (`28/14`, `18→55 m`) e `resources/damage/pistol_damage_profile.tres` (`22/10`, `10→32 m`), ambos com multiplicadores `head=2.0`, `torso=1.0`, `arms=0.75`, `legs=0.75`.
- **Bot alvo de teste:** `scenes/combat/combat_dummy.tscn` com 6 `HitboxArea` e colapso visual provisório na morte.
- Relatório: `docs/test_reports/PHASE_04_IMPLEMENTATION.md` (`40/40` aprovados em headless; regressões `95/95`, `47/47`, `59/59`).

## Escopo não incluído até a Fase 04
IA de bots (Fase 05), modo TDM/SpawnManager definitivo, `slide`, assets finais 3D (`.glb`) / áudio final, multiplayer online e HUD definitivo.
