# PROJECT BLACKOUT

FPS 3D arcade multiplataforma em desenvolvimento com **Godot 4.8-stable** e GDScript tipado.

> **Separação obrigatória de arquiteturas:** o projeto nativo Godot é a implementação principal. O protótipo Web em React/Three.js é apenas referência visual e não executa gameplay nativo.

## Projeto Nativo
- Engine: Godot 4.8-stable
- Renderer: Mobile
- Plataformas-alvo: PC (Windows) e Android
- Linguagem: GDScript tipado
- Cena principal: scenes/boot/boot.tscn

### Fase 01 — Fundação (APROVADA COM RESSALVAS)
Autoloads, InputMap, configurações persistentes, cena de boot e testes automatizados. Resultado validado em Godot 4.8-stable headless: **95 aprovados / 0 falhas / 3 não executados**. GPU real, gamepad físico e exportação/execução Android continuam pendentes.

### Fase 02 — FPS Controller (APROVADA COM RESSALVAS)
- `PlayerController`: coordenação do `CharacterBody3D`, componentes locais e `reset_state()`.
- `MovementController`: aceleração, desaceleração no solo e no ar (`air_deceleration`), caminhada, corrida, salto (ápice real medido: `1.12 m`), gravidade, agachamento com ajuste físico da cápsula, bloqueio de levantar/correr sob teto baixo e ShapeCast/query pré-alocados.
- `CameraController`: yaw/pitch (−85° a +85°), `mouse_sensitivity` e `touch_sensitivity` independentes, gamepad com remapeamento radial, inversão Y, captura de mouse sincronizada com `GameManager.GameState` e `reset_look()`.
- `TouchControls`: joystick virtual responsivo isolado por `_move_touch_index`, look por arrasto e botões `FIRE`, `AIM`, `JUMP`, `CROUCH`, `RUN`, `RELOAD`, `SWAP` ligados ao `InputRouter`.
- Arena de teste: `scenes/player/player_test.tscn` (`LowCeiling` de `1.35 m` e `Ramp` de `20°`).
- Testes: `tests/phase_02_runner.gd` (**47 aprovados / 0 falhas / 3 não executados** em Godot 4.8-stable headless).

### Fase 03 — Viewmodel e Sistema de Armamento (IMPLEMENTADA COM RESSALVAS)
- `WeaponData` & `WeaponRuntimeState`: arquitetura orientada a dados em `resources/weapons/` (`rifle_data.tres` automático e `pistol_data.tres` semiautomático) com munição independente por arma e vínculo com `DamageProfile`.
- `WeaponController`: máquina de estados (`HOLSTERED`, `EQUIPPING`, `IDLE`, `FIRING`, `RELOADING`, `SWITCHING`, `UNEQUIPPING`), cadência, recarga, troca protegida, bloqueio em morte e sinais.
- `ViewmodelController`: `ViewmodelRoot` filho de `Camera3D`, luvas táticas provisórias (`LeftHand`/`RightHand`), modelos provisórios substituíveis (`scenes/weapons/`), `AnimationPlayer` clips, muzzle flash, sway, bobbing, ADS e recuo visual suavizado.
- Testes: `tests/phase_03_runner.gd` (**59 aprovados / 0 falhas / 3 não executados** em Godot 4.8-stable headless).

### Fase 04 — Combate, Hit Detection e Damage System (IMPLEMENTADA COM RESSALVAS)
- `CombatSystem`: `WeaponFireController`, `HitDetection` (raycast pré-alocado, máscara mundo + hitboxes anatômicas), `DamageCalculator`, `ImpactManager` (pool fixo `<= 16`), `HitFeedback` (hitmarker + WAV procedural placeholder) e `CombatEvents`.
- `HealthComponent`, `DamageReceiver` e `HitboxArea` (`head 2.0x`, `torso 1.0x`, `arms 0.75x`, `legs 0.75x`) reutilizáveis por jogadores e bots futuros.
- Recursos de dano configuráveis em `resources/damage/` (`rifle_damage_profile.tres` e `pistol_damage_profile.tres`).
- Arena de teste atualizada com `CombatDummy`, `CoverWall` (concreto), `MetalPlate` (metal) e `ReticleOverlay` provisório.
- Testes: `tests/phase_04_runner.gd` (**40 aprovados / 0 falhas / 3 não executados** em Godot 4.8-stable headless).

### Blockout de cenário — LOG-01 (EM VALIDAÇÃO)
- Cena independente: `scenes/maps/logistics_blockout.tscn`.
- Planta e critérios de teste: `docs/art_direction/LOGISTICS_BLOCKOUT_PLAN.md`.
- Protocolo de homologação funcional: `docs/testing/LOG01_HOMOLOGATION_PROTOCOL.md`.
- Direção de arte: `docs/art_direction/SCENARIO_ART_DIRECTION.md`.
- O blockout instancia o Player e o CombatDummy existentes; não substitui a arena de testes nem a cena principal.
- Para executar: abra `scenes/maps/logistics_blockout.tscn` no editor e use **F6**. A cena principal de boot permanece inalterada.
- **Estado de validação:** arquivos publicados; execução no editor/GPU real ainda precisa ser realizada.

Para executar a arena original do jogador, abra `scenes/player/player_test.tscn` no editor e use **F6**.

Para executar os testes:

~~~bash
godot --headless --editor --quit --path .
godot --headless --path . --script res://tests/phase_01_runner.gd
godot --headless --path . --script res://tests/phase_02_runner.gd
godot --headless --path . --script res://tests/phase_03_runner.gd
godot --headless --path . --script res://tests/phase_04_runner.gd
~~~

> **Nota sobre o protótipo Web:** o diretório `src/` contém `src/.gdignore` para impedir o scan pelo Godot. Caso `node_modules/` ou `dist/` existam localmente no mesmo workspace, mantenha arquivos `.gdignore` locais nesses diretórios antes de rodar `--editor` (já ignorados pelo `.gitignore`).

Os testes automatizados não substituem validação visual com GPU real, gamepad físico, medição de FPS ou teste em dispositivo Android.

## Protótipo Visual Web
Arquivos `src/**`, `index.html`, `package.json`, `vite.config.ts` e `tsconfig.json` são exclusivamente do protótipo React/TypeScript/Three.js. Não misture essa arquitetura com a implementação Godot.

## Governança de aprovação
- Toda entrega que dependa do Godot segue a política obrigatória de aprovação: `docs/testing/PROJECT_APPROVAL_POLICY.md`.
- Implementação, auditoria estática e testes automatizados não equivalem à aprovação final.
- Uma fase dependente permanece bloqueada até a decisão explícita do responsável pelo projeto.

## Documentação
- Arquitetura: `docs/architecture/ARCHITECTURE.md`
- Direção de arte de cenários: `docs/art_direction/SCENARIO_ART_DIRECTION.md`
- Planta e blockout LOG-01: `docs/art_direction/LOGISTICS_BLOCKOUT_PLAN.md`
- Auditoria Fase 01: `docs/test_reports/PHASE_01_AUDIT.md`
- Testes runtime Fase 01: `docs/test_reports/PHASE_01_RUNTIME_TESTS.md`
- Implementação Fase 02: `docs/test_reports/PHASE_02_IMPLEMENTATION.md`
- Auditoria e Homologação Fase 02: `docs/test_reports/PHASE_02_AUDIT.md`
- Implementação e Validação Fase 03: `docs/test_reports/PHASE_03_IMPLEMENTATION.md`
- Implementação e Validação Fase 04: `docs/test_reports/PHASE_04_IMPLEMENTATION.md`
