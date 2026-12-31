# PROJECT BLACKOUT — Política de Aprovação no Godot

**Identificador:** QA-GOV-001  
**Estado:** REGRA OPERACIONAL VIGENTE  
**Engine de referência:** Godot 4.8-stable

## 1. Regra central

Todo elemento do PROJECT BLACKOUT que seja implementado, configurado, importado, executado ou validado no Godot está sujeito à aprovação explícita do responsável pelo projeto.

Código escrito, arquivos publicados no GitHub, testes estáticos ou execução headless não equivalem, isoladamente, à aprovação final do elemento.

Nenhuma etapa dependente de aprovação pode ser declarada concluída nem liberar a etapa subsequente sem o registro de aprovação.

## 2. Fluxo obrigatório por entrega

1. **Proposta:** escopo, arquivos afetados, dependências e critérios objetivos de aceitação.
2. **Implementação:** alterações limitadas ao escopo aprovado.
3. **Auditoria estática:** sintaxe verificável, referências, recursos, estrutura de cenas, compatibilidade e riscos conhecidos.
4. **Teste no Godot:** abrir/importar e executar a cena, recurso ou funcionalidade no ambiente indicado.
5. **Evidências:** logs, capturas, vídeo e resultados reproduzíveis. Registrar plataforma, versão da engine e hardware quando pertinente.
6. **Submissão:** apresentar o que foi alterado, o que foi efetivamente testado, falhas conhecidas e itens não testados.
7. **Decisão do responsável:** APROVADO, APROVADO COM RESSALVAS ou REPROVADO.
8. **Fechamento:** registrar a decisão e só então liberar dependências e próxima etapa.

## 3. Significado dos estados

- **RASCUNHO:** proposta ainda não implementada.
- **IMPLEMENTADO:** alterações produzidas; não implica validação.
- **AUDITADO ESTATICAMENTE:** inspeção de arquivos concluída; não implica execução.
- **AGUARDANDO TESTE NO GODOT:** precisa ser aberto/executado no editor ou runtime.
- **AGUARDANDO APROVAÇÃO:** evidências apresentadas; decisão humana pendente.
- **APROVADO:** critérios atendidos e aprovação explícita registrada.
- **APROVADO COM RESSALVAS:** uso/avanço permitido apenas dentro das ressalvas documentadas.
- **REPROVADO:** critérios não atendidos; corrigir e reapresentar.
- **BLOQUEADO:** depende de outro item ainda não aprovado.

## 4. Regras de evidência

- Não afirmar que uma cena abriu, renderizou ou funcionou sem execução observada.
- Não tratar testes headless como prova de GPU, interação visual, gamepad físico ou dispositivo Android.
- Não converter ausência de erro estático em prova de funcionamento.
- Registrar comandos, ambiente, logs e resultados relevantes.
- Se uma evidência estiver incompleta ou ilegível, manter o item pendente.
- Após correção, repetir os testes afetados; regressões relevantes exigem nova bateria.

## 5. Controle de alterações e GitHub

- Antes de editar arquivo existente, consultar a versão atual e seu SHA.
- Alterar somente arquivos necessários ao escopo.
- Preservar cenas e sistemas já existentes, salvo justificativa técnica e aprovação.
- Registrar commits e links dos arquivos modificados.
- Publicação no GitHub é controle de versão, não aprovação de gameplay.
- Não sobrescrever trabalho existente sem auditoria e motivo documentado.

## 6. Portões de aprovação

Cada fase deve declarar previamente:
- entregáveis;
- critérios de aceitação;
- testes automatizados aplicáveis;
- testes manuais no Godot;
- plataformas e dispositivos abrangidos;
- evidências exigidas;
- dependências que ficam bloqueadas até a aprovação.

A aprovação vale apenas para o escopo, versão, plataforma e condições efetivamente avaliados. Uma aprovação em Windows não certifica Android, e vice-versa.

## 7. Registro mínimo de aprovação

Cada entrega deve manter um registro com:

| Campo | Conteúdo |
|---|---|
| ID | Identificador único da entrega |
| Versão | Commit SHA ou tag |
| Escopo | Cena, sistema ou recurso avaliado |
| Ambiente | Godot, renderer, plataforma e dispositivo |
| Testes | Casos executados e resultado |
| Evidências | Links/capturas/logs |
| Pendências | Limitações e ressalvas |
| Decisão | Aprovado / aprovado com ressalvas / reprovado |
| Responsável | Pessoa que tomou a decisão |
| Data | Data da decisão |

## 8. Aplicação imediata

- **LOG-01:** permanece AGUARDANDO TESTE NO GODOT e, depois, AGUARDANDO APROVAÇÃO. A auditoria estática e o protocolo QA-LOG01-001 não homologam o mapa.
- **Fases 01–04:** os resultados headless previamente registrados permanecem resultados de testes automatizados. Não devem ser interpretados como aprovação integral de gameplay, GPU, gamepad físico ou Android.
- **Próximas fases:** ficam bloqueadas quando dependem de um item ainda não aprovado. Trabalho preparatório/documental pode continuar desde que não seja apresentado como homologação.

## 9. Autoridade de decisão

A aprovação final do produto e dos elementos testados no Godot pertence ao responsável pelo PROJECT BLACKOUT. O assistente pode implementar, auditar, propor testes e analisar evidências, mas não pode conceder essa aprovação em nome do responsável.
