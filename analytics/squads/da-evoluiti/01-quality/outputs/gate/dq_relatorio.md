# Data Quality Gate · Prato Certo

Base: 8 CSVs em `dados_brutos` · data de referência do estoque: 14/12/2026

**Regras obrigatórias:** 1 aprovadas, 7 reprovadas · **inconsistências no total:** 182

| Código | Regra | Fonte | Obrigatória | Verificadas | Inconsistências | Resultado | Tratamento na E3/E4 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R01 | PB >= PL (peso bruto maior ou igual ao limpo) | proteinas | sim | 438 | 4 | reprovado | Lançamento marcado como inválido; fora das médias de perda e FC |
| R02 | FC >= 1 no açougue | proteinas | sim | 438 | 4 | reprovado | Vem do PB < PL: mesmo tratamento da R01 |
| R03 | FC >= 1 no consumo (ficha e real) | consumo | sim | 8.644 | 4 | reprovado | FC real recalculado (FC ficha × qtd real ÷ qtd prevista) |
| R04 | Insumo vencido em estoque (validade antes de 14/12/2026) | estoque | sim | 130 | 7 | reprovado | Status 'vencido'; entra no valor em risco do painel |
| R05 | Lote vencido entregue em requisição | requisicoes | sim | 438 | 1 | reprovado | Marcado para auditoria |
| R06 | Ruptura no estoque (saldo <= estoque mínimo) | estoque | sim | 130 | 8 | reprovado | Flag abaixo_do_minimo na fato_estoque |
| R07 | Zero chaves órfãs (id_filial e unidade ERP contra o cadastro) | 7 fontes × filiais | sim | 20.819 | 0 | aprovado | Nenhum tratamento necessário |
| R08 | Pesagem ou consumo sem turno no cardápio (dia × filial × turno) | desperdicio, consumo | sim | 13.508 | 1 | reprovado | Turno corrigido pelo cardápio (pax previsto ou faturamento do turno) |
| X01 | Linha 100% duplicada | 8 fontes | não | 20.824 | 17 | alerta | Segunda ocorrência removida |
| X02 | Data fora do padrão AAAA-MM-DD | cardapio | não | 2.162 | 3 | alerta | Convertida de DD/MM/AAAA |
| X03 | Saldo de estoque negativo | estoque | não | 130 | 2 | alerta | Sinal corrigido |
| X04 | FC diferente de PB ÷ PL | proteinas | não | 438 | 0 | aprovado | Recalculado |
| X05 | Ruptura na requisição (saldo <= estoque mínimo ao pedir) | requisicoes | não | 438 | 129 | alerta | Informativo: é o gatilho da solicitação de compra |
| X06 | Validade antes do recebimento | estoque | não | 130 | 2 | alerta | Pendente com a CESIC; fora do valor vencido |

O detalhe de cada registro reprovado está em `dq_inconsistencias.csv`.
Reprovar no gate quer dizer que o dado bruto tem o problema; a E3 e a E4 tratam ou marcam cada caso (coluna Tratamento).
