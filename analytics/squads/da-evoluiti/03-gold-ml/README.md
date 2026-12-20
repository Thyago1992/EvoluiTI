# Sprint 3 · 03-gold-ml: views da camada Gold e algoritmos

Views no schema `analytics` (Sprint 2), em PostgreSQL. Todas usam `CREATE OR REPLACE VIEW`.

| View | O que mostra |
| --- | --- |
| `vw_cmv_planejado_vs_real` | CMV orçado × realizado por dia × unidade × turno: desvio em R$ e %, gatilho de 10%, CMV % do faturamento e faixa oficial |
| `vw_cmv_planejado_vs_real_insumo` | O mesmo, aberto por insumo, com o FC da ficha, o FC real e a deriva |
| `vw_desperdicio_conformidade_termica` | Desperdício por tipo (kg e g por refeição servida) e conformidade térmica por dia × unidade. Regra: quente ≥ 60 °C, Hot Box ≥ 65 °C, frio ≤ 4 °C (proteínas) e ≤ 5 °C (hortifrúti) |
| `vw_curva_abc_insumos` | **Curva ABC 80/15/5** do gasto com insumos: A até 80% do acumulado, B até 95%, C o resto |
| `vw_anomalias_desperdicio` | **Detector de anomalias (Z-Score)**: `desperdicio_kg / pax` por dia × unidade, marcado quando passa de média + 2 × desvio-padrão da própria unidade |

## Como rodar

Depois da Sprint 2:

```bash
psql -d prato_certo -f analytics/squads/da-evoluiti/03-gold-ml/01_views_gold.sql
psql -d prato_certo -v ON_ERROR_STOP=1 -f analytics/squads/da-evoluiti/03-gold-ml/02_conferencia.sql
```

A conferência compara 15 números com a E3 e o painel E6 e para se algum divergir. Todos batem, por exemplo: desvio de R$ 542.417,39 (7,70%), 263 turnos acima de 10%, 77.649,1 kg de desperdício, 33,99 g de resto por refeição, 96,69% de conformidade térmica e 137 aferições fora da faixa.

## Resultados

- **Curva ABC do gasto:** as 6 proteínas são a classe A (79,75% do gasto); batata, feijão, mandioca e arroz são B (13,56%); tomate e abóbora são C (6,71%).
- **Anomalias:** 51 dias × unidade passam do limite, e caem todos nos **mesmos 12 dias atípicos** que a E5 encontrou (um a cada ~15 dias). Recife, Suape e Caruaru têm anomalia nos 12; Petrolina em 8 e Vitória em 7.
- **Regra térmica:** recalculada a partir da temperatura, dá as mesmas 3.998 aferições conformes da Gold.

## Diferença para o Z-Score do painel

O painel E6 (página Não conformes e anomalias) usa outro recorte: resto-ingesto em g/pax de cada **turno**, comparado com a mesma filial e o mesmo turno. Esta view segue a fórmula da sprint: **desperdício total** (sobra, resto e pré-preparo) por pax, por **dia × unidade**. As duas apontam os mesmos dias.

## Pendente: Previsão de Compras Sazonal

Fórmula da sprint: `(pax previsto por dia da semana × per capita × FC) − estoque válido (sem lotes vencidos)`. Falta definir com a equipe e a CESIC:

1. De onde vem o **per capita**: os dados não têm esse campo. Uma opção é `qtd_prevista_kg ÷ pax previsto` do consumo, por insumo.
2. O que é **estoque válido**: o saldo dos lotes não vencidos na foto de 14/12/2026?
