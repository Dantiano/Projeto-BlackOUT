# Relatório de Testes Nativos — Fase 01 (PROJECT BLACKOUT)

**Data:** 2026-12-30  
**Repositório:** `https://github.com/Dantiano/Projeto-BlackOUT`  
**Branch / Commit base sincronizado:** `main` (`a0f8356f471fe0e7c8bef1597b0a0adb9dbe6480`)  
**Engine executada:** `Godot Engine v4.8.stable.official.6b1d9928d`  

---

## 1. Ambiente Utilizado

- **Sistema operacional:** Debian GNU/Linux 12 (bookworm), kernel `4.19.0-gvisor`, `x86_64`
- **Executável Godot:** `/tmp/godot/Godot_v4.8-stable_linux.x86_64` (baixado do release oficial `godotengine/godot-builds` tag `4.8-stable`)
- **Versão exata (`--version`):** `4.8.stable.official.6b1d9928d`
- **GPU / Vulkan / Display server:** Indisponíveis (`/dev/dri/` e `/usr/share/vulkan/icd.d/` ausentes; sem `xvfb-run`)
- **Ferramentas Android / exportação:** `adb`, `java`, Android SDK/JDK e templates de exportação Godot ausentes
- **Gamepad físico:** Nenhum conectado

---

## 2. Comandos Executados

```bash
# 1. Versão da engine
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --version

# 2. Importação headless do projeto
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --editor --quit --path .

# 3. Execução da cena principal (boot.tscn)
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --quit --path .

# 4. Suíte automatizada de testes nativos da Fase 01
/tmp/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/phase_01_runner.gd
```

---

## 3. Problemas Encontrados Durante a Execução Real

1. **Importação acidental do protótipo Web pelo Godot (`node_modules/`):**
   - Na primeira importação (`--headless --editor --quit`), o Godot escaneou `node_modules/` e importou `res://node_modules/three/examples/fonts/ttf/kenpixel.ttf`, gerando `node_modules/three/examples/fonts/ttf/kenpixel.ttf.import`.
   - **Correção aplicada:** adicionado `src/.gdignore`, `.gdignore` em `node_modules/` e `dist/` localmente, `.gitignore` na raiz e removido o `.import` gerado. Na reimportação seguinte, nenhum asset de `node_modules/` ou `src/` foi escaneado.
2. **Comportamento real de `ConfigFile.parse()` no Godot 4.8:**
   - Na primeira execução da suíte, a string `"<<<NOT VALID INI{{{{[[["` (sem `[seção]` nem `=`) retornou `OK` no `ConfigFile` do Godot 4.8 (linhas ignoradas), causando 1 falha esperada no teste de corrupção.
   - Com sintaxe INI realmente malformada (`"[audio]\nmaster_volume = [unclosed\n"`), `ConfigFile.load()` retornou erro não-OK e `SettingsManager` restaurou corretamente os padrões (`95/95 PASSED`).
3. **Observação sobre `--check-only` standalone:**
   - `godot --check-only --script res://scripts/core/scene_manager.gd` acusa `Identifier not found: GameManager` porque o flag isolado não carrega Autoloads. Na execução completa do projeto (importação, `boot.tscn` e `tests/phase_01_runner.gd`), todos os 4 Autoloads compilam e operam sem erros.
4. **Viewport em modo `--headless`:**
   - O driver dummy headless reportou `Viewport: (1280.0, 1280.0)` e `Video adapter:` vazio por ausência de janela gráfica/GPU real. O método de renderização reportado por `RenderingServer.get_current_rendering_method()` foi **`mobile`**.

---

## 4. Saída Real da Cena Principal (`boot.tscn`)

```text
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
======================================
 PROJECT BLACKOUT — FOUNDATION CHECK
 Godot: 4.8-stable (official)
 OS: Linux | Viewport: (1280.0, 1280.0)
 Rendering method: mobile
 Video adapter: 
 Autoloads ready: true
 GameState: BOOT
 Active input device: keyboard_mouse
 Missing InputMap actions: []
 Settings loaded: { "master_volume": 1.0, "mouse_sensitivity": 0.12, "gamepad_sensitivity": 2.0, "invert_y_axis": false, "quality_preset": "medium" }
======================================
```

---

## 5. Matriz de Testes Executados (`tests/phase_01_runner.gd`)

Resumo final real: **`PASSED=95 | FAILED=0 | NOT_RUN=3`** (exit code `0`).

| Sistema | Teste | Resultado |
|---|---|---|
| GameManager | Inicialização em `BOOT`, transições, `game_state_changed`, `previous_state`, `is_in_match()`, `get_state_name()`, no-op em estado idêntico | **APROVADO** |
| SceneManager | Rejeição de caminho vazio e inexistente, restauração de `previous_state` em erro, transição para `boot.tscn`, bloqueio de concorrência, sinais `started`/`finished`/`failed` | **APROVADO** |
| SettingsManager | Valores padrão, salvamento/recarga, persistência, clamp de limites, allowlist de `quality_preset`, recuperação de tipos inválidos e `.cfg` corrompido, `ERR_FILE_NOT_FOUND`, `reset_to_defaults()`, sinal `settings_changed` | **APROVADO** |
| InputRouter | 14 ações presentes, `set_virtual_action()` (press/release/strength), normalização diagonal e `MOVE_DEADZONE`, `submit_virtual_look()`/`consume_look_delta()`, troca de dispositivo, rejeição de drift `< LOOK_DEADZONE`, filtro de `echo` de teclado, `InputEventMouseMotion`, `release_all_virtual_actions()` incluindo `&"pause"` | **APROVADO** (virtual/eventos sintéticos) |
| Boot Scene | Carregamento de `boot.tscn`, presença de `WorldEnvironment`, `DirectionalLight3D`, `Camera3D` ativa, `Floor`, `CanvasLayer/Status` populado dinamicamente, `RenderingServer.get_current_rendering_method() == "mobile"` | **APROVADO** (headless) |
| InputMap | 14 ações registradas, zero conflitos de tecla/mouse/botão/eixo, Left Stick (`axis 0/1`), `fire` (`RT/axis 5`), `aim` (`LT/axis 4`), `pause` (`Start/button 6`), separação `sprint` (`Shift`/`L3`) vs `slide` (`Ctrl`/`R3`) | **APROVADO** |

### Testes NÃO executados (sem simulação)
1. **Gamepad físico conectado:** nenhum controle físico disponível no container.
2. **Renderização GPU real / screenshots / medição de FPS:** container sem Vulkan/GPU e sem display server (`xvfb-run`).
3. **Exportação Windows / Android (APK) e execução em aparelho Android físico:** SDK, JDK, templates de exportação e hardware Android indisponíveis.

---

## 6. Evidências Visuais
Screenshots nativos do Godot **não puderam ser capturados** neste container por ausência de servidor gráfico e GPU Vulkan. A execução visual da janela (`F5`) e captura de tela devem ser feitas em uma estação local com GPU ou software Vulkan.

---

## 7. Pendências para Fechamento Total e Android
1. Abrir `project.godot` em estação local com GPU (`F5`) para confirmar visualmente o piso, iluminação, `Camera3D`, FPS real e GPU (`RenderingServer.get_video_adapter_name()`).
2. Testar com um gamepad físico conectado (analógicos, RT/LT, botões e ausência de drift).
3. Sincronizar estas alterações (incluindo `tests/phase_01_runner.gd`, `src/.gdignore`, `.gitignore` e relatórios) na branch `main` do GitHub.
4. Para homologação Android: instalar export templates do Godot 4.8, Android SDK/JDK, gerar APK de teste e executar em dispositivo Android físico.
