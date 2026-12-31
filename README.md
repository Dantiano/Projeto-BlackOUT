# PROJECT BLACKOUT

Fundação técnica da **Fase 01** para um FPS 3D arcade multiplataforma (PC e Android).

> **Separação obrigatória de arquiteturas**
> Este repositório contém **duas entregas distintas** com finalidades diferentes. Não misture as duas arquiteturas nem trate o protótipo Web como execução nativa da engine.

## A. Projeto Nativo (Implementação Principal)

- **Engine:** Godot 4.8-stable (standard build)
- **Linguagem:** GDScript tipado
- **Renderizador de referência:** Mobile (`gl_compatibility` para fallback Web)
- **Plataformas-alvo:** PC e Android
- **Arquivos nativos:**
  - `project.godot`
  - `scenes/boot/boot.tscn`
  - `scripts/boot/foundation_demo.gd`
  - `scripts/core/game_manager.gd`
  - `scripts/core/scene_manager.gd`
  - `scripts/core/settings_manager.gd`
  - `scripts/input/input_router.gd`
  - `assets/`, `resources/`, `shaders/`, `tests/`, `exports/`

### Como abrir no Godot 4.8-stable
1. Instale o **Godot 4.8-stable** (standard build).
2. Clone ou extraia este repositório.
3. No Godot Project Manager, importe `project.godot`.
4. Abra e execute a cena principal (`F5`) — `scenes/boot/boot.tscn`.

> Não abra nem ressalve `project.godot` em versões anteriores do Godot.

## B. Protótipo Visual Web (Referência de Interface e Cenário)

- **Stack:** React + TypeScript + Vite + Three.js
- **Finalidade exclusiva:** referência visual do cenário industrial de diagnóstico, hierarquia de HUD, painel de configurações e visualização interativa do conceito de `InputRouter`.
- **Arquivos Web:** `index.html`, `package.json`, `tsconfig.json`, `vite.config.ts`, `metadata.json`, `src/**`.
- **Aviso:** a demonstração Web **não executa** GDScript, **não valida** o renderizador Mobile do Godot e **não comprova** compatibilidade nativa ou Android.

### Como executar o protótipo Web localmente
```bash
npm install
npm run dev
```

## Escopo atual (Fase 01)

Incluído na fundação nativa:
- Configurações do projeto e baseline do renderizador Mobile (`project.godot`)
- Autoloads centrais (`GameManager`, `SceneManager`, `SettingsManager`, `InputRouter`)
- `InputRouter` agnóstico a dispositivo (teclado/mouse, gamepad e API virtual de touch)
- `SettingsManager` com persistência em `user://blackout_settings.cfg` e validação de tipos/limites
- Cena diagnóstica de boot (`scenes/boot/boot.tscn` + `Camera3D`)
- Documentação arquitetural, checklist e relatório de auditoria

Fora do escopo desta fase (reservado à Fase 02+):
- Movimentação FPS, câmera de jogador, armas, combate, bots, mapas de produção e HUD touch final.

## Testes automatizados nativos (Godot 4.8)

```bash
godot --headless --editor --quit --path .
godot --headless --path . --script res://tests/phase_01_runner.gd
```

O protótipo Web em `src/` contém `.gdignore` para não ser escaneado pelo Godot. Caso execute `npm install` ou `npm run build` no mesmo diretório, crie também `.gdignore` em `node_modules/` e `dist/` (já listados no `.gitignore`).

## Documentação e Auditoria

- Arquitetura: `docs/architecture/ARCHITECTURE.md`
- Checklist de aceite: `docs/architecture/PHASE_01_CHECKLIST.md`
- Relatório de auditoria da Fase 01: `docs/test_reports/PHASE_01_AUDIT.md`
- Relatório de testes nativos (Godot 4.8-stable): `docs/test_reports/PHASE_01_RUNTIME_TESTS.md`

## Status de validação

- **Núcleo nativo (headless, `Godot 4.8.stable.official.6b1d9928d`):** importação limpa, `boot.tscn` executada com `rendering_method = mobile` e **`95/95` testes aprovados** (`3` não executados: gamepad físico, renderização GPU/FPS e Android).
- **Parecer:** **APROVADA COM RESSALVAS** para o núcleo nativo; **homologação Android pendente** de SDK/JDK e dispositivo físico.
