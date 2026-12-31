# Fase 01 — Checklist de Aceite (Godot 4.8-stable)

> Legenda: `[x]` comprovado no ambiente atual · `[ ]` pendente de execução real em Godot 4.8 / hardware / GitHub.
> Nenhuma validação nativa deve ser marcada sem execução real na engine.

## Revisão Estática e Correções (concluídas)
- [x] Estrutura de diretórios nativa e documentação inspecionadas em `Dantiano/Projeto-BlackOUT` (`main`).
- [x] Conflito `sprint` vs `slide` corrigido em `project.godot` (`Shift`/`L3` vs `Ctrl`/`R3`).
- [x] Conflito `aim` vs `pause` corrigido em `project.godot` (`LT axis 4` vs `Start button 6`).
- [x] Mapeamentos de gamepad (`fire`, `aim`, `reload`, `interact`, eixos Left Stick) corrigidos conforme enums do Godot 4.
- [x] `Camera3D` e material de piso adicionados em `scenes/boot/boot.tscn`.
- [x] `SceneManager` corrigido para aguardar `process_frame`, restaurar estado em erro e validar `PackedScene`.
- [x] `SettingsManager` reforçado com validação de tipo/finitude, allowlist de `quality_preset`, `reset_to_defaults()` e `settings_changed`.
- [x] `InputRouter` corrigido para ignorar `echo`/drift de analógico, incluir `&"pause"` em `release_all_virtual_actions()` e ler gamepad conectado dinamicamente.
- [x] Separação entre projeto nativo (Godot 4.8) e protótipo visual Web (React/Three.js) documentada.

## Validação Nativa Obrigatória (PENDENTE — exige Godot 4.8-stable)
- [ ] Abrir e importar `project.godot` no Godot 4.8-stable sem erros de parse ou importação.
- [ ] Confirmar execução da cena principal `scenes/boot/boot.tscn` com renderização visível do piso pela `Camera3D`.
- [ ] Confirmar inicialização real dos 4 Autoloads no console (`GameManager`, `SceneManager`, `SettingsManager`, `InputRouter`).
- [ ] Confirmar que `RenderingServer.get_current_rendering_method()` imprime `mobile`.
- [ ] Confirmar detecção de WASD, setas direcionais e movimento do mouse pelo `InputRouter`.
- [ ] Confirmar detecção de gamepad físico (analógicos, gatilhos RT/LT e botões) sem disparo falso por drift.
- [ ] Confirmar API virtual touch (`set_virtual_action()`, `submit_virtual_look()`, `release_all_virtual_actions()`).
- [ ] Confirmar salvamento, recarga, limites e recuperação de arquivo corrompido no `SettingsManager` (`user://blackout_settings.cfg`).
- [ ] Confirmar transição e bloqueio de concorrência no `SceneManager` com cena válida e inválida.
- [ ] Configurar templates de exportação Windows e gerar build de teste.
- [ ] Configurar Android SDK/JDK e gerar APK de teste.
- [ ] Executar e validar em dispositivo Android físico.

## Sincronização Remota (CONCLUÍDA)
- [x] Alterações de auditoria e correções sincronizadas na branch `main`.
- Commit remoto confirmado: `944aa16100754f7440703b85e5f7585beeccb7a9`.
- [ ] Validação nativa no Godot 4.8-stable permanece pendente.
