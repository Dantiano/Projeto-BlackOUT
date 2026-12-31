# Relatório de Implementação — Fase 02 (FPS Controller)

**Data:** 2026-12-31  
**Repositório:** https://github.com/Dantiano/Projeto-BlackOUT  
**Branch:** main  
**Base de implementação:** HEAD da branch main após aprovação da Fase 02.

## 1. Escopo implementado

Foi adicionada a primeira implementação modular do controlador FPS, sem substituir a cena de boot da Fase 01 e sem adicionar novos Autoloads.

| Arquivo | Responsabilidade |
|---|---|
| scripts/player/player_controller.gd | Coordenação do CharacterBody3D e componentes locais |
| scripts/movement/movement_controller.gd | Movimento, aceleração, desaceleração, gravidade, salto e agachamento físico |
| scripts/camera/camera_controller.gd | Yaw, pitch limitado, mouse, gamepad e touch |
| scripts/ui/touch_controls.gd | Joystick virtual, look por arrasto e botões de ação |
| scenes/player/player.tscn | Cena reutilizável do jogador |
| scenes/player/player_test.tscn | Arena independente para validação do controlador |
| tests/phase_02_runner.gd | Testes estruturais e smoke tests de runtime |

## 2. Comportamentos previstos na implementação

- Caminhada: 5,2 m/s.
- Corrida: 8,0 m/s.
- Agachamento: 2,8 m/s.
- Aceleração no chão: 24 m/s².
- Desaceleração no chão: 30 m/s².
- Aceleração no ar: 7 m/s².
- Salto: impulso vertical de 4,6 m/s.
- Cápsula: 1,8 m em pé e 1,12 m agachado.
- Câmera: FOV de 80°, pitch limitado entre −85° e +85°.
- Gamepad: analógico esquerdo para movimento e direito para olhar, com taxa de rotação ajustável pela configuração existente.
- Touch: joystick esquerdo, área de look à direita e botões para fire, aim, jump, crouch e sprint.

O agachamento altera progressivamente a cápsula de colisão e a altura da câmera. Ao tentar voltar à postura em pé, a implementação consulta o espaço físico para evitar expansão dentro de obstáculos.

## 3. Integração e preservação

- Os quatro Autoloads existentes foram preservados.
- O InputRouter continua sendo a interface única de entrada.
- A cena principal scenes/boot/boot.tscn não foi substituída.
- A arena de teste deve ser executada diretamente pelo editor com F6, após abrir scenes/player/player_test.tscn.
- O protótipo Web em src/ permanece separado.

## 4. Testes adicionados

O arquivo tests/phase_02_runner.gd verifica carregamento da arena, hierarquia do Player, câmera ativa, CollisionShape3D, velocidades padrão, seleção de velocidade por ações virtuais, deslocamento para frente, redução física da cápsula ao agachar, limites de pitch e presença do overlay touch.

## 5. Estado de validação

**Núcleo nativo validado em modo headless (`Godot Engine v4.8.stable.official.6b1d9928d`); validação física/GPU/Android pendente.**

Consulte `docs/test_reports/PHASE_02_AUDIT.md` para a lista completa de correções realizadas e evidências. Resultados reais:
- Importação `--headless --editor --quit --path .`: **OK** (`exit 0`).
- Regressão `tests/phase_01_runner.gd`: **`PASSED=95 | FAILED=0 | NOT_RUN=3`**.
- Suíte expandida `tests/phase_02_runner.gd`: **`PASSED=40 | FAILED=0 | NOT_RUN=3`**.

Não foram executados neste container (sem simulação):
- execução visual `F6` com GPU/Vulkan real e medição de FPS;
- teste com gamepad físico conectado;
- teste de APK e touchscreen em dispositivo Android físico.

## 6. Checklist de homologação

- [x] Importar o projeto no Godot 4.8-stable sem erros (`--headless --editor --quit`).
- [x] Executar `tests/phase_02_runner.gd` e registrar contagem real (`40/40` aprovados).
- [x] Corrigir falhas encontradas e repetir regressão da Fase 01 (`95/95` aprovados).
- [x] Confirmar caminhada, corrida, salto em piso plano, momento aéreo e agachamento físico em headless.
- [x] Confirmar bloqueio de levantar sob obstáculo baixo (`LowCeiling`, `1.35 m`) e bloqueio de sprint agachado.
- [x] Confirmar yaw/pitch, inversão Y, sensibilidade e drenagem de delta stale em eventos sintéticos.
- [x] Confirmar multitoque simultâneo e limpeza de toques em perda de foco (eventos sintéticos).
- [ ] Executar a arena com `F6` em estação local com GPU e confirmar câmera, piso, rampa e FPS real.
- [ ] Confirmar os dois analógicos e botões do gamepad físico.
- [ ] Confirmar joystick, look e botões touch em dispositivo Android físico.

## 7. Limitações conhecidas / fora do escopo

- Slide não foi implementado nesta etapa; permanece reservado para uma iteração própria de física e colisão.
- Não há viewmodel, arma, disparo, dano, animações ou HUD final.
- A sensibilidade touch utiliza a escala de mouse nesta versão.
- Não há homologação Android ou gamepad físico registrada.

**Parecer:** Fase 02 — **APROVADA COM RESSALVAS** (núcleo nativo headless). Não avançar para a Fase 03 até sincronização no GitHub e validação visual/hardware pendente.
