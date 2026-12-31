# LOG-01 — Protocolo de Homologação Funcional

**Identificador:** QA-LOG01-001  
**Estado:** Aguardando execução em Godot 4.8  
**Escopo:** escala, circulação, colisões, cobertura, combate e controles  
**Cena:** `res://scenes/maps/logistics_blockout.tscn`

## 1. Objetivo e regra de homologação

Validar a geometria do blockout por meio de movimentação real do jogador antes de congelar o layout ou iniciar a produção de assets definitivos.

A inspeção estática do arquivo da cena não comprova parser, física, renderização ou jogabilidade. Nenhum critério abaixo deve ser marcado como aprovado sem execução e evidência.

## 2. Baseline técnico conhecido

| Elemento | Valor atual |
|---|---:|
| Envelope do mapa | 72 × 56 m |
| Galpão | 30 × 20 m |
| Altura das paredes do galpão | 6 m |
| Abertura frontal do galpão | 10 m |
| Administração | 20 × 16 m |
| Abertura sul da administração | 4 m |
| Cápsula do jogador | raio 0,35 m; altura 1,8 m |
| Altura da câmera em pé | 1,62 m |
| Altura da cápsula agachada | 1,12 m |
| Altura da câmera agachada | 1,02 m |
| Velocidade de caminhada | 5,2 m/s |
| Velocidade de corrida | 8,0 m/s |
| Velocidade agachado | 2,8 m/s |
| Altura das coberturas | 1,5 m |

Os valores acima são propriedades encontradas nos arquivos atuais, não resultados de playtest.

## 3. Preparação da execução

1. Abrir o projeto no Godot 4.8.
2. Abrir `scenes/maps/logistics_blockout.tscn`.
3. Executar a cena atual com **F6** (não F5, que executa a cena principal do projeto).
4. Confirmar que o jogador aparece no spawn e que a câmera está ativa.
5. Se houver erro, interromper a homologação e registrar o log completo do editor/execução.
6. Repetir a bateria com teclado/mouse e, quando disponível, gamepad e dispositivo Android touch.

A cena deve ser executada diretamente para isolar a homologação do mapa. A cena principal e a arena `player_test.tscn` permanecem preservadas.

## 4. Bateria de testes

### T01 — Inicialização e spawn
- [ ] Cena abre sem erro de parser/importação.
- [ ] Player aparece no ponto de spawn sem cair, flutuar ou atravessar o piso.
- [ ] Câmera em primeira pessoa funciona.
- [ ] Mira/retículo aparece.
- [ ] CombatDummy está presente na posição prevista.
- [ ] Nenhum erro de referência de nó ou recurso aparece no Output.

**Evidência:** captura do primeiro frame jogável e log do Output.

### T02 — Escala e deslocamento
- [ ] Caminhar do spawn até a entrada do galpão.
- [ ] Repetir o percurso correndo.
- [ ] Atravessar o galpão em linha reta e em diagonal.
- [ ] Fazer uma volta completa pelo interior.
- [ ] Sair e atravessar o pátio até a administração.
- [ ] Repetir os trajetos agachado.

**Observar:** sensação de distância, aceleração/frenagem, espaço para virar, largura percebida das passagens e tempo de deslocamento. Não alterar dimensões apenas por preferência subjetiva sem registrar o local e a condição do teste.

### T03 — Circulação e colisão
- [ ] Passar pela abertura frontal do galpão.
- [ ] Contornar os dois pilares internos.
- [ ] Passar pela abertura de acesso da administração.
- [ ] Percorrer o perímetro sem atravessar paredes.
- [ ] Encostar e deslizar ao longo de paredes e quinas.
- [ ] Testar colisão nos três blocos de cobertura.
- [ ] Verificar se há pontos onde o jogador fica preso ou é lançado.

**Observar:** colisão invisível, gaps entre colisores, quinas que prendem a cápsula e passagens que parecem livres mas bloqueiam o jogador.

### T04 — Cobertura e leitura espacial
- [ ] Aproximar-se de cada cobertura em pé.
- [ ] Agachar atrás de cada cobertura.
- [ ] Verificar a linha de visão do CombatDummy em pé e agachado.
- [ ] Testar exposição lateral esquerda e direita.
- [ ] Fazer transição rápida entre coberturas.
- [ ] Verificar se os pilares do galpão criam proteção útil sem bloquear circulação.

**Observar:** altura relativa à câmera, largura útil, profundidade, proteção frontal/lateral e risco de head-glitch. Não considerar cobertura aprovada apenas porque bloqueia fisicamente o jogador.

### T05 — Combate e linhas de visão
- [ ] Disparar contra o CombatDummy a partir do pátio.
- [ ] Disparar de dentro do galpão.
- [ ] Testar tiros a partir das laterais das coberturas.
- [ ] Verificar se paredes e coberturas bloqueiam os tiros.
- [ ] Fazer strafe e recuo mantendo o alvo visível.
- [ ] Verificar se o alvo está em distância e escala legíveis.

### T06 — Controles
- [ ] Teclado: WASD, sprint, agachar e pular.
- [ ] Mouse: yaw, pitch e limites verticais.
- [ ] Gamepad: analógico esquerdo para movimento e direito para câmera.
- [ ] Gamepad: testar deadzone e retorno ao centro dos dois analógicos.
- [ ] Touch: joystick virtual e área independente de câmera.
- [ ] Touch: combinar movimento, câmera e disparo simultâneos.
- [ ] Confirmar que soltar um toque libera a ação correspondente.

### T07 — Estabilidade e desempenho
- [ ] Executar percurso contínuo por pelo menos 3 minutos.
- [ ] Observar travamentos, quedas perceptíveis de FPS e erros repetidos.
- [ ] Verificar se a movimentação permanece consistente.
- [ ] Registrar plataforma, resolução, renderer e FPS observado.
- [ ] Em Android, registrar temperatura e comportamento após alguns minutos.

Não há meta de FPS homologada neste documento. A meta deverá ser definida por plataforma e hardware-alvo após a primeira medição.

## 5. Registro de defeitos

Para cada problema, registrar:

- **ID:** LOG01-BUG-XX
- **Local:** galpão / pátio / administração / perímetro
- **Ação para reproduzir:** sequência exata de movimento/entrada
- **Resultado esperado:**
- **Resultado observado:**
- **Frequência:** sempre / intermitente / uma vez
- **Plataforma e dispositivo:**
- **Evidência:** screenshot, vídeo ou log

Classificação:
- **P0 — bloqueador:** não inicia, jogador não se move, falha grave de colisão ou crash.
- **P1 — crítico:** rota essencial bloqueada, cobertura/colisão quebra o combate ou controle primário falha.
- **P2 — moderado:** desconforto de escala, circulação ou leitura espacial com workaround.
- **P3 — baixo:** ajuste menor sem impacto significativo na jogabilidade.

## 6. Critérios para aprovação do layout

O LOG-01 só poderá ser considerado homologado quando:

1. A cena carregar sem erros relevantes.
2. Todas as rotas principais forem percorridas sem bloqueios involuntários.
3. Não houver atravessamento de geometria nem pontos de aprisionamento reproduzíveis.
4. As coberturas oferecerem proteção coerente em pé/agachado e permitirem transições.
5. As linhas de tiro respeitarem a geometria.
6. Os controles suportados na plataforma testada forem funcionais.
7. Os defeitos P0/P1 estiverem corrigidos e retestados.
8. As alterações de escala forem registradas com evidência antes/depois.

## 7. Auditoria estática inicial — sem aprovação de gameplay

A leitura dos arquivos atuais confirmou:
- Player usa cápsula de raio 0,35 m e altura 1,8 m.
- O movimento configurado é 5,2 m/s andando, 8,0 m/s correndo e 2,8 m/s agachado.
- O galpão possui abertura frontal calculada de 10 m.
- A administração possui abertura sul calculada de 4 m.
- As coberturas atuais medem 3 × 1,2 m em planta e 1,5 m de altura.
- A câmera do gamepad lê o analógico direito por eixo; é necessário testar o dispositivo real.
- A cena usa controles touch que ficam ocultos em desktop por padrão.

**Limite desta auditoria:** não foi executado o Godot nesta revisão. Não há validação de parser, física, renderização, input real, FPS ou temperatura.

## 8. Próxima decisão

Após receber as evidências da bateria, corrigir primeiro os defeitos P0/P1. Em seguida, ajustar dimensões e posicionamento do blockout e repetir os testes afetados. Só depois de aprovado o layout será autorizado congelar a planta e iniciar o kit modular/arte final.
