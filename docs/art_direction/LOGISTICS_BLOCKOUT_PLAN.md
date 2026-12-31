# DA-SCEN-002 — Planta e Blockout do Complexo Logístico Periférico

**Projeto:** PROJECT BLACKOUT  
**Engine:** Godot 4.8-stable  
**Renderer:** Mobile  
**Plataformas:** Windows e Android  
**Estado:** Blockout inicial criado; execução visual e física ainda pendente  
**Cena:** `res://scenes/maps/logistics_blockout.tscn`

## 1. Objetivo da validação

Validar escala, composição, circulação, cobertura, linhas de visão e integração com o FPS Controller antes de produzir assets finais. Esta é uma greybox funcional, não uma versão artística.

A cena é independente de `scenes/player/player_test.tscn`, que permanece preservada como arena de testes das fases anteriores. O mapa instancia o Player, o CombatDummy, o ReticleOverlay e TouchControls já existentes.

## 2. Envelope e escala

- Envelope de jogo: **72 m (X) × 56 m (Z)**.
- Piso: 72 × 56 m.
- Altura das paredes de perímetro e galpão: aproximadamente 6 m.
- Altura de referência do Player: cápsula de 1,8 m.
- Spawn inicial: (0, 0,02, 23), orientado para −Z.
- Alvo de teste: (-10, 0,02, -2).

As dimensões são valores de blockout e devem ser revistas após percorrer a cena com o controller. Não são cotas de arquitetura final.

## 3. Planta conceitual

Orientação: norte = −Z; sul = +Z; leste = +X; oeste = −X.

```text
                              NORTE (-Z)
┌──────────────────────────────────────────────────────────────────────┐
│                                                                      │
│  ┌──────────────────────────────┐      ┌─────────────────────────┐   │
│  │                              │      │                         │   │
│  │       GALPÃO LOGÍSTICO       │      │   BLOCO ADMINISTRATIVO  │   │
│  │          30 x 20 m           │      │        20 x 16 m        │   │
│  │                              │      │                         │   │
│  │     [Pilar]       [Pilar]    │      └─────────────────────────┘   │
│  │            [ALVO]            │                                    │
│  └───────      PORTÃO      ─────┘                                    │
│                                                                      │
│                 PÁTIO DE MANOBRA / COMBATE                           │
│                                                                      │
│       [COBERTURA A]                 [COBERTURA B]                     │
│                                         [COBERTURA C]                │
│                                                                      │
│                         SPAWN PLAYER                                 │
│                                                                      │
└──────────────────────────────────────────────────────────────────────┘
                              SUL (+Z)
```

Diagrama conceitual, não desenho CAD em escala. O blockout 3D define a geometria inicial e será ajustado após playtest.

## 4. Zonas e dimensões de referência

| Zona | Envelope aproximado | Objetivo |
|---|---:|---|
| Galpão logístico | 30 × 20 m | Combate interior, pilares e abertura de carga |
| Administração | 20 × 16 m | Futuro combate compartimentado |
| Pátio | área central aberta | Transição e linhas de visão |
| Coberturas externas | módulos de 3 × 1,5 × 1,2 m | Quebra de linha de visão e avanço |
| Perímetro | 72 × 56 m | Limite físico do protótipo |

## 5. Intenção de gameplay

O percurso inicial deve testar:
1. Spawn sul → avanço pelo pátio.
2. Aproximação da abertura frontal do galpão.
3. Entrada e leitura de ameaças no interior.
4. Uso dos pilares e coberturas.
5. Rotação lateral para o bloco administrativo.
6. Retorno ao pátio e avaliação de exposição.

Não considerar o layout balanceado. As posições são hipóteses para teste, não decisão final de multiplayer.

## 6. Elementos construídos

- Piso de concreto com colisão.
- Paredes de perímetro.
- Galpão sem cobertura para permitir leitura e inspeção do blockout.
- Abertura frontal de carga.
- Pilares internos.
- Volume simplificado do bloco administrativo.
- Três coberturas externas.
- Player e CombatDummy para validação inicial.
- Ambiente e luz direcional provisórios.

As cores são códigos de leitura temporários. Não representam os materiais finais.

## 7. Validação no editor

1. Abrir o projeto em Godot 4.8-stable.
2. Abrir `scenes/maps/logistics_blockout.tscn`.
3. Executar a cena atual com **F6**.
4. Confirmar captura de mouse e movimento.
5. Percorrer o perímetro, o pátio e o galpão.
6. Testar salto, agachamento e corrida em torno das coberturas.
7. Disparar contra o CombatDummy e confirmar o bloqueio por paredes.
8. Repetir com teclado/mouse, gamepad e touch quando os dispositivos estiverem disponíveis.

**Não substituir a cena principal de boot.** O teste deve ser feito diretamente por F6.

## 8. Critérios de aprovação do blockout

- [ ] Cena abre sem erros de importação ou parser.
- [ ] Player inicia na posição definida e não atravessa o piso.
- [ ] Colisões correspondem à geometria visível.
- [ ] Abertura do galpão permite entrada sem prender a cápsula.
- [ ] Altura e espessura das paredes são coerentes com o controller.
- [ ] Coberturas bloqueiam tiros e permitem movimentação ao redor.
- [ ] CombatDummy é atingível quando exposto e protegido quando ocluso.
- [ ] Não há becos ou colisões acidentais.
- [ ] Rotas de combate têm legibilidade adequada em movimento.
- [ ] FPS, frame time, memória e temperatura são medidos em hardware real.

## 9. Pendências conhecidas

- O bloco administrativo e algumas coberturas são volumes simplificados de greybox.
- O galpão está sem teto intencionalmente.
- Não há portas interativas, navegação de bots, objetivos, spawn manager ou iluminação final.
- Não há benchmark real nem validação visual em GPU nesta entrega.
- A cena foi escrita com base nas referências do repositório, mas ainda precisa ser aberta e executada no Godot 4.8 para validar parser, hierarquia e colisões.

## 10. Próxima revisão

Após o primeiro playtest, registrar:
- pontos em que o Player colide ou fica preso;
- linhas de visão dominantes;
- áreas sem cobertura e áreas excessivamente protegidas;
- tempo de deslocamento entre zonas;
- legibilidade do alvo e das entradas;
- diferenças de comportamento entre teclado/mouse, gamepad e touch.

Somente depois dessa revisão congelar a planta e iniciar o kit modular de arquitetura.
