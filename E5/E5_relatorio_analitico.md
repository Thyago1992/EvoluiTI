# Relatório analítico da E5 · Prato Certo

**Análise exploratória do desperdício e do CMV**
Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · Equipe EvoluiTI · 20/12/2026

| | |
| --- | --- |
| Base | 6 meses (18/06 a 14/12/2026) · 180 dias · 5 filiais · 2.160 turnos |
| Fonte | Base analítica e tabelas limpas da E4 (`E4/dados_tratados/`) |
| Notebook | [`E5_eda.ipynb`](E5_eda.ipynb): todos os números e gráficos deste relatório saem dele |

> O relatório e o notebook de 16/12/2026 ficam na pasta como histórico. Esta versão lê a base da E4, usa as metas oficiais da CESIC e fecha as hipóteses da E1.

## Sumário

1. [Sumário executivo](#1-sumário-executivo)
2. [Base e método](#2-base-e-método)
3. [Indicadores × metas oficiais](#3-indicadores--metas-oficiais)
4. [Comparações no tempo](#4-comparações-no-tempo)
5. [Onde os turnos ficam fora da meta](#5-onde-os-turnos-ficam-fora-da-meta)
6. [Previsão de pax × sobra limpa](#6-previsão-de-pax--sobra-limpa)
7. [Pré-preparo, fator de correção e açougue](#7-pré-preparo-fator-de-correção-e-açougue)
8. [Anomalias e dias atípicos](#8-anomalias-e-dias-atípicos)
9. [Temperatura e Hot Box (RDC 216)](#9-temperatura-e-hot-box-rdc-216)
10. [Hipóteses da E1](#10-hipóteses-da-e1)
11. [Conferência com o painel E6](#11-conferência-com-o-painel-e6)
12. [Limitações](#12-limitações)
13. [Conclusões e próximos passos](#13-conclusões-e-próximos-passos)

---

## 1. Sumário executivo

Quase metade dos turnos (**1.057 de 2.160, ou 48,9%**) fica fora da meta: resto no prato acima de 35 g por refeição servida ou desvio de CMV do turno acima de 10%. Na média do período, o resto (34,0 g) e o desvio (7,7%) ficam dentro das metas, mas a média esconde onde está o problema.

- **O turno é o fator mais forte:** a ceia fica fora da meta em 100% dos turnos (48,5 g de resto), o jantar em 53,3% e o almoço em 14,8%.
- **O CMV está na faixa crítica:** 37,0% do faturamento (acima de 36%), e 92,5% dos turnos passam a meta do contrato da filial.
- **A ficha técnica subestima a perda:** o fator de correção real passa o da ficha em 100% das 8.640 linhas de consumo; 6 proteínas concentram 76,5% do desvio em R$.
- **12 dias atípicos**, um a cada ~15 dias, concentram o erro de previsão e a sobra; neles o almoço de Recife, Suape e Caruaru chega a ~95 g de resto.
- **A Hot Box é o ponto fraco da RDC 216:** 82,3% de conformidade, contra cerca de 99% nos demais equipamentos.

| Indicador | Resultado | Leitura |
| --- | --- | --- |
| Turnos não conformes | 1.057 (48,9%) | 794 só pelo resto · 142 só pelo CMV · 121 pelos dois |
| Resto-ingesto | 34,0 g por refeição servida | Meta até 35 g · 42,4% dos turnos acima |
| Desvio de CMV | 7,7% (R$ 542.417) | Gatilho de 10% · 263 turnos (12,2%) acima |
| CMV % do faturamento | 37,0% | Faixa crítica (acima de 36%) |
| Margem bruta | 63,0% | Faixa verde (acima de 55%); só desconta o CMV |
| Conformidade térmica | 96,7% | Hot Box: 82,3% |

## 2. Base e método

A unidade de análise é o turno (dia × filial × turno). Todo o notebook lê a base analítica da E4, que repete os números da E3 coluna por coluna; nada é digitado à mão. As medidas por refeição usam as **refeições servidas** (regra da CESIC), e as metas e faixas vêm do `gastrocore_schema.json` 2.2.0 e das respostas da CESIC de 16/12/2026.

Associações entre categorias usam qui-quadrado e V de Cramér (0 = nenhuma, 1 = total); proporções usam intervalo de Wilson de 95%; correlações usam Pearson e Spearman. Para separar efeitos que se misturam (como filial e turno), as comparações são refeitas dentro do mesmo turno.

> Os resultados mostram **associação, não causa**. Os turnos de um mesmo dia e filial não são independentes, então os p-valores podem ser otimistas.

## 3. Indicadores × metas oficiais

| Indicador | Resultado | Meta oficial | Situação |
| --- | --- | --- | --- |
| Resto-ingesto | 34,0 g/pax | até 35 g | Dentro na média; 42,4% dos turnos acima |
| Desvio de CMV | 7,7% | até 10% | Dentro na média; 12,2% dos turnos acima |
| CMV % do faturamento | 37,0% | até 32% saudável · acima de 36% crítico | **Crítico**; 1.452 turnos no vermelho |
| Margem bruta | 63,0% | acima de 55% verde | Verde em 2.077 turnos |
| Turnos acima da meta de CMV do contrato | 92,5% | — | Todas as filiais acima |

> O roteiro cita 25% entre as metas de comparação, e o relatório anterior usava essa meta de margem para concluir que os indicadores agregados cumpriam as metas. As faixas oficiais que a CESIC passou depois (CMV acima de 36% é crítico) mostram o contrário para o CMV.

## 4. Comparações no tempo

A não conformidade é estável: fica entre 47,6% e 49,7% em todos os meses (diferença não significativa, p = 0,99) e não tem tendência semanal (Spearman = −0,08). O padrão por turno se repete em todo mês. Os picos do resto aparecem em dias isolados (seção 8).

| Mês | Turnos | % não conforme | Resto (g/pax) | Desvio de CMV |
| --- | --- | --- | --- | --- |
| Junho (parcial, desde 18/06) | 156 | 49,4% | 33,5 | 7,7% |
| Julho | 372 | 49,7% | 33,1 | 7,8% |
| Agosto | 372 | 48,1% | 34,5 | 7,7% |
| Setembro | 360 | 47,8% | 34,5 | 7,5% |
| Outubro | 372 | 49,7% | 34,6 | 7,8% |
| Novembro | 360 | 49,7% | 33,9 | 7,8% |
| Dezembro (parcial, até 14/12) | 168 | 47,6% | 33,0 | 7,4% |

![Resto por semana](resultados/figs/01_resto_semanal.png)

*Figura 1 · Resto por semana: sem tendência, com picos em semanas isoladas.*

## 5. Onde os turnos ficam fora da meta

| Variável | V de Cramér | Leitura |
| --- | --- | --- |
| Turno | 0,68 | Ceia 100% · jantar 53,3% · almoço 14,8% |
| Prato principal | 0,68 | Mesma informação do turno: cada prato sai em um único turno |
| Filial | 0,19 | Vem dos turnos que cada filial serve |
| Tipologia (segmento) | 0,14 | Some dentro do mesmo turno (p > 0,2) |
| Faixa de erro de pax | 0,14 | Vem dos 12 dias atípicos (seção 6) |
| Recebe Hot Box | 0,12 | Some dentro do mesmo turno (p > 0,4) |
| Dia da semana · fim de semana | 0,05 · 0,01 | Sem associação |

![Não conformes por turno](resultados/figs/02_nao_conforme_turno.png)

*Figura 2 · % não conforme por turno e por tipologia dentro de cada turno.*

| Filial | Segmento | Hot Box | Resto (g/pax) | CMV % × meta | % não conforme |
| --- | --- | --- | --- | --- | --- |
| Suape | industrial | sim | 35,6 | 37,5% × 34,0% | 56,7% |
| Vitória | industrial | sim | 33,9 | 37,0% × 33,5% | 55,6% |
| Petrolina | hospitalar | não | 33,9 | 38,3% × 35,0% | 54,8% |
| Recife | industrial | não | 33,3 | 35,7% × 32,5% | 37,2% |
| Caruaru | escolar | não | 33,2 | 36,6% × 33,0% | 33,6% |

As três filiais com mais turnos fora da meta são as que servem ceia (Suape, Vitória e Petrolina). Comparando dentro do mesmo turno, a diferença entre segmentos e entre filiais com e sem Hot Box deixa de ser significativa. A tipologia industrial tem três filiais (Recife, Suape e Vitória).

## 6. Previsão de pax × sobra limpa

A previsão erra para cima em 3,4% em média. Na faixa de erro de 6% ou mais (76 turnos), a sobra limpa vai a **24,3 g por refeição**, contra 15 a 16 g nas demais faixas: o mesmo número do painel E6.

| Faixa de erro de previsão | Turnos | Sobra (g/pax) | % não conforme |
| --- | --- | --- | --- |
| Menos de 2% | 681 | 15,2 | 46,0% |
| 2% a 4% | 690 | 15,6 | 47,8% |
| 4% a 6% | 713 | 15,9 | 49,1% |
| **6% ou mais** | **76** | **24,3** | **84,2%** |

Mas **60 desses 76 turnos caem nos 12 dias atípicos**. Fora desses dias, a correlação entre erro e sobra cai de 0,43 para 0,11 e a sobra fica entre 15,0 e 15,7 g em todas as faixas. Errar a previsão custa sobra, mas o erro grande se concentra em poucos dias.

![Erro de previsão × sobra](resultados/figs/03_erro_pax_sobra.png)

*Figura 3 · Erro de previsão × sobra limpa, com e sem os 12 dias atípicos (vermelho).*

## 7. Pré-preparo, fator de correção e açougue

O pré-preparo registrado é só de guarnição (limpeza e descasque), em Recife, Caruaru e Petrolina: 10,5 t e R$ 57,7 mil no período.

O **fator de correção real passa o da ficha em 100% das linhas**, em todas as categorias (1,16 na ficha contra 1,25 no real, em média). Hortifrúti e grãos erram mais em % (cerca de 9%), mas as 6 proteínas são a classe A e somam 76,5% do desvio em R$.

| Categoria | FC ficha → real | Desvio % | Parte do desvio |
| --- | --- | --- | --- |
| Proteína de ave | 1,14 → 1,23 | 7,5% | 25,9% |
| Proteína bovina | 1,22 → 1,31 | 7,4% | 25,7% |
| Hortifrúti | 1,25 → 1,36 | 9,0% | 15,6% |
| Peixe | 1,08 → 1,16 | 7,2% | 12,5% |
| Suína | 1,12 → 1,20 | 7,2% | 12,5% |
| Grãos e cereais | 1,00 → 1,09 | 9,1% | 7,9% |

No açougue, a perda média é de 21,2% do peso bruto e 33,6% dos 432 lotes válidos passam do limite. Os **embutidos** são o caso extremo: 39 de 39 lotes acima, com perda de 17,4% para um limite de 5%, o que sugere limite mal cadastrado.

![FC e açougue](resultados/figs/04_fc_acougue.png)

*Figura 4 · Fator de correção da ficha × real e perda no açougue × limite.*

## 8. Anomalias e dias atípicos

Comparando o resto médio de cada dia com os 180 dias, **12 dias** ficam mais de 2 desvios-padrão acima (Z entre 3,2 e 4,0), um a cada ~15 dias: 27/06, 12/07, 26/07, 10/08, 24/08, 07/09, 22/09, 07/10, 22/10, 06/11, 22/11 e 06/12. O 13º dia mais alto tem Z de apenas 0,15.

| Recorte | Resto (g/pax) | Sobra (g/pax) | Erro de pax | % não conforme |
| --- | --- | --- | --- | --- |
| Almoço · outros dias | 28,8 | 15,4 | 3,0% | 11,3% |
| **Almoço · dias atípicos** | **73,7** | **24,2** | **7,6%** | **63,3%** |
| Jantar · outros dias | 34,7 | 15,3 | 3,1% | 53,0% |
| **Jantar · dias atípicos** | **34,7** | **24,2** | **8,1%** | **58,3%** |
| Ceia · outros dias | 48,5 | 15,3 | 3,1% | 100% |
| **Ceia · dias atípicos** | **48,0** | **23,6** | **6,4%** | **100%** |

Nesses dias, em todos os turnos, a previsão erra mais e a sobra sobe de 15 para 24 g. O resto, porém, só dispara no almoço de Recife, Suape e Caruaru (cerca de 95 g, contra 29 g nos outros dias). A base não tem campo que explique esses dias: **a causa precisa ser confirmada com a CESIC**.

![Resto por dia](resultados/figs/05_resto_por_dia.png)

*Figura 5 · Resto médio por dia: 12 picos isolados (vermelho).*

Comparando cada turno com o normal da mesma filial e do mesmo turno (a regra do painel E6), há 36 anomalias de resto (exatamente os 12 almoços atípicos de Recife, Suape e Caruaru, de 84,3 a 107,8 g) e 30 de desvio de CMV; todas já estão entre os não conformes. O Z-Score da [Sprint 3](../analytics/squads/da-evoluiti/03-gold-ml/README.md), calculado sobre o desperdício total por pax e por dia × unidade, aponta os mesmos 12 dias.

Há ainda um subgrupo pequeno: 150 turnos de fim de semana com menos de 150 refeições (ceia de Suape e de Vitória e jantar de Caruaru) têm CMV médio de 48%, porque o custo cai menos que o faturamento quando o público é pequeno.

## 9. Temperatura e Hot Box (RDC 216)

Balcões, caldeirões e câmaras ficam perto de 99% de conformidade. A expedição em Hot Box fica em **82,3%** (538 expedições), e quanto mais longa a rota, mais fria a comida chega (correlação de −0,53). Todas as 274 pesagens de sobra abaixo de 60 °C vêm de refeições transportadas; no grão do turno, são 275 turnos em risco térmico.

## 10. Hipóteses da E1

| Hipótese | Resultado | Evidência |
| --- | --- | --- |
| H1 · Turnos noturnos têm mais resto | ✅ Confirmada | Ceia 48,5 g e 100% não conforme; jantar 34,7 g e 53,3%; almoço 31,4 g e 14,8% |
| H2 · Poucos insumos explicam ~80% do desvio | 🟡 Em parte | 6 proteínas = 76,5% do desvio, mas são 6 de 12 insumos, não 15% a 20% |
| H3 · Hot Box piora sobra, temperatura e alvo | 🟡 Em parte | Só o risco térmico se sustenta; sobra (15,8 × 15,9 g) e alvo não mudam no mesmo turno |
| H4 · FC real acima da ficha | ✅ Confirmada | Em 100% das 8.640 linhas; 33,6% dos lotes do açougue acima do limite |
| H5 · Erro de previsão aumenta a sobra | 🟡 Em parte | 24,3 g na faixa de 6% ou mais, mas 60 dos 76 turnos estão nos 12 dias atípicos |
| H6 · O segmento muda o alvo | ❌ Descartada | 33,6% a 54,8%, mas a diferença some dentro do mesmo turno |

## 11. Conferência com o painel E6

A seção 9 do notebook recalcula 18 números do painel a partir da base da E4, e todos batem, entre eles: 48,9% de turnos não conformes, R$ 542.417 de desvio, 263 turnos acima de 10%, 275 turnos em risco térmico, 76 turnos com erro de 6% ou mais, 24,3 g de sobra nessa faixa, 137 aferições fora da faixa, 36 e 30 anomalias e o maior Z de +4,5.

## 12. Limitações

- **Associação, não causa.** Turno e prato se confundem, e a ceia só existe em 3 filiais (Suape, Vitória e Petrolina).
- **Seis meses**, com junho e dezembro parciais: não separam sazonalidade de tendência.
- **Poucas filiais por segmento:** escolar e hospitalar têm uma filial cada.
- **Dias atípicos sem explicação na base:** não há campo de evento.
- **Pré-preparo** registrado só para guarnição em 3 filiais; **termometria** sem turno.
- **42 valores pendentes** com a CESIC ficam fora das médias. Os dados são **sintéticos**.

## 13. Conclusões e próximos passos

1. **Ceia e jantar primeiro:** porção e cardápio noturno explicam a maior parte dos turnos fora da meta.
2. **Prever melhor os 12 dias atípicos:** é neles que o erro de previsão vira sobra e o almoço de 3 filiais passa de 90 g.
3. **Revisar as fichas técnicas:** começar pelas 6 proteínas da classe A.
4. **Cadeia quente da Hot Box:** limitar o tempo de rota e pré-aquecer as caixas de Suape e Vitória.
5. **Validar com a CESIC:** a causa dos dias atípicos, o limite de perda dos embutidos e os 150 turnos pequenos de fim de semana.
6. **Módulo 7:** comparar o modelo com a linha de base "ceia = não conforme", usando a base modelável da E4.
