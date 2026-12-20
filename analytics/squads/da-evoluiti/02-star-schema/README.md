# Sprint 2 · 02-star-schema: Star Schema `analytics` no PostgreSQL

O modelo estrela da camada Gold, no schema `analytics` do PostgreSQL, com SQL idempotente.

| Arquivo | O que faz |
| --- | --- |
| `01_analytics_schema.sql` | `CREATE SCHEMA IF NOT EXISTS analytics` e as 11 tabelas com `CREATE TABLE IF NOT EXISTS`, chaves primárias, chaves estrangeiras e índices |
| `02_carga_gold.sql` | Lê os CSVs de `E6/dados_gold/` numa área temporária e grava com `INSERT ... ON CONFLICT DO UPDATE`. Termina mostrando as linhas por tabela |

## Tabelas

| Tabela | Tipo | Uma linha por | Linhas |
| --- | --- | --- | --- |
| `dim_unidade` | dimensão | filial, com segmento, unidade ERP (IND-01, HOSP-02, ESC-03), Hot Box e meta de CMV | 5 |
| `dim_receita` | dimensão | prato principal (id 0 = pré-preparo) | 11 |
| `dim_tempo` | dimensão | dia, de 18/06 a 14/12/2026 | 180 |
| `dim_turno` | dimensão | almoço, jantar, ceia | 3 |
| `dim_insumo` | dimensão | insumo do CMV | 12 |
| `fato_cardapio` | fato | dia × filial × turno, com o alvo `dia_nao_conforme` | 2.160 |
| `fato_desperdicio` | fato | pesagem da balança | 4.860 |
| `fato_termometria` | fato | aferição de temperatura | 4.140 |
| `fato_consumo` | fato | insumo × dia × filial × turno | 8.640 |
| `fato_proteinas` | fato | lote processado no açougue | 436 |
| `fato_estoque` | fato | lote em estoque em 14/12/2026 | 130 |

As seis tabelas pedidas na sprint são `dim_unidade`, `dim_receita`, `dim_tempo`, `fato_cardapio`, `fato_desperdicio` e `fato_termometria`. As outras cinco alimentam o painel.

## Como rodar

Na raiz do repositório, com um banco `prato_certo` criado:

```bash
psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/01_analytics_schema.sql
psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/02_carga_gold.sql
```

Pode rodar as duas quantas vezes quiser: a segunda execução não duplica nada. Testado no PostgreSQL 16.

## Medallion: de onde vêm os dados

| Camada | Onde está |
| --- | --- |
| Bronze | `bronze_*` no `E3/E3_consultas_prato_certo.sql`: os 8 CSVs como vieram |
| Silver | `silver_*` no mesmo SQL: a camada de qualidade (duplicadas, turnos, datas, sinais, unidades) |
| Gold | `E6/E6_gold.sql` monta as 11 tabelas e grava os CSVs; esta pasta as publica no PostgreSQL |

A Bronze e a Silver rodam no DuckDB. O PostgreSQL recebe só a Gold, que é o que o painel e as views da Sprint 3 usam.

## Pendente: Kardex (`stock_movements`)

A sprint pede o consumo real diário por unidade a partir do Kardex. A tabela `stock_movements` existe no `schema.sql`, mas nenhum CSV traz movimentações. Falta decidir com a equipe se o consumo real diário sai do `fato_consumo` (quantidade real por insumo, dia e unidade ERP) ou se haverá um arquivo de movimentações.
