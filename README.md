# PROJECT BLACKOUT

FPS 3D arcade multiplataforma em desenvolvimento com **Godot 4.8-stable** e GDScript tipado.

> **Separação obrigatória de arquiteturas:** o projeto nativo Godot é a implementação principal. O protótipo Web em React/Three.js é apenas referência visual e não executa gameplay nativo.

## Projeto Nativo
- Engine: Godot 4.8-stable
- Renderer: Mobile
- Plataformas-alvo: PC (Windows) e Android
- Linguagem: GDScript tipado
- Cena principal: scenes/boot/boot.tscn

### Fase 01 — Fundação
Autoloads, InputMap, configurações persistentes, cena de boot e testes automatizados. Resultado registrado: 95 testes aprovados em execução headless. GPU real, gamepad físico e exportação/execução Android continuam pendentes.

### Fase 02 — FPS Controller (implementação inicial)
- PlayerController: coordenação do CharacterBody3D.
- MovementController: aceleração, desaceleração, caminhada, corrida, salto, gravidade e agachamento com ajuste físico da cápsula.
- CameraController: yaw/pitch, limites verticais, mouse, gamepad, touch e inversão do eixo Y.
- TouchControls: joystick virtual, look por arrasto e botões de ação ligados ao InputRouter.
- Cena do jogador: scenes/player/player.tscn.
- Arena de teste: scenes/player/player_test.tscn.
- Testes: tests/phase_02_runner.gd.

Para executar a arena do jogador, abra scenes/player/player_test.tscn no editor e use **F6**. A cena principal de boot permanece inalterada.

Para executar os testes:
~~~bash
godot --headless --editor --quit --path .
godot --headless --path . --script res://tests/phase_01_runner.gd
godot --headless --path . --script res://tests/phase_02_runner.gd
~~~

Os testes automatizados não substituem validação visual, gamepad físico, medição de FPS ou teste em dispositivo Android.

## Protótipo Visual Web
Arquivos src/**, index.html, package.json, vite.config.ts e tsconfig.json são exclusivamente do protótipo React/TypeScript/Three.js. Não misture essa arquitetura com a implementação Godot.

## Documentação
- Arquitetura: docs/architecture/ARCHITECTURE.md
- Auditoria Fase 01: docs/test_reports/PHASE_01_AUDIT.md
- Testes runtime Fase 01: docs/test_reports/PHASE_01_RUNTIME_TESTS.md
- Relatório Fase 02: docs/test_reports/PHASE_02_IMPLEMENTATION.md
