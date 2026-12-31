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

**Implementação publicada; homologação Godot ainda pendente.**

Neste ambiente de edição não havia executável Godot disponível. Portanto, não foram executados nem simulados:
- importação do projeto pela engine após os novos arquivos;
- parse/compilação dos novos scripts GDScript;
- execução da arena player_test.tscn;
- execução de tests/phase_02_runner.gd;
- teste visual de mouse, gamepad ou touch;
- medição de FPS em PC ou Android.

A existência do teste automatizado não significa que ele já passou. O resultado permanece pendente até execução real no Godot 4.8-stable.

## 6. Checklist de homologação

- [ ] Importar o projeto no Godot 4.8-stable sem erros.
- [ ] Executar a arena com F6 e confirmar câmera, piso e colisões.
- [ ] Confirmar caminhada, corrida, salto e agachamento.
- [ ] Confirmar que não é possível levantar dentro de obstáculos baixos.
- [ ] Confirmar yaw/pitch, inversão Y e sensibilidade do mouse.
- [ ] Confirmar os dois analógicos e botões do gamepad físico.
- [ ] Confirmar joystick, look e botões touch em Android.
- [ ] Executar tests/phase_02_runner.gd e registrar contagem real de PASS/FAIL.
- [ ] Corrigir falhas e repetir os testes de regressão da Fase 01.
- [ ] Medir desempenho em hardware-alvo.

## 7. Limitações conhecidas / fora do escopo

- Slide não foi implementado nesta etapa; permanece reservado para uma iteração própria de física e colisão.
- Não há viewmodel, arma, disparo, dano, animações ou HUD final.
- Os controles touch são uma camada funcional inicial, ainda sem layout adaptativo refinado para diferentes proporções de tela.
- A sensibilidade touch utiliza a escala de mouse nesta versão.
- Não há homologação Android ou gamepad físico registrada.

**Parecer:** Fase 02 — IMPLEMENTAÇÃO INICIAL PUBLICADA / AGUARDANDO VALIDAÇÃO NATIVA. Não avançar para a Fase 03 até aprovação dos testes e correções.
