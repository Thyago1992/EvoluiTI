# E5 · Análise exploratória (EDA) · Prato Certo

Equipe EvoluiTI · base de 6 meses (18/06 a 14/12/2026)

## O que tem aqui

| Arquivo | O que é |
| --- | --- |
| `E5_eda.ipynb` | EDA nova, que lê a base da E4 (o arquivo que vale) |
| `resultados/E5_hipoteses.csv` | H1 a H6 da E1, cada uma confirmada ou descartada, com a evidência |
| `resultados/E5_bivariadas_resumo.csv` | Força da associação de cada variável com o alvo (qui-quadrado e V de Cramér) |
| `resultados/E5_dias_atipicos.csv` | Os 12 dias atípicos, com o resto médio do dia e o Z-score |
| `E5_relatorio_analitico.md` | **Relatório analítico**: os resultados do notebook em texto corrido, com os gráficos comentados |
| `resultados/figs/` | Os 5 gráficos do relatório, gravados pelo notebook |
| `EDA_Desperdicio_CMV_Pernambuco.ipynb` e `Relatorio_Analitico_...docx` | Versão anterior (16/12), mantida para histórico |

## Como rodar

Na raiz do repositório, depois de rodar a E4:

```
cd E5
jupyter nbconvert --to notebook --execute --inplace E5_eda.ipynb
```

O notebook confere a base com a E3 logo no início (2.160 turnos, 1.057 não conformes, 34,0 g, 7,7%) e, na seção 9, recalcula 18 números do painel E6. Ele para se algum não bater.

A faixa de erro de previsão, os Z-scores, as anomalias e os dias atípicos vêm prontos da base da E4 (seção 5.3 do notebook da E4), com as mesmas regras do painel.

## O que mudou em relação à versão anterior

- **Lê os dados.** A versão anterior copiava tabelas do relatório para dentro do notebook; agora tudo sai da `base_analitica.csv` e das tabelas limpas da E4.
- **g/pax pela regra da CESIC:** sempre dividido pelas refeições **servidas**, nunca pelo previsto.
- **Metas oficiais:** o CMV de 37,0% está na faixa **crítica** (acima de 36%), e 92,5% dos turnos passam a meta do contrato. A conclusão "os indicadores agregados cumprem as metas" foi retirada.
- **Hipóteses fechadas:** H1 a H6 da E1 com resultado (seção 10).
- **Correção:** a tipologia industrial tem 3 filiais (Recife, Suape e Vitória), não uma.

## Ligação com o PEA e o painel E6

Cada seção do notebook indica a pergunta do PEA (P1 a P7) e a página do painel que ela sustenta. A seção 9 confere o painel com a base da E4: os 18 números batem.

## Principais resultados

| Hipótese | Resultado |
| --- | --- |
| H1 · noite tem mais resto | **Confirmada:** ceia 100% fora da meta (48,5 g), jantar 53,3%, almoço 14,8% |
| H2 · poucos insumos explicam o desvio | **Em parte:** 6 proteínas = 76,5% do desvio em R$, mas são metade dos 12 insumos |
| H3 · Hot Box piora tudo | **Em parte:** só o risco térmico (82,3% conforme); sobra e alvo não mudam no mesmo turno |
| H4 · FC real acima da ficha | **Confirmada:** em 100% das linhas; 33,6% dos lotes do açougue acima do limite |
| H5 · erro de previsão aumenta a sobra | **Em parte:** 24,3 g na faixa de 6% ou mais, como no painel, mas 60 desses 76 turnos estão em 12 dias atípicos |
| H6 · segmento muda o alvo | **Descartada:** a diferença some dentro do mesmo turno |

**12 dias atípicos**, um a cada ~15 dias (o Z-Score da [Sprint 3](../analytics/squads/da-evoluiti/03-gold-ml/README.md), calculado sobre o desperdício total por pax, aponta os mesmos 12 dias): neles, a previsão erra mais e a sobra sobe em todas as filiais, e o almoço de Recife, Suape e Caruaru chega a ~95 g de resto por refeição. A base não diz por quê; **a confirmar com a CESIC**.

## Pontos a confirmar com a CESIC

1. O que acontece nos 12 dias atípicos.
2. O limite de perda dos embutidos (5%): todos os 39 lotes passam dele.
3. Os 150 turnos de fim de semana com menos de 150 refeições (CMV médio de 48%).
