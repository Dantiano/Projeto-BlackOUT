# Relatório de Auditoria — Fase 01 (PROJECT BLACKOUT)

**Data:** 2026-12-30  
**Repositório oficial:** `https://github.com/Dantiano/Projeto-BlackOUT`  
**Branch / Commit base sincronizado:** `main` (`a0f8356f471fe0e7c8bef1597b0a0adb9dbe6480`)  
**Engine validada:** `Godot Engine v4.8.stable.official.6b1d9928d`  
**Relatório detalhado de runtime:** `docs/test_reports/PHASE_01_RUNTIME_TESTS.md`  

---

## 1. Estado Inicial e Sincronização

Os arquivos nativos do workspace foram comparados com o commit `a0f8356f471fe0e7c8bef1597b0a0adb9dbe6480` na branch `main` (`MATCH: True` em `project.godot`, `scenes/boot/boot.tscn`, todos os 5 scripts `.gd`, `ARCHITECTURE.md` e `README.md`). As atualizações documentais do commit remoto (`PHASE_01_AUDIT.md` e `PHASE_01_CHECKLIST.md`) foram sincronizadas antes dos testes.

---

## 2. Problemas Encontrados e Corrigidos (Acumulado)

### Na auditoria estática anterior (já no commit `a0f8356f`)
- Conflitos de `InputMap`: `sprint` vs `slide`, `aim` vs `pause`, índices de gamepad (`fire`, `aim`, `reload`, `interact`), ausência dos eixos Left Stick em `move_*`.
- Ausência de `Camera3D` e material de piso em `scenes/boot/boot.tscn`.
- Condição de corrida em `SceneManager.change_scene()` (agora aguarda `process_frame`, valida `PackedScene` e restaura `previous_state` em falha).
- Validação de tipos/finitude/preset e recuperação de corrupção em `SettingsManager`.
- Filtro contra `echo`/drift, `&"pause"` em `release_all_virtual_actions()` e leitura dinâmica de joypad em `InputRouter`.
- Expansão do diagnóstico em `scripts/boot/foundation_demo.gd` e separação documental entre projeto nativo e protótipo visual Web.

### Na execução nativa com Godot 4.8-stable (esta rodada)
1. **Godot escaneava `node_modules/`:** durante `--headless --editor --quit`, a engine importou `kenpixel.ttf` de dentro de `node_modules/three/`.
   - **Correção:** adicionado `src/.gdignore`, `.gdignore` em `node_modules/`/`dist/` localmente, `.gitignore` na raiz e removido `node_modules/three/examples/fonts/ttf/kenpixel.ttf.import`. Reimportação confirmada limpa.
2. **Suíte nativa de testes automatizados criada:** adicionado `tests/phase_01_runner.gd` (sem dependências externas), executável via `godot --headless --path . --script res://tests/phase_01_runner.gd`.
3. **Ajuste no teste de corrupção de `ConfigFile`:** `ConfigFile.parse()` no Godot 4.8 aceita linhas soltas sem `[seção]` nem `=` retornando `OK`; atualizado para testar sintaxe INI realmente inválida (`"[audio]\nmaster_volume = [unclosed\n"`), confirmando retorno de erro não-OK e fallback aos padrões.

---

## 3. Testes Executados no Godot 4.8-stable (Resultados Reais)

| Etapa | Resultado |
|---|---|
| `Godot_v4.8-stable_linux.x86_64 --version` | `4.8.stable.official.6b1d9928d` |
| Importação `--headless --editor --quit --path .` | **OK** (exit code `0`, sem scan de `src/`/`node_modules/` após `.gdignore`) |
| Execução `--headless --quit --path .` (`boot.tscn`) | **OK** (`Rendering method: mobile`, `Autoloads ready: true`, `Missing InputMap actions: []`) |
| Suíte `tests/phase_01_runner.gd` | **`PASSED=95 | FAILED=0 | NOT_RUN=3`** (exit code `0`) |
| Protótipo visual Web (`vite build` + `tsc --noEmit`) | **OK** (preservado separadamente) |

Não executados (sem simulação):
- Renderização GPU real / captura de screenshot / medição real de FPS;
- Teste com gamepad físico conectado;
- Exportação Windows / Android (APK) e validação em aparelho Android físico;
- Push automático para o GitHub (container sem credenciais de escrita).

---

## 4. Arquivos Adicionados / Modificados Nesta Rodada
- `tests/phase_01_runner.gd` (adicionado)
- `src/.gdignore` (adicionado)
- `.gitignore` (adicionado)
- `docs/test_reports/PHASE_01_RUNTIME_TESTS.md` (adicionado)
- `docs/test_reports/PHASE_01_AUDIT.md` (atualizado)
- `docs/architecture/PHASE_01_CHECKLIST.md` (atualizado)
- `README.md` (atualizado)

---

## 5. Parecer Final sobre a Fase 01

- **Núcleo Nativo (Godot 4.8-stable, headless):** **APROVADA COM RESSALVAS**  
  A importação, os 4 Autoloads, o `InputMap`, a cena `boot.tscn` (`rendering_method = mobile`) e todos os 95 testes automatizados passaram no executável oficial `4.8.stable.official.6b1d9928d`. As ressalvas não críticas são: confirmação visual com GPU/janela real (`F5`), teste de gamepad físico e sincronização remota na branch `main`.
- **Homologação Android:** **PENDENTE / NÃO VALIDADA**  
  Exportação de APK e execução em dispositivo Android físico não puderam ser realizadas neste ambiente.

A **Fase 02 não foi iniciada**. Aguarda-se autorização expressa após sincronização no GitHub e verificação visual local (`F5`).
