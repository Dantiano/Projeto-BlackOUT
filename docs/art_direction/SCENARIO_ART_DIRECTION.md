# PROJECT BLACKOUT — Direção de Arte de Cenários
## Documento de conceito e produção (DA-SCEN-001)

- **Engine:** Godot 4.8-stable
- **Renderer documentado:** Mobile
- **Plataformas-alvo:** Windows e Android
- **Estado:** Direção aprovada; especificação inicial
- **Referência:** realismo militar cinematográfico contemporâneo, usando Modern Warfare (2019) como referência de apresentação, sem copiar mapas, assets, personagens, interface, marcas ou composições proprietárias.

## 1. Objetivo

Estabelecer uma linguagem visual consistente para os cenários de PROJECT BLACKOUT: escala plausível, arquitetura funcional, materiais fisicamente coerentes, iluminação cinematográfica, composição legível e detalhes ambientais que reforcem a narrativa do espaço.

O alvo é **realismo percebido**, não custo gráfico máximo. A cena deve continuar legível durante movimento rápido, combate, mira e leitura de ameaças. Toda decisão visual precisa respeitar o renderer Mobile e permitir escalabilidade entre Windows e Android.

### Princípios inegociáveis

1. Plausibilidade antes de ornamentação: objetos devem ter função, escala e posicionamento coerentes.
2. Leitura de combate antes de detalhe: silhuetas, rotas, coberturas e ameaças não podem desaparecer na decoração.
3. Materialidade consistente: metal, concreto, vidro, tecido, plástico, madeira e solo devem reagir à luz de maneiras distintas.
4. Narrativa ambiental sem excesso: desgaste e desordem contam uma história, mas não transformam cada superfície em ruído visual.
5. Composição cinematográfica jogável: enquadramentos fortes não podem comprometer navegação, visibilidade ou equilíbrio.
6. Escalabilidade técnica: efeitos caros devem ter alternativa ou nível de qualidade reduzido.

## 2. Identidade visual

### Sensação pretendida

O jogador deve sentir que atravessa um local contemporâneo real, adaptado a uma operação militar plausível. O espaço transmite tensão por escala, silêncio visual, iluminação, profundidade e vestígios de atividade humana — não por filtros exagerados ou saturação artificial.

### Paleta-base

| Família | Referência | Aplicação |
|---|---|---|
| Grafite | #202426 | interiores, estruturas metálicas, sombras |
| Cinza concreto | #777A76 | concreto, reboco, pavimento |
| Verde militar | #414B40 | portas, equipamentos, elementos institucionais |
| Areia | #A99B7E | poeira, solo seco, superfícies expostas |
| Aço | #596267 | metal pintado, estruturas e maquinaria |
| Ferrugem | #80513D | corrosão localizada e manchas |
| Off-white | #C8C8BE | sinalização, pintura envelhecida e luz difusa |
| Alerta | #B65B42 | sinalização pontual, nunca decoração dominante |

A paleta orienta, mas não obriga todos os mapas a compartilhar a mesma cor. A cor de alerta deve ser rara e funcional. O contraste nasce principalmente de luminância, direção da luz e separação de planos.

### Contraste e exposição

- Preservar detalhe nas sombras; não esmagar interiores em preto absoluto.
- Evitar highlights estourados em céu, lâmpadas e superfícies claras.
- Manter exposição coerente entre áreas conectadas.
- Usar névoa, poeira e fumaça para profundidade, não como cortina permanente.
- Evitar aberração cromática, vinheta forte, motion blur excessivo e sharpening agressivo.

## 3. Arquitetura visual dos mapas

Cada mapa deve ser construído a partir de três camadas de leitura.

### Macroestrutura — leitura à distância

Define orientação e identidade: volumes arquitetônicos principais, torres, galpões, blocos, muros, linhas de telhado, marcos visuais reconhecíveis, zonas de luz e sombra, rotas principais e limites de arena. Os marcos devem ser distinguíveis por forma e posição, não apenas por cor.

### Estrutura de combate — leitura intermediária

Define como o espaço é jogado: corredores e conexões, coberturas altas/médias/baixas, linhas de visão longas e curtas, entradas e saídas, rotas alternativas, posições de risco e áreas de transição. Evitar corredores sem alternativa, ângulos impossíveis de limpar e coberturas visualmente sólidas que não bloqueiem tiros ou movimento.

### Microdetalhe — leitura próxima

Acrescenta credibilidade: cabos, conduítes, parafusos, dobradiças, ferragens, caixas, pallets, ferramentas, mobiliário, placas, numeração, marcas, resíduos, danos localizados, poeira, umidade e desgaste. O microdetalhe nunca deve competir com inimigos, pickups, portas interativas ou objetivos.

## 4. Cenário-piloto recomendado: complexo logístico periférico

O primeiro cenário deve ser um complexo logístico contemporâneo de pequeno porte, com pátio externo, galpão, área administrativa e corredor de serviço. É uma escolha de validação porque reúne materiais e situações variadas sem exigir um mapa extenso.

| Zona | Características | Função visual e de gameplay |
|---|---|---|
| Pátio de carga | concreto, pallets, veículos estacionados, docas | leitura aberta e cobertura modular |
| Galpão | estrutura metálica, telhas, vigas, iluminação industrial | espaço interno de escala maior |
| Administração | divisórias, vidro, mobiliário e acabamento gasto | combate de curta/média distância |
| Corredor de serviço | tubulações, portas técnicas, pouca luz | conexão e mudança de ritmo |
| Perímetro | muro, portão, guarita e iluminação externa | limite legível e marco de orientação |

### Composição e narrativa

- Criar pelo menos um marco visual forte por zona.
- Alternar espaços abertos, semiabertos e fechados.
- Construir linhas de visão intencionais; não deixar todo o mapa exposto.
- Usar portas, colunas, veículos e maquinário como cobertura com dimensões coerentes.
- Reservar áreas de leitura limpa para combate e objetivos.
- Evitar props pequenos em excesso no piso, especialmente em rotas de movimentação.
- Estado narrativo: operação interrompida ou parcialmente evacuada. Sugerir atividade recente com carga incompleta, iluminação ainda ligada, equipamentos abandonados e marcas de movimentação. Não usar destruição indiscriminada.

## 5. Materiais e superfícies

| Material | Propriedade visual | Variações necessárias |
|---|---|---|
| Concreto | roughness alta, porosidade e manchas | novo, gasto, úmido, lascado |
| Metal pintado | reflexo controlado e pintura irregular | intacto, riscado, descascado |
| Aço exposto | highlights estreitos e desgaste localizado | escovado, oxidado |
| Vidro | transparência/reflexo moderados | limpo, sujo, quebrado |
| Plástico | resposta uniforme e pouco metálica | fosco, rígido, gasto |
| Borracha | roughness alta, reflexo baixo | pneu, vedação, piso |
| Madeira | fibras e variação tonal | pallet, compensado, caixa |
| Tecido | resposta difusa e trama sutil | lona, cortina, saco |

### Regras PBR e desgaste

- Utilizar workflow metallic/roughness coerente.
- Não usar valores metálicos em concreto, madeira ou plástico.
- Evitar roughness uniforme em superfícies grandes.
- Criar variação por material e por instância sem multiplicar materiais exclusivos desnecessariamente.
- Usar normal maps para detalhe de superfície, não para simular geometria de silhueta.
- Não depender de texturas 4K para obter realismo; priorizar composição, escala, iluminação e mapas bem construídos.
- Aplicar desgaste em quinas, pontos de contato, áreas de passagem, bases de paredes, dobradiças, degraus e zonas expostas ao clima.
- Evitar bordas descascadas distribuídas uniformemente.

## 6. Iluminação e atmosfera

### Estratégia

- Definir uma fonte dominante por espaço: céu, luminária industrial, janela ou projetor.
- Usar iluminação indireta baked quando apropriado e compatível com o pipeline.
- Reservar luzes dinâmicas para fontes relevantes à gameplay.
- Controlar sombras dinâmicas por distância, resolução e importância.
- Usar preenchimento apenas para preservar leitura, sem apagar a direção da luz principal.
- Testar exposição em movimento e ao atravessar portas, não apenas em screenshots estáticas.

### Configurações por ambiente

**Exterior diurno nublado:** luz ampla e difusa, sombras suaves, céu com luminância controlada, contraste moderado e boa leitura de silhueta.

**Interior industrial:** fontes práticas visíveis e coerentes, zonas de sombra com detalhe recuperável, mistura de luz natural e artificial somente quando houver justificativa espacial.

**Noite ou baixa iluminação:** pontos de luz localizados, rotas e ameaças legíveis, bloom controlado e sem escurecer o mapa a ponto de exigir brilho artificial no monitor.

Poeira, fumaça, chuva e partículas são efeitos de acento. Devem ter limites de densidade, duração e cobertura de tela. Efeitos persistentes precisam ser avaliados por visibilidade, overdraw e desempenho.

## 7. Vegetação, objetos e densidade

- Usar vegetação apenas onde clima, manutenção e contexto justificarem.
- Evitar folhagem em excesso nas rotas de combate.
- Priorizar silhuetas simples para props distantes.
- Agrupar objetos estáticos quando isso reduzir draw calls sem prejudicar culling.
- Não espalhar objetos pequenos aleatoriamente para preencher espaço.
- Usar decals com parcimônia; controlar sobreposição e custo.
- Manter colisão simplificada e separada da malha visual sempre que possível.

## 8. Implementação no Godot 4.8

O README do projeto documenta renderer Mobile e alvos Windows/Android. Portanto:

- Não assumir disponibilidade uniforme de recursos exclusivos do Forward+.
- Validar cada shader, material, efeito e propriedade no renderer efetivamente usado.
- Manter uma cena de teste de materiais e iluminação.
- Evitar dependência obrigatória de ray tracing, efeitos de tela caros ou iluminação global dinâmica pesada.
- Verificar comportamento real no hardware-alvo antes de aprovar o look final.

### Organização sugerida

A estrutura abaixo é uma proposta. Antes de criar pastas ou mover recursos, conferir a árvore real do repositório e preservar caminhos já utilizados.

    art/
      environments/
        industrial_logistics/
          blockout/
          meshes/
          materials/
          textures/
          decals/
          props/
          lighting/
          references/
          docs/
      shared/
        materials/
        decals/
        props/
        texture_sets/
    docs/
      art_direction/
        SCENARIO_ART_DIRECTION.md

### Convenção de nomes proposta

- SM_ — malha estática;
- SK_ — malha esquelética;
- MAT_ — material;
- T_ — textura;
- DEC_ — decal;
- COL_ — recurso de colisão, se separado;
- SCN_ — cena;
- LGT_ — preset ou recurso de iluminação.

Exemplos: SM_Industrial_Wall_A, MAT_Concrete_Worn_A, T_Concrete_Worn_Albedo, DEC_Wall_Leak_02. Adaptar aos padrões existentes caso haja conflito.

### Geometria e colisão

- Preferir colisores simples para estruturas grandes.
- Usar colisão detalhada somente onde a interação exigir.
- Evitar concave trimesh em objetos móveis.
- Verificar degraus, quinas, vãos, portas e rampas com o controller existente.
- Garantir que cobertura visual e cobertura física coincidam.
- Não criar colisão em pequenos detritos decorativos, salvo necessidade de gameplay.

### LOD e visibilidade

- Preparar LOD para objetos grandes e repetidos quando o ganho justificar.
- Usar Visibility Range e culling com transições discretas.
- Evitar pop-in de objetos que funcionem como marcos de orientação.
- Usar impostors ou simplificações apenas quando validados visualmente.
- Medir custo de geometria, materiais, sombras e transparência em conjunto.

## 9. Orçamento técnico e perfis de qualidade

Não definir metas numéricas de FPS ou memória sem medições de hardware. O primeiro ciclo deve estabelecer uma baseline reproduzível.

| Sistema | Alto (PC) | Equilibrado (Android) | Econômico (Android) |
|---|---|---|---|
| Sombras | maior distância/resolução suportada | distância e resolução moderadas | sombras seletivas |
| Luzes dinâmicas | seletivas, maior alcance | poucas fontes relevantes | mínimo necessário |
| Texturas | resolução por asset | resolução reduzida por grupo | mipmaps e menor resolução |
| Partículas | densidade maior | densidade moderada | baixa densidade |
| Decals | maior variedade | quantidade limitada | poucos decals |
| Efeitos de tela | discretos e opcionais | reduzidos | desativáveis |

Os perfis devem ser implementados por configuração central, não por cópias divergentes das cenas.

### Testes obrigatórios

1. GPU integrada de PC, além de GPU dedicada quando disponível.
2. Android de referência de entrada e intermediário.
3. Movimento contínuo, giro rápido de câmera e combate.
4. Cena com maior densidade de sombras e transparências.
5. Transição exterior/interior.
6. Medição de FPS, frame time, memória e temperatura após sessão prolongada.
7. Verificação de stutter, compilação de shaders e carregamento de recursos.

## 10. Pipeline de produção

### A — Referência e intenção
Reunir referências próprias/licenciadas de arquitetura, materiais e iluminação; registrar localização, clima, período do dia e estado narrativo; definir escala humana e medidas; criar uma folha de referência por zona.

**Saída:** brief visual aprovado.

### B — Blockout
Construir volumes simples; validar dimensões com o FPS Controller existente; testar rotas, coberturas, linhas de visão e navegação; jogar a arena antes de adicionar detalhes.

**Saída:** blockout funcional aprovado.

### C — Greybox e composição
Aplicar materiais neutros; definir fontes de luz e hierarquia de planos; ajustar pontos focais, exposição e contraste; capturar imagens de posições de gameplay padronizadas.

**Saída:** composição e iluminação-base aprovadas.

### D — Kit modular
Produzir paredes, pisos, tetos, pilares, portas, janelas, escadas e estruturas; definir módulos com encaixes e pivôs consistentes; validar escala, UVs, colisão e repetição visual.

**Saída:** kit modular reutilizável.

### E — Materiais e props
Criar biblioteca PBR; produzir props por prioridade de leitura e proximidade; aplicar desgaste orientado por uso e narrativa; otimizar materiais e atlases quando justificável.

**Saída:** cenário em arte final inicial.

### F — Iluminação e polimento
Ajustar iluminação final; adicionar atmosfera e detalhes de apoio; corrigir clipping, z-fighting, sombras instáveis e pop-in; verificar legibilidade em movimento.

**Saída:** cenário candidato à homologação.

### G — Validação e integração
Rodar testes de gameplay; medir desempenho em hardware real; conferir colisão, cobertura e navegação; corrigir regressões; registrar imagens e relatório.

**Saída:** relatório de validação e decisão de aprovação/reprovação.

## 11. Critérios de aceitação

### Visual
- [ ] Escala arquitetônica coerente com o jogador.
- [ ] Materiais distinguíveis e PBR consistente.
- [ ] Iluminação coerente com as fontes do ambiente.
- [ ] Exposição utilizável em áreas claras e escuras.
- [ ] Marcos visuais distinguíveis.
- [ ] Ausência de repetição evidente de módulos e texturas.
- [ ] Detalhes não prejudicam a leitura de inimigos e objetivos.

### Gameplay
- [ ] Rotas e limites da arena são legíveis.
- [ ] Coberturas visuais correspondem às colisões.
- [ ] Não há bloqueios, vãos ou colisões inesperadas.
- [ ] Controller, câmera, armas e hit detection continuam funcionais.
- [ ] Não existem ângulos injustos causados pelo cenário.

### Técnico
- [ ] Compatível com Godot 4.8 e renderer configurado.
- [ ] Sem erros ou warnings críticos de importação/renderização.
- [ ] Materiais e texturas seguem limites definidos para o perfil.
- [ ] Desempenho medido em hardware real.
- [ ] Perfis de qualidade reduzem efeitos sem quebrar a cena.
- [ ] Recursos e dependências estão organizados e rastreáveis.

## 12. Primeiro pacote de produção

O primeiro pacote deve ser limitado ao cenário-piloto e conter:

1. Folha de referência visual do complexo logístico.
2. Blockout jogável com pátio, galpão, administração e corredor de serviço.
3. Kit modular inicial de arquitetura.
4. Biblioteca inicial de concreto, metal pintado, aço, vidro, plástico e borracha.
5. Conjunto pequeno de props de escala e função.
6. Três condições de iluminação: exterior nublado, interior industrial e baixa iluminação.
7. Cena de benchmark com objetos, sombras e transparências representativos.
8. Relatório de validação visual e de desempenho.

**Não iniciar produção massiva de assets antes de aprovar o blockout e a composição.** O primeiro objetivo é provar a linguagem visual e a viabilidade técnica num espaço pequeno.

## 13. Referência de qualidade e propriedade intelectual

Modern Warfare (2019) é referência de qualidade de apresentação, não um pacote de soluções para copiar. PROJECT BLACKOUT deve desenvolver arquitetura e layout próprios, identidade gráfica própria, sinalização e nomenclatura próprias, modelos, texturas, sons e animações originais ou devidamente licenciados, além de personagens e elementos narrativos originais.

A semelhança pretendida está na disciplina de produção: escala, materiais, iluminação, composição, animação e acabamento.

## 14. Próxima tarefa recomendada

**DA-SCEN-002 — Folha de produção do cenário-piloto: Complexo Logístico Periférico.**

Converter este documento em planta de blockout com dimensões aproximadas, lista de módulos arquitetônicos, lista priorizada de props, matriz de materiais e texturas, mapa de iluminação, pontos de teste de gameplay e checklist de integração Godot.

A implementação só deve começar após inspecionar a estrutura atual do repositório e identificar cenas, convenções e recursos existentes. Não sobrescrever nem reorganizar arquivos existentes sem auditoria.
