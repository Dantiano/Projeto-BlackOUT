# Fase 01 — Checklist de Aceite (Godot 4.8-stable)

> Legenda: `[x]` comprovado em execução real · `[ ]` pendente de execução em estação local / hardware / GitHub.

## Validação Nativa Executada (`4.8.stable.official.6b1d9928d`, headless)
- [x] Estrutura e arquivos sincronizados com `main` (`a0f8356f471fe0e7c8bef1597b0a0adb9dbe6480`).
- [x] Importar `project.godot` no Godot 4.8-stable (`--headless --editor --quit`) sem erros de parse ou importação.
- [x] Isolar protótipo Web da importação Godot (`src/.gdignore`, `.gitignore`).
- [x] Executar `scenes/boot/boot.tscn` (`--headless --quit`) sem erros.
- [x] Confirmar inicialização dos 4 Autoloads (`GameManager`, `SceneManager`, `SettingsManager`, `InputRouter`).
- [x] Confirmar que `RenderingServer.get_current_rendering_method()` retorna `mobile`.
- [x] Confirmar `InputMap` sem conflitos (`sprint` vs `slide`, `aim` vs `pause`, `fire`/`reload`/`interact`, eixos Left Stick).
- [x] Passar nos 95 testes automatizados de `tests/phase_01_runner.gd` (incluindo API virtual touch, deadzone, filtro de echo/drift, transições do `SceneManager` e persistência/recuperação do `SettingsManager`).
- [x] Manter protótipo visual Web (React/Three.js) preservado e claramente separado do projeto nativo.

## Pendências de Estação Local / Hardware / GitHub
- [ ] Executar `F5` em estação local com GPU e registrar screenshot, nome do adaptador GPU e FPS real.
- [ ] Confirmar funcionamento de gamepad físico conectado (analógicos, RT/LT e botões).
- [ ] Configurar template de exportação Windows e produzir build de teste.
- [ ] Configurar Android SDK/JDK/export templates e gerar APK de teste.
- [ ] Executar e validar em dispositivo Android físico.
- [ ] Sincronizar e confirmar commit das novas alterações (`tests/phase_01_runner.gd`, `src/.gdignore`, `.gitignore` e relatórios) na branch `main` de `https://github.com/Dantiano/Projeto-BlackOUT`.
