# Relatório de Auditoria — Fase 01 (PROJECT BLACKOUT)

**Data:** 2026-12-30  
**Repositório oficial:** `https://github.com/Dantiano/Projeto-BlackOUT`  
**Branch auditada:** `main` (commit base inspecionado: `bae72072`)  
**Engine alvo:** Godot 4.8-stable (GDScript tipado, renderizador `Mobile`)  

---

## 1. Estado Inicial

A inspeção via GitHub API confirmou que a branch `main` contém tanto a fundação nativa Godot 4.8 quanto os arquivos do protótipo visual Web (React/TypeScript/Vite/Three.js) no mesmo diretório raiz:

- **Nativo Godot 4.8:** `project.godot`, `scenes/boot/boot.tscn`, `scripts/boot/foundation_demo.gd`, `scripts/core/game_manager.gd`, `scripts/core/scene_manager.gd`, `scripts/core/settings_manager.gd`, `scripts/input/input_router.gd`, `docs/architecture/*` e diretórios com `.gitkeep` (`assets/`, `resources/`, `shaders/`, `tests/`, `exports/`).
- **Protótipo visual Web:** `index.html`, `package.json`, `tsconfig.json`, `vite.config.ts`, `metadata.json`, `src/**`.
- **Duplicação menor:** `PROJECT_BLACKOUT/README.md` continha cópia idêntica do `README.md` raiz (preservado para não alterar histórico de importação sem necessidade).

### Classificação Inicial dos Componentes Nativos

#### Aprovado (estaticamente)
- `project.godot` com `config_version=5`, `config/features=PackedStringArray("4.8", "Mobile")`, `renderer/rendering_method="mobile"` e `renderer/rendering_method.web="gl_compatibility"`.
- Separação arquitetural de responsabilidades entre os 4 Autoloads (`GameManager`, `SceneManager`, `SettingsManager`, `InputRouter`).
- `scripts/core/game_manager.gd` tipado, enxuto e com sinal `game_state_changed`.
- Escopo Fase 01 respeitado (sem movimentação FPS, armas, bots ou mapa de produção).

#### Necessita correção (encontrado na auditoria)
1. **Conflito crítico no InputMap (`sprint` vs `slide`)** em `project.godot`: ambos mapeados para `KEY_SHIFT` (`4194325`) e `JoypadButton` `8` (`R3`).
2. **Conflito crítico e índices errados de Gamepad** em `project.godot`:
   - `fire` usava `JoypadButton 7` (`L3`) em vez de gatilho `RT` (`JoypadMotion axis 5`).
   - `aim` usava `JoypadButton 6` (`Start`), colidindo diretamente com `pause` (`button 6`), em vez de gatilho `LT` (`JoypadMotion axis 4`).
   - `reload` usava `JoypadButton 4` (`Back/Select`) em vez de `X` (`button 2`).
   - `interact` usava `JoypadButton 2` (`X`), que colidia com o botão padrão de recarga.
   - `move_forward/back/left/right` **não possuíam** eixos do analógico esquerdo (`JoypadMotion axis 0/1`).
3. **Ausência de `Camera3D` em `scenes/boot/boot.tscn`**: a cena diagnóstica possuía `Floor` e `DirectionalLight3D`, mas nenhuma câmera para renderizar o espaço 3D.
4. **Condição de corrida em `scripts/core/scene_manager.gd`**: `change_scene_to_file()` é adiado até o fim do frame; `_transition_in_progress = false` e `scene_change_finished.emit()` ocorriam antes da troca real. Além disso, em caso de erro, `GameManager` ficava preso em `LOADING`.
5. **Validação incompleta em `scripts/core/settings_manager.gd`**: `quality_preset` não era validado contra lista permitida; valores não numéricos em `.cfg` convertiam silenciosamente para `0.0` via `float()`; não havia distinção entre arquivo ausente (`ERR_FILE_NOT_FOUND`) e erro de parse; não havia `reset_to_defaults()` nem sinal `settings_changed`.
6. **Falhas em `scripts/input/input_router.gd`**: `release_all_virtual_actions()` omitia `&"pause"`; `InputEventJoypadMotion` alternava `active_device` para `"gamepad"` mesmo com ruído/drift abaixo da deadzone; `InputEventKey` processava eventos `echo`; `get_look_axis()` fixava joypad `0`.
7. **Diagnóstico incompleto em `scripts/boot/foundation_demo.gd`**: não registrava `RenderingServer.get_current_rendering_method()`, SO, status de inicialização dos Autoloads, ações ausentes do InputMap nem resumo do `SettingsManager`.
8. **Documentação de separação ausente**: `README.md` não diferenciava o projeto nativo Godot 4.8 do protótipo visual Web em `src/`.

#### Não implementado (fora do escopo da Fase 01 ou pendente de infra local)
- Presets de exportação Windows e Android (`exports/windows`, `exports/android`) — dependentes de templates/SDK/JDK locais.
- Testes automatizados GDScript (GUT/scene harness em `tests/`).
- Movimentação FPS, armas, combate, IA de bots, mapa de produção e HUD touch final (reservados para Fase 02+).

---

## 2. Problemas Encontrados e 3. Correções Realizadas

| ID | Arquivo | Problema | Correção aplicada |
|---|---|---|---|
| C1 | `project.godot` | `sprint` e `slide` compartilhavam `Shift` e `button 8`. | `sprint` mantido em `Shift` (`4194325`) + `L3` (`7`); `slide` movido para `Ctrl` (`4194326`) + `R3` (`8`). |
| C2 | `project.godot` | `aim` colidia com `pause` (`button 6`); `fire`/`reload`/`interact` com índices errados; sem analógico esquerdo. | `fire` → `RT (axis 5)`, `aim` → `LT (axis 4)`, `reload` → `X (button 2)`, `interact` → `RB (button 10)`, `pause` → `Start (button 6)`, eixos `axis 0/1` adicionados em `move_*`. |
| C3 | `project.godot` | Sem `stretch/aspect="expand"` e seção vazia `[application/run]`. | Adicionado `window/stretch/aspect="expand"` e removida seção redundante. |
| C4 | `scenes/boot/boot.tscn` | Sem `Camera3D` e sem material explícito no piso. | Adicionados `Camera3D` (`current = true`, `fov = 72.0`) e `StandardMaterial3D_floor`; `load_steps` atualizado para `5`. |
| C5 | `scripts/boot/foundation_demo.gd` | Saída diagnóstica incompleta. | Passou a verificar/exibir versão Godot, método de renderização ativo, GPU, SO, Autoloads, InputMap ausente e resumo de configurações. |
| C6 | `scripts/core/game_manager.gd` | Sem rastreamento de estado anterior. | Adicionados `previous_state` e `get_state_name()`. |
| C7 | `scripts/core/scene_manager.gd` | Race condition no lock de transição e estado preso em `LOADING` em erro. | Validação de `PackedScene`, restauração de `previous_state` em falha, sinal `scene_change_failed`, `is_transitioning()` e `await tree.process_frame`. |
| C8 | `scripts/core/settings_manager.gd` | Falta de validação de `quality_preset`, fallback fraco em `.cfg` inválido e sem sinal. | Allowlist `["low", "medium", "high"]`, helpers `_read_finite_float`/`_read_bool`/`_read_quality_preset`, tratamento de `ERR_FILE_NOT_FOUND`, `reset_to_defaults()`, `get_settings_summary()`, retorno `bool` em `save_settings()` e sinal `settings_changed`. |
| C9 | `scripts/input/input_router.gd` | Drift de gamepad trocando dispositivo, key echo, `&"pause"` ausente no release e joypad fixo `0`. | Filtro de `echo` e `absf(axis_value) > LOOK_DEADZONE`, `TRACKED_ACTIONS` com `&"pause"`, lookup dinâmico via `Input.get_connected_joypads()`, mais `is_action_just_released()`, `get_action_strength()` e `get_missing_input_actions()`. |
| C10 | `README.md`, `docs/*` e `src/*` | Risco de confusão entre protótipo Web e projeto nativo. | Documentação atualizada e interface Web explicitamente rotulada como **Protótipo Visual Web (Referência)**. |

---

## 4. Arquivos Modificados / Adicionados

**Nativos (Godot 4.8):**
- `project.godot`
- `scenes/boot/boot.tscn`
- `scripts/boot/foundation_demo.gd`
- `scripts/core/game_manager.gd`
- `scripts/core/scene_manager.gd`
- `scripts/core/settings_manager.gd`
- `scripts/input/input_router.gd`

**Documentação:**
- `README.md`
- `docs/architecture/ARCHITECTURE.md`
- `docs/architecture/PHASE_01_CHECKLIST.md`
- `docs/test_reports/PHASE_01_AUDIT.md` (adicionado)

**Protótipo Visual Web (apenas rotulagem de separação e build preservado):**
- `src/App.tsx`
- `src/core/checklist.ts`
- `src/components/ControlDock.tsx`

---

## 5. Testes Executados e 6. Resultados

Executados **neste ambiente** (Linux, Node 22, Python 3):
- **Inspeção remota da API do GitHub:** `HTTP 200`, repositório público `Dantiano/Projeto-BlackOUT`, branch `main`, 4 commits inspecionados (`bae72072` mais recente).
- **Validação estática dos arquivos nativos Godot (Python):** estrutura de seções INI, referências de `autoload` e `main_scene`, contagem `load_steps` em `.tscn`, unicidade de bindings de teclado/mouse/gamepad no `InputMap`, e consistência de ações em `InputRouter.TRACKED_ACTIONS`. (Resultado registrado no final da execução local.)
- **Validação do protótipo visual Web:** `npm run build` (`vite build`) e `tsc --noEmit` para garantir que a referência Web permanece funcional sem quebrar.

**NÃO executados (NÃO simulados):**
- Importação do projeto no editor Godot 4.8-stable;
- Parse/compilação nativa GDScript pelo parser do Godot;
- Execução da cena `scenes/boot/boot.tscn` na engine;
- Medição real de FPS e confirmação runtime do renderizador `mobile`;
- Testes com gamepad físico conectado;
- Exportação Windows / Android (APK) e teste em dispositivo Android físico;
- Push automático para o GitHub (sem credenciais de escrita no container).

---

## 7. Limitações do Ambiente

1. Executável `godot` / `godot4` não instalado no container.
2. Android SDK, JDK, templates de exportação e dispositivo físico Android indisponíveis.
3. Sem token SSH/HTTPS com permissão de escrita para executar `git push` diretamente em `Dantiano/Projeto-BlackOUT`.

---

## 8. Pendências para Aprovação da Fase 01

1. **Concluído após a auditoria:** correções da auditoria sincronizadas na branch `main` pelo commit `944aa16100754f7440703b85e5f7585beeccb7a9`; documentação reconciliada posteriormente. HEAD remoto atual: `6d42f27647f576ea063e40b0da988ac5b3824278`.
2. Abrir o `project.godot` da raiz do repositório localmente no **Godot 4.8-stable** e verificar ausência de erros/avisos de parse.
3. Executar `F5` (`scenes/boot/boot.tscn`) e registrar no relatório: versão exata, `RenderingServer.get_current_rendering_method()`, GPU, FPS real e screenshot do console/tela.
4. Testar entradas reais (teclado, mouse, gamepad físico e chamadas `set_virtual_action()`) e persistência de `user://blackout_settings.cfg` após reiniciar.
5. (Para homologação Android) Configurar SDK/JDK/export templates e testar APK em aparelho físico.

---

## 9. Parecer Final sobre a Fase 01

**Classificação: REPROVADO (para homologação imediata — pendente de execução nativa em Godot 4.8-stable)**

Justificativa objetiva conforme os critérios de aprovação da Seção 10:
- Os **defeitos de código e conflitos de InputMap** encontrados na auditoria estática foram corrigidos.
- As alterações e a documentação estão **sincronizadas na branch `main`**, com correções introduzidas em `944aa16100754f7440703b85e5f7585beeccb7a9` e HEAD remoto atual `6d42f27647f576ea063e40b0da988ac5b3824278`.
- Entretanto, **importação real, execução da cena principal, validação dos Autoloads em runtime e testes nativos de entrada/persistência no Godot 4.8-stable não puderam ser executados** neste ambiente.
- Seguindo a regra *"não confunda ausência de testes com aprovação"*, a Fase 01 **não deve ser encerrada** nem a Fase 02 iniciada antes da validação nativa no Godot 4.8-stable.
