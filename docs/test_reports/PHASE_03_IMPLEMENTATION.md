# Relatório de Implementação e Validação — Fase 03 (Viewmodel e Sistema de Armamento)

**Data:** 2026-12-30  
**Repositório:** `https://github.com/Dantiano/Projeto-BlackOUT`  
**Branch / Commit remoto base confirmado:** `main` (`e50b0ba1b009ae9eb2b43add60159d56f16bf7a9`)  
**Engine executada:** `Godot Engine v4.8.stable.official.6b1d9928d`  

---

## 1. Sincronização e Auditoria Prévia (Riscos da Fase 02)

O HEAD remoto da branch `main` (`e50b0ba1b009ae9eb2b43add60159d56f16bf7a9`) já continha a auditoria e as correções validadas da Fase 02. Antes de construir a Fase 03, os riscos pontuais mapeados na revisão foram tratados cirurgicamente:

| Risco da Fase 02 | Arquivo | Solução aplicada |
|---|---|---|
| Segundo dedo no lado esquerdo roubando/limpando o joystick | `scripts/ui/touch_controls.gd` | Rastreamento explícito via `_move_touch_index`; apenas o dedo proprietário atualiza ou limpa o joystick. |
| Sensibilidade touch acoplada ao mouse | `scripts/core/settings_manager.gd`, `scripts/camera/camera_controller.gd` | Adicionado `touch_sensitivity` (`DEFAULT_TOUCH_SENSITIVITY = 0.16`, clamp `0.01..2.0`, persistido em `[input]`). |
| Deadzone duplicada / snap no analógico direito | `scripts/input/input_router.gd` | `get_look_axis()` agora remapeia radialmente de `[LOOK_DEADZONE..1.0]` para `[0.0..1.0]`. Documentado que `move_*` não soma deadzones (`max(0.20, 0.18) = 0.20`). |
| Captura de mouse desconectada da pausa global | `scripts/camera/camera_controller.gd` | Sincronizado com `GameManager.game_state_changed`; tecla `pause` alterna `IN_MATCH` ↔ `PAUSED`. |
| Janela de medição do ápice do salto curta (`10` frames) | `tests/phase_02_runner.gd` | Estendido para até `38` frames físicos (ápice medido em **`1.12 m`**, mantendo momento aéreo `mid=3.70 m/s`, `end=2.87 m/s`). |
| Botões touch ausentes para armamento | `scripts/ui/touch_controls.gd` | Adicionados botões `RELOAD` e `SWAP` ligados a `&"reload"` e `&"switch_weapon"` no `InputRouter`. |

**Riscos/decisões que permanecem abertos:**
- Botão touch `RUN` (`sprint`) permanece momentâneo (segurar), sem toggle/auto-sprint.
- Pulo diretamente do estado agachado continua bloqueado (`not is_crouching and _can_stand(body)`); avaliar na iteração de game feel/slide.
- `slide`, dano, hit detection, bots e HUD final ficam fora do escopo da Fase 03.

---

## 2. Arquivos Criados

- `scripts/weapons/weapon_data.gd` (`class_name WeaponData extends Resource`)
- `scripts/weapons/weapon_runtime_state.gd` (`class_name WeaponRuntimeState extends RefCounted`)
- `scripts/weapons/weapon_controller.gd` (`class_name WeaponController extends Node`)
- `scripts/viewmodel/viewmodel_controller.gd` (`class_name ViewmodelController extends Node3D`)
- `resources/weapons/rifle_data.tres`
- `resources/weapons/pistol_data.tres`
- `scenes/weapons/rifle_placeholder.tscn` *(placeholder modular substituível)*
- `scenes/weapons/pistol_placeholder.tscn` *(placeholder modular substituível)*
- `scenes/viewmodel/viewmodel.tscn`
- `assets/weapons/README.md`
- `assets/viewmodel/README.md`
- `tests/phase_03_runner.gd`
- `docs/test_reports/PHASE_03_IMPLEMENTATION.md` *(este arquivo)*

## 3. Arquivos Modificados

- `scripts/core/settings_manager.gd` (`touch_sensitivity`)
- `scripts/input/input_router.gd` (remapeamento radial suave em `get_look_axis()`)
- `scripts/camera/camera_controller.gd` (pausa unificada com `GameManager`, `touch_sensitivity`, `last_look_input`)
- `scripts/ui/touch_controls.gd` (`_move_touch_index` + botões `RELOAD` e `SWAP`)
- `scripts/player/player_controller.gd` (integração e `reset_state()` do `WeaponController`)
- `scenes/player/player.tscn` (`ViewmodelRoot` sob `Camera3D`, `WeaponController` com loadout tipado)
- `tests/phase_02_runner.gd` (medição real do ápice do salto + asserções dos novos fixes)
- `docs/architecture/ARCHITECTURE.md`
- `README.md`

Protótipo visual Web (`src/**`) **preservado intacto e isolado via `src/.gdignore`**.

---

## 4. Arquitetura Implementada

```text
Player (CharacterBody3D)
├── CollisionShape3D (CapsuleShape3D)
├── CameraPivot (Node3D, CameraController)
│   └── Camera3D
│       └── ViewmodelRoot (Node3D, ViewmodelController)
│           ├── WeaponPivot (Node3D)
│           │   ├── WeaponModel (Node3D)          # Instância substituível via WeaponData.model_scene
│           │   ├── MuzzleFlash (Node3D)          # Mesh + OmniLight3D provisórios
│           │   └── WeaponAnimation (AnimationPlayer)
│           ├── LeftHand (Node3D)                 # Luva tática + manga (placeholder)
│           ├── RightHand (Node3D)                # Luva tática + manga (placeholder)
│           └── ViewmodelAnimation (AnimationPlayer)
├── MovementController (Node)
└── WeaponController (Node)                       # Loadout: [rifle_data.tres, pistol_data.tres]
```

- **Orientado a dados (`WeaponData`):** rifle automático (`600 RPM`, `30/120`, `1.85 s` recarga) e pistola semiautomática (`360 RPM`, `12/48`, `1.25 s` recarga) como valores iniciais configuráveis (não balanceamento definitivo).
- **Estado de munição isolado (`WeaponRuntimeState`):** cada arma mantém munição própria sem mutar os `.tres`.
- **Máquina de estados (`WeaponController`):** `HOLSTERED`, `EQUIPPING`, `IDLE`, `FIRING`, `RELOADING`, `SWITCHING`, `UNEQUIPPING`, com bloqueio estrito de ações inválidas durante transições e sinais (`weapon_state_changed`, `weapon_equipped`, `weapon_fired`, `ammo_changed`, `reload_started`, `reload_finished`, `weapon_switch_started`).
- **Sem dano/hit detection improvisado:** reservado integralmente para a Fase 04.
- **Animações e feedback visual (`ViewmodelController`):** bibliotecas reais registradas em `WeaponAnimation` e `ViewmodelAnimation` (`idle`, `equip`, `unequip`, `fire`, `reload`), mais interpolação procedural com `delta` para breathing idle, bobbing (caminhada/corrida/agachado), weapon sway pelo movimento da câmera, blend ADS, muzzle flash temporizado e recuo visual com recuperação suavizada até zero.
- **Multiplataforma:** tudo roteado pelo `InputRouter` (`fire`, `aim`, `reload`, `switch_weapon`) para PC, gamepad e controles touch (`RELOAD`/`SWAP` adicionados).

---

## 5. Testes Executados (Godot 4.8-stable Real)

Comandos executados:
```bash
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --editor --quit --path .
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_01_runner.gd
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_02_runner.gd
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_03_runner.gd
```

| Verificação | Resultado | Exit |
|---|---|---:|
| Importação headless (`--editor --quit`) | **0 erros / 0 avisos** | `0` |
| Regressão Fase 01 (`phase_01_runner.gd`) | **`PASSED=95 \| FAILED=0 \| NOT_RUN=3`** | `0` |
| Regressão Fase 02 (`phase_02_runner.gd`) | **`PASSED=47 \| FAILED=0 \| NOT_RUN=3`** | `0` |
| Suíte Fase 03 (`phase_03_runner.gd`) | **`PASSED=59 \| FAILED=0 \| NOT_RUN=3`** | `0` |

### Destaques da Suíte Fase 03 (`59/59`)
- Carregamento do `ViewmodelRoot` como filho direto da `Camera3D`, com `LeftHand`, `RightHand`, `WeaponAnimation` e `ViewmodelAnimation`.
- Carregamento e validação de `rifle_data.tres` e `pistol_data.tres`, equipagem inicial do rifle (`30` projéteis) e instância do modelo provisório.
- Troca rifle ↔ pistola (`SWITCHING` → `EQUIPPING` → `IDLE`), bloqueio de troca/disparo/recarga durante transições e emissão de `weapon_switch_started`.
- Disparo semiautomático da pistola (1 tiro por acionamento, rejeita gatilho segurado) e automático do rifle (respeitando cadência de `600 RPM`).
- Consumo de munição, bloqueio com carregador vazio, recarga completa/bloqueios (cheio, reserva zero, duplicada, disparo durante recarga) e sinais `weapon_fired` / `reload_started` / `reload_finished`.
- Recuo visual (`recoil_pos_offset.z = 0.0678` após tiro) e retorno suave à origem, weapon sway, bobbing em caminhada, blend ADS, integração com `InputRouter`, congelamento em `GameState.PAUSED`, `holster_weapon()` e `player.reset_state()`.

---

## 6. Limitações e Testes NÃO Executados
- **GPU / Vulkan / Display server ausentes:** enquadramento visual real do viewmodel, ausência de clipping com paredes, brilho do muzzle flash e FPS em `F5`/`F6` não foram avaliados visualmente.
- **Gamepad físico ausente:** gatilhos RT/LT e botões Y/X não foram testados em controle real.
- **Android ausente:** exportação APK, ergonomia real dos botões `RELOAD`/`SWAP` e desempenho mobile não foram homologados.
- **Modelos provisórios:** rifle, pistola e luvas táticas são placeholders geométricos substituíveis — não assets finais.
- **Push direto ao GitHub:** container sem credenciais de escrita em `Dantiano/Projeto-BlackOUT`; sincronizar via painel **GitHub**.

---

## 7. Pendências para a Fase 04
1. Sincronizar estas alterações na branch `main` do GitHub.
2. Validar visualmente `scenes/player/player_test.tscn` (`F6`) em estação com GPU (enquadramento, clipping, ADS, recuo, muzzle flash e gamepad físico).
3. Homologar APK/controles touch (`RELOAD`, `SWAP`, joystick isolado) em aparelho Android físico.
4. Na **Fase 04** (somente após autorização): implementar raycast/hit detection, dano, hitmarkers, superfície de impacto, recoil de câmera sincronizado ao disparo, HUD de munição/mira e áudio de disparo/recarga.

**Parecer:** Fase 03 — **IMPLEMENTADA E VALIDADA COM RESSALVAS** (núcleo headless `59/59`; regressões Fase 01 `95/95` e Fase 02 `47/47`). **Fase 04 NÃO foi iniciada.**
