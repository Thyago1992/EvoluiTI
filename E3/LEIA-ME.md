# E3 – Consultas e Integração em SQL · Prato Certo

Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · Módulo 3

## Conteúdo

| Arquivo | O que é |
|---|---|
| `E3_consultas_prato_certo.sql` | Todas as consultas, comentadas, em 11 blocos (carga → integração → padronização → indicadores → alvo → bivariadas → rankings → universo 2 → conferência → exportação). A entrega é só SQL: o próprio arquivo grava os CSVs |
| `resultados_csv/E3_*.csv` | Os 15 resultados exportados pelo bloco 10 (UTF-8, separador vírgula, decimal com ponto) |

## Como rodar

Na raiz do projeto, com os CSVs originais em `dados_brutos/` e a pasta `dados_tratados/` criada:

```
duckdb prato_certo.duckdb < sql/E3_consultas_prato_certo.sql
```

As consultas rodam e os 15 CSVs são gravados em `dados_tratados/`. Funciona no DuckDB 1.1 ou superior (testado em 1.1.3 e 2.0.1), pela linha de comando ou em um cliente como o DBeaver.

Para abrir um CSV no Excel com os acentos certos: Dados > Obter Dados > De Texto/CSV. O Power BI lê direto.

## Resultados exportados

| CSV | Pergunta que responde |
|---|---|
| `E3_q_integracao` | As fontes cruzam corretamente? (17 testes de chave, órfãos, duplicados e cobertura) |
| `E3_vw_dia_filial_turno` | **Visão principal** dia × filial × turno com kg, g/pax, R$, CMV teórico × real, desvio % e o alvo `dia_nao_conforme`. Vai para o Python (E4) e o Power BI (E6) |
| `E3_q_tipologia_alvo` | Tipologia de cozinha × alvo |
| `E3_q_filial_alvo` | Filial × alvo |
| `E3_q_turno_alvo` | Turno × alvo |
| `E3_q_dia_semana_alvo` | Dia da semana × alvo |
| `E3_q_tipologia_turno_alvo` | Tipologia × turno × alvo |
| `E3_q_motivo_alvo` | Qual condição disparou o alvo (resto-ingesto, CMV ou ambos) |
| `E3_q_grupo_insumo_desvio` | Categoria de insumo × perda em R$ |
| `E3_q_desperdicio_por_pax` | Desperdício em kg, g/pax e R$/pax por filial |
| `E3_q_ranking_insumos` | Ranking de insumos críticos, com Curva ABC do desvio |
| `E3_q_ranking_sobra_limpa` | Top 10 preparações com maior sobra limpa |
| `E3_q_proteinas_tipologia` | Açougue: perda por tipologia de cliente e categoria (universo 2) |
| `E3_q_requisicoes_resumo` | Requisições e compras por tipo e unidade (universo 2) |
| `E3_q_conferencia` | Números de controle que E2, E4 e E6 devem repetir |

## Principais resultados

- **Integração:** 13 de 17 testes ok. Os 4 alertas são conhecidos da E2: o nome de Suape vem sem acento em 9 pesagens e 4 registros de CMV (os JOINs usam id_filial, e os resultados mostram o nome oficial), 3 combinações dia × filial têm pesagem mas não têm CMV, e a filial de Vitória não tem nenhum registro.
- **Alvo:** 6 de 16 linhas não conformes (37,5%). 5 por resto-ingesto acima de 35 g/pax e 1 por desvio de CMV acima de 10% (Caruaru, 04/03, 20%). Em 10 linhas o alvo foi avaliado com as duas condições; nas outras 6, só com uma.
- **Tipologia:** a cozinha satélite (Suape) tem 4 de 6 linhas não conformes e resto médio de 45,9 g/pax. A cozinha central tem 1 de 5.
- **CMV:** teórico R$ 102.025,50 × real R$ 109.563,35, desvio de R$ 7.537,85 (7,39%). Proteínas respondem por 89% da perda em R$. Hortifruti tem o maior desvio percentual (14,2%).
- **Insumos críticos:** 6 insumos formam a classe A do desvio (80% da perda), liderados por acém bovino (R$ 2.190,75) e alcatra (R$ 1.672,00).
- **Sobra limpa:** as 3 maiores sobras ligam-se a transporte ou previsão de público; 2 delas em Suape com risco térmico (< 60 °C).

## Decisões aplicadas (as mesmas da E2 e da planilha tratada)

- Os JOINs usam `id_filial` + data, nunca o nome da filial. O nome exibido é o oficial do cadastro, com acento (Cozinha Satélite Complexo Suape), como na planilha tratada.
- Turno do desperdício em minúsculas (Almoco → almoco), igual às outras fontes e à planilha tratada.
- Temperatura 0,0 °C = sem aferição → nulo. Resto g/pax recalculado de peso ÷ pax (a origem trunca).
- Desvio de CMV recalculado dos valores em R$. CMV sem turno: % do dia vale para todos os turnos; R$ rateado por pax.
- Tipologia = os 5 tipos de `tipo_operacao` do cadastro, sem reagrupar.
- Unidades das requisições: kg, un, gl. Galão não convertido em litros (volume não informado).
- `CRITICO_DESCONGELAMENTO` tratado como `acima_do_limite` de forma provisória, aguardando o CESIC.
- Registro 1 (sobra a R$ 13,50/kg contra R$ 14,00 nas demais) sinalizado em `flag_preco_fora_padrao`, sem alterar o valor.
- Nenhuma consulta lê `app_users` nem senhas do schema.sql.

## Limites

- Não há cardápio, fichas técnicas nem pax previsto nos CSVs: "pax" é o de refeições produzidas e "CMV teórico" é o CMV orçado.
- Proteínas e requisições (IND-01, HOSP-02, ESC-03, nov/2026) não têm chave comum com as filiais de PE (mar/2026) e ficam fora do alvo.
- A amostra cobre 4 dias; as leituras por dia da semana e turno noturno são indicativas.
