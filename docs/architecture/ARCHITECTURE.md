# PROJECT BLACKOUT — Arquitetura Base (Fases 01–02)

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
5. Dados de armas, bots e balanceamento usarão Resource customizados.
6. Nenhuma lógica de gameplay dentro de scripts de UI.
7. Responsabilidade única; sem scripts monolíticos.
8. Cada fase exige testes funcionais, integração, regressão e desempenho.

## Autoloads Oficiais
| Autoload | Responsabilidade |
|---|---|
| GameManager | Estado global da aplicação e partida. |
| SceneManager | Transições centralizadas e protegidas contra concorrência. |
| SettingsManager | Persistência e validação das configurações do usuário. |
| InputRouter | Ações, vetores, look delta, detecção do dispositivo e API virtual touch. |

## Fase 01 — Fundação
- Projeto nativo Godot 4.8-stable.
- Autoloads, InputMap, boot scene e SettingsManager.
- Relatórios: docs/test_reports/PHASE_01_AUDIT.md e PHASE_01_RUNTIME_TESTS.md.
- Resultado registrado: 95 testes aprovados; GPU real, gamepad físico e Android permanecem pendentes.

## Fase 02 — FPS Controller

### Hierarquia do Player
~~~text
Player (CharacterBody3D)
├── CollisionShape3D (CapsuleShape3D)
├── CameraPivot (Node3D, CameraController)
│   └── Camera3D
└── MovementController (Node)
~~~

### Responsabilidades
- PlayerController: coordena o corpo físico e os componentes locais.
- MovementController: aceleração/desaceleração, velocidade de caminhada/corrida, salto, gravidade e agachamento físico. O capsule e a câmera ajustam a altura progressivamente; a expansão para ficar em pé verifica obstruções.
- CameraController: yaw no corpo, pitch limitado no pivô, sensibilidade de mouse, look por touch e look rate por gamepad; respeita inversão do eixo Y.
- TouchControls: joystick virtual esquerdo, região de look à direita e botões de ações. Apenas envia ações ao InputRouter; não implementa física ou gameplay.

### Valores iniciais de movimentação
| Parâmetro | Valor |
|---|---:|
| Caminhada | 5,2 m/s |
| Corrida | 8,0 m/s |
| Agachado | 2,8 m/s |
| Aceleração no chão | 24 m/s² |
| Desaceleração no chão | 30 m/s² |
| Aceleração no ar | 7 m/s² |
| Impulso de salto | 4,6 m/s |
| Altura cápsula em pé | 1,8 m |
| Altura cápsula agachado | 1,12 m |
| FOV inicial | 80° |
| Limite vertical da câmera | −85° a +85° |

Os valores são parâmetros iniciais de protótipo, não balanceamento final. O slide permanece reservado para uma iteração posterior, pois exige validação própria de impulso, atrito, janela de cancelamento e colisão.

### Cena de teste
- Cena do jogador: scenes/player/player.tscn.
- Arena de validação: scenes/player/player_test.tscn.
- A cena de boot da Fase 01 permanece como cena principal do projeto. Para testar o controlador, abra player_test.tscn e execute a cena (F6).
- Testes automatizados: godot --headless --path . --script res://tests/phase_02_runner.gd.

## Escopo não incluído na Fase 02
Armas/viewmodel, disparo, dano, bots, mapa de produção, multiplayer e sistema final de HUD. Esses sistemas não devem ser antecipados nesta fase.
