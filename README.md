# 🍽️ EvoluiTI · Prato Certo

Análise de dados de desperdício e custo de insumos em refeições coletivas, desenvolvida no **Projeto Integrador APONTI** para o desafio **CESIC Tecnologias / GastroCore ERP**.

![Status](https://img.shields.io/badge/status-E1%20a%20E6%20entregues-brightgreen)
![Base](https://img.shields.io/badge/base-6%20meses-blue)
![SQL](https://img.shields.io/badge/SQL-DuckDB-FFF000?logo=duckdb&logoColor=black)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-analytics-4169E1?logo=postgresql&logoColor=white)
![Python](https://img.shields.io/badge/Python-pandas-3776AB?logo=python&logoColor=white)
![Excel](https://img.shields.io/badge/Excel-explora%C3%A7%C3%A3o-217346?logo=microsoftexcel&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-painel-F2C811?logo=powerbi&logoColor=black)

## 🎯 Sobre o Projeto

A **Bondegusto**, cliente piloto do GastroCore ERP, serve refeições em **5 filiais de Pernambuco**, nos segmentos industrial, hospitalar e escolar. Duas perdas corroem o resultado:

- 🗑️ **Desperdício:** sobra limpa que não foi servida, aparas do pré-preparo e resto devolvido no prato.
- 💸 **Desvio do CMV:** consumo real de insumos acima do previsto na ficha técnica.

As perdas são pesadas e registradas, mas ninguém sabe **onde nascem**. Este projeto responde a essa pergunta e permite:

- ✅ Medir o resto-ingesto e o desvio de CMV de cada turno
- ✅ Marcar os turnos não conformes com uma regra única (o alvo)
- ✅ Comparar filiais, turnos, segmentos, meses e dias da semana
- ✅ Ranquear os insumos e pratos que mais pesam nas perdas (Curva ABC)
- ✅ Avaliar o efeito do transporte em Hot Box e a conformidade térmica
- ✅ Auditar e tratar a qualidade dos dados de origem, com log de cada correção

## ❓ Pergunta, Alvo e Grão

**Pergunta principal:** quais padrões de consumo, cardápios e tipologias de cozinha mais geram desvio no CMV e descarte excessivo?

**Perguntas secundárias:**

- ✅ O erro entre pax previsto e pax servido se associa a mais sobra?
- ✅ Quais insumos concentram as perdas (Curva ABC)?
- ✅ Há picos por turno, dia da semana, filial ou segmento?
- ✅ A Hot Box se associa a mais sobra e risco térmico?

**Grão:** uma linha por **dia × filial × turno** (almoço, jantar, ceia), tendo o cardápio como base: **2.160 turnos** em 180 dias.

**Alvo:**

```
dia_nao_conforme = 1  quando  resto-ingesto > 35 g por refeição SERVIDA
                         OU   desvio de CMV do turno > 10%
dia_nao_conforme = 0  caso contrário
```

> Basta uma das condições. Um turno sem uma das medidas é avaliado só pela outra, porque falta de lançamento não é zero.

### Hipóteses

| #  | Hipótese                                                        |
|----|-----------------------------------------------------------------|
| H1 | Turnos noturnos (jantar e ceia) desperdiçam mais que o almoço   |
| H2 | Poucos insumos, sobretudo proteínas, explicam ~80% do desvio    |
| H3 | Filiais com Hot Box têm mais sobra, risco térmico e não conformidade |
| H4 | O fator de correção real fica acima do fator da ficha técnica   |
| H5 | Erro de previsão de pax se associa a mais sobra limpa           |
| H6 | O segmento muda a taxa de não conformidade                      |

> Todas medem **associação, não causa**.

## 🏢 Filiais

| Filial                          | Código     | Segmento   | Unidade ERP | Recebe Hot Box |
|---------------------------------|------------|------------|-------------|----------------|
| Cozinha Central Recife Antigo   | FIL-REC-01 | industrial | IND-01      | ❌             |
| Cozinha Satélite Complexo Suape | FIL-SUA-02 | industrial | IND-01      | ✅             |
| Unidade Polo Caruaru            | FIL-CAR-03 | escolar    | ESC-03      | ❌             |
| Unidade Vale Petrolina          | FIL-PET-04 | hospitalar | HOSP-02     | ❌             |
| Refeitório Industrial Vitória   | FIL-VIT-05 | industrial | IND-01      | ✅             |

## 📊 Principais Resultados

| Indicador               | Resultado                                                              |
|-------------------------|------------------------------------------------------------------------|
| Turnos não conformes    | **1.057 de 2.160 (48,9%)**: 794 só resto, 142 só CMV, 121 os dois      |
| Por turno               | ceia **100%** · jantar 53,3% · almoço 14,8%                            |
| Por segmento            | hospitalar 54,8% · industrial 50,8% · escolar 33,6%                    |
| Hot Box                 | com 56,2% · sem 43,7%                                                  |
| Resto-ingesto médio     | 33,99 g por refeição servida (915 turnos acima de 35 g)                |
| CMV teórico × real      | R$ 7.045.253,47 × R$ 7.587.670,86 · **desvio de 7,70%**                |
| Turnos com desvio > 10% | 263                                                                    |
| CMV % do faturamento    | **37,0%** (faixa crítica) · todas as filiais acima da meta contratual  |
| Margem bruta            | 63,0%                                                                  |
| Desperdício total       | 77.649,1 kg                                                            |
| Conformidade térmica    | 96,7% no geral · 82,3% na expedição em Hot Box                         |

### 💡 Leitura rápida

- ✅ **O turno é o fator mais forte:** a ceia passa da meta em todos os turnos (48,5 g por refeição).
- ✅ **Proteínas** respondem por 76,6% da perda em R$ do CMV.
- ✅ **Erro de pax ≥ 6%** vem com 24,3 g de sobra por refeição, contra 15 a 16 g nos demais, mas 60 desses 76 turnos caem em **12 dias atípicos** (um a cada ~15 dias).
- ✅ **A ficha técnica subestima a perda:** o fator de correção real passa o da ficha em todos os 12 insumos.
- ✅ **O desvio de CMV quase não varia** (7,4% a 7,9%): quem move o alvo é o resto-ingesto.

## 📦 Entregas

| #  | Entrega                          | Ferramenta     | Pasta                                            | Status                       |
|----|----------------------------------|----------------|--------------------------------------------------|------------------------------|
| E1 | Compreensão do negócio           | Markdown / PDF | [`E1/`](E1/)                                     | ✅ Base de 6 meses           |
| E2 | Exploração e qualidade dos dados | Excel          | [`E2/`](E2/)                                     | ✅ Base de 6 meses           |
| E3 | Integração e consultas           | SQL (DuckDB)   | [`E3/`](E3/)                                     | ✅ Base de 6 meses           |
| E4 | Preparação das bases             | Python/Jupyter | [`E4/`](E4/)                                     | ✅ Base de 6 meses           |
| E5 | Análise exploratória (EDA)       | Python         | [`E5/`](E5/)                                     | ✅ Base de 6 meses           |
| E6 | Painel para a diretoria          | Power BI       | [`E6/`](E6/)                                     | ✅ 8 páginas, 106 medidas    |

## 🗂 Sprints do squad

As entregas E1 a E6 seguem o roteiro do APONTI. As sprints da CESIC ficam em `analytics/squads/da-evoluiti/`:

| Sprint | Pasta | O que tem | Situação |
|--------|-------|-----------|----------|
| 1 · Diagnóstico, Dicionário e Data Quality Gate | [`01-quality/`](analytics/squads/da-evoluiti/01-quality/) | `dq_gate.py` com PB ≥ PL, FC ≥ 1, vencidos, ruptura e chaves órfãs; dicionário em `Dicionário de Dados do GastroCore.md` | ✅ |
| 2 · Medallion e Star Schema | [`02-star-schema/`](analytics/squads/da-evoluiti/02-star-schema/) | Schema `analytics` no PostgreSQL, idempotente (`IF NOT EXISTS` e `ON CONFLICT`) | ✅ · Kardex pendente |
| 3 · Gold, Views e Algoritmos | [`03-gold-ml/`](analytics/squads/da-evoluiti/03-gold-ml/) | `vw_cmv_planejado_vs_real`, desperdício e conformidade térmica, Curva ABC 80/15/5, Z-Score | ✅ · previsão de compras pendente |
| 4 · BI Executivo e Demo Day | [`04-bi/`](analytics/squads/da-evoluiti/04-bi/) | Painel Power BI da E6, como ligá-lo ao schema `analytics` e o [pitch do projeto](analytics/squads/da-evoluiti/04-bi/EvoluiTI_Pitch_FAP2026.pdf) | ✅ · plano de economia pendente |

## 🛠 Tecnologias Utilizadas

### Análise e Dados

- ✅ DuckDB 1.1+ (testado em 1.1.3 e 2.0.1): Bronze, Silver e Gold da E3 e da E6
- ✅ PostgreSQL 14+ (testado no 16): schema `analytics` e views das Sprints 2 e 3
- ✅ Python 3 com pandas e NumPy
- ✅ SciPy (testes estatísticos da E5)
- ✅ Jupyter Notebook
- ✅ Matplotlib
- ✅ Microsoft Excel (fórmulas, tabelas dinâmicas e gráficos)
- ✅ Power BI (E6)

### Fontes

- ✅ 8 CSVs do Portal APONTI (18/06 a 14/12/2026)
- ✅ `schema.sql` v0.4.0 (PostgreSQL / Supabase, 15 tabelas)
- ✅ `gastrocore_schema.json` 2.2.0

### Metodologia

- ✅ Arquitetura Medallion: bronze → qualidade (silver) → camada Gold em modelo estrela (E6), publicada no schema `analytics` do PostgreSQL (Sprint 2)
- ✅ Sprints da CESIC organizadas em `analytics/squads/da-evoluiti/`, com branches `sprint-<S>/da-evoluiti/<tema>`
- ✅ CRISP-DM nas etapas E1 a E6

## 🏗 Estrutura do Repositório

```
EvoluiTI/
├── README.md
├── Dicionário de Dados do GastroCore.md   # Diagnóstico do modelo: 15 tabelas, 211 campos
├── gastrocore_consolidado_tratado.xlsx    # 8 CSVs tratados, com legenda e log
├── dados_brutos/                          # Base de 6 meses: os 8 CSVs originais e o gastrocore_schema.json 2.2.0
│
├── E1/                                    # Compreensão do negócio
├── E2/                                    # Exploração em Excel
│   └── E2_exploracao.xlsx
├── E3/                                    # SQL + 22 resultados em CSV
│   ├── E3_consultas_prato_certo.sql
│   └── resultados_csv/
├── E4/                                    # Notebook de preparação
│   ├── E4_preparacao.ipynb
│   ├── dicionario_dados.md
│   └── dados_tratados/                    # Bases analítica e modelável, 8 tabelas limpas e log
├── E5/                                    # Análise exploratória (EDA)
│   ├── E5_eda.ipynb                       # EDA que lê a base da E4 (versão que vale)
│   ├── E5_relatorio_analitico.md          # Relatório analítico com os gráficos comentados
│   ├── resultados/                        # Hipóteses, bivariadas, dias atípicos e figs/ (gráficos)
│   └── EDA_... .ipynb e Relatorio_... .docx  # Versão anterior, mantida para histórico
├── E6/                                    # Painel Power BI
│   ├── E6_Prato_Certo.pbix
│   ├── E6_gold.sql                        # Camada Gold: 5 dimensões e 6 fatos
│   ├── dados_gold/                        # As 11 tabelas Gold em CSV
│   ├── E6_modelo.tmdl · E6_alertas.tmdl   # Medidas DAX e relacionamentos
│   ├── E6_medidas_dax.md                  # As 106 medidas documentadas
│   ├── E6_relatorio_painel.pdf            # Relatório didático do painel
│   └── E6_PEA_Prato_Certo.pdf             # Planejamento Estratégico - Analytics
│
├── docs/                                  # Base da Sprint 1 (5 CSVs), schema.sql e schema JSON
└── analytics/squads/da-evoluiti/
    ├── 01-quality/                        # Sprint 1: EDA de qualidade e Data Quality Gate (dq_gate.py)
    ├── 02-star-schema/                    # Sprint 2: schema analytics no PostgreSQL
    ├── 03-gold-ml/                        # Sprint 3: views, Curva ABC e Z-Score
    └── 04-bi/                             # Sprint 4: pitch, painel e conexão ao analytics
```

## 🗄 Os Dados

> ⚠️ Os dados são **sintéticos**: imitam a operação real, mas não pertencem a clientes.

Os 8 CSVs abaixo e o `gastrocore_schema.json` 2.2.0 estão em [`dados_brutos/`](dados_brutos/), exatamente como vieram do Portal APONTI. Nenhum script altera esses arquivos (a E4 confere o hash SHA-256 no início e no fim).

| CSV                                     | Linhas | O que guarda                                                   |
|-----------------------------------------|--------|----------------------------------------------------------------|
| `gastrocore_filiais_pe.csv`             | 5      | Cadastro, segmento, unidade ERP, preço por pax, meta de CMV    |
| `gastrocore_cardapios_faturamento.csv`  | 2.160  | Cardápio por turno, pax previsto e servido, faturamento        |
| `gastrocore_desperdicio_rdc216.csv`     | 4.860  | Pesagens de sobra limpa, resto-ingesto e pré-preparo           |
| `gastrocore_consumo_cmv.csv`            | 8.640  | CMV orçado × realizado por insumo e turno                      |
| `gastrocore_processamento_proteinas.csv`| 436    | Açougue: pesos, perdas e fator de correção                     |
| `gastrocore_requisicoes_compras.csv`    | 436    | Requisições D-1, transferências e compras                      |
| `gastrocore_estoque_lotes.csv`          | 130    | Estoque por lote, validade e status FEFO                       |
| `gastrocore_termometria_rdc216.csv`     | 4.140  | Temperaturas de balcão, câmaras e Hot Box                      |

> Contagens sem as 17 linhas duplicadas que vieram na origem.

### Relacionamentos

```
desperdicio, consumo_cmv, cardapios, termometria  →  filiais (id_filial)
desperdicio + consumo_cmv  →  cardapios (id_filial + data + turno)
filiais.codigo_erp_unidade →  kitchen_units.code (IND-01, HOSP-02, ESC-03)
```

## 🚀 Como Executar

### Pré-requisitos

- **SQL (E3):** DuckDB 1.1 ou superior, na linha de comando ou no DBeaver
- **Python (E4, E5 e Sprint 1):** Python 3 e `pip`
- **Power BI (E6):** Power BI Desktop (Windows)
- **Sprints 2 e 3:** PostgreSQL 14 ou superior (testado no 16) e `psql`

### 1. Clone o repositório

```bash
git clone https://github.com/Thyago1992/EvoluiTI.git
cd EvoluiTI
```

### 2. Rode o SQL da E3

Os 8 CSVs originais da base de 6 meses já estão em `dados_brutos/`. Na raiz do repositório:

```bash
mkdir -p dados_tratados
duckdb prato_certo.duckdb < E3/E3_consultas_prato_certo.sql
```

No Windows (PowerShell):

```powershell
mkdir dados_tratados
Get-Content E3\E3_consultas_prato_certo.sql | duckdb prato_certo.duckdb
```

- ⏱️ Leva cerca de 3 segundos
- 📁 Os 22 resultados são gravados em `dados_tratados/`
- 📁 As cópias versionadas estão em `E3/resultados_csv/`

### 3. Rode o notebook da E4

Também lê `dados_brutos/`:

```bash
pip install pandas numpy jupyter
jupyter nbconvert --to notebook --execute --inplace E4/E4_preparacao.ipynb
```

- ⏱️ Leva poucos segundos
- 📁 As bases analítica e modelável, as 8 tabelas limpas, o dicionário e o log vão para `E4/dados_tratados/`
- ✅ O notebook confere que chega nos mesmos números da E3 e para se algo divergir

### 4. Rode a EDA da E5

Depois da E4:

```bash
pip install pandas numpy scipy matplotlib jupyter
jupyter nbconvert --to notebook --execute --inplace E5/E5_eda.ipynb
```

- 📓 Lê a base analítica e as tabelas limpas da E4; nada é digitado à mão
- ✅ Confere a base com a E3 e 18 números do painel E6, e para se algo divergir
- 📁 Grava as hipóteses, as bivariadas e os dias atípicos em `E5/resultados/`

### 5. Gere a camada Gold e abra o painel da E6

Depois da E3, no mesmo banco:

```bash
mkdir -p dados_gold
duckdb prato_certo.duckdb < E6/E6_gold.sql
```

- 📁 As 11 tabelas saem em `dados_gold/` (cópias versionadas em `E6/dados_gold/`)
- ✅ O script confere 17 totais contra a E3
- 📊 Abra o `E6/E6_Prato_Certo.pbix` no Power BI Desktop (Windows) e siga a seção 0 do [README da E6](E6/README.md)

### 6. Rode as sprints do squad

```bash
python analytics/squads/da-evoluiti/01-quality/dq_gate.py                       # Sprint 1: Data Quality Gate
createdb prato_certo
psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/01_analytics_schema.sql
psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/02_carga_gold.sql    # Sprint 2
psql -d prato_certo -f analytics/squads/da-evoluiti/03-gold-ml/01_views_gold.sql
psql -d prato_certo -f analytics/squads/da-evoluiti/03-gold-ml/02_conferencia.sql       # Sprint 3
```

- ✅ A conferência da Sprint 3 compara 15 números com a E3 e o painel e para se algum divergir

### 7. Rode a EDA de qualidade da Sprint 1

```bash
pip install pandas matplotlib
python analytics/squads/da-evoluiti/01-quality/eda_01_quality.py
```

### 💡 Abrindo os CSVs no Excel

Use **Dados > Obter Dados > De Texto/CSV** para manter os acentos (UTF-8, vírgula como separador, ponto como decimal). O Power BI lê os arquivos direto.

## 🔍 Resultados da E3

| CSV                              | Pergunta que responde                                  |
|----------------------------------|--------------------------------------------------------|
| `E3_vw_dia_filial_turno`         | **Visão principal:** os 2.160 turnos com todos os indicadores e o alvo |
| `E3_q_integracao`                | As 8 fontes cruzam? (23 testes)                        |
| `E3_q_qualidade`                 | O que a camada de qualidade corrigiu                   |
| `E3_q_turno_alvo`                | Turno × alvo                                           |
| `E3_q_tipologia_alvo`            | Segmento × alvo                                        |
| `E3_q_filial_alvo`               | Filial × alvo, com CMV % contra a meta                 |
| `E3_q_mes_alvo`                  | Tendência nos 6 meses                                  |
| `E3_q_dia_semana_alvo`           | Dia da semana × alvo                                   |
| `E3_q_hotbox_alvo`               | Hot Box × alvo e risco térmico                         |
| `E3_q_erro_pax_sobra`            | Erro de previsão de pax × sobra (H5)                   |
| `E3_q_ranking_insumos`           | Insumos críticos com Curva ABC                         |
| `E3_q_ranking_pratos_sobra`      | Pratos com mais sobra por refeição                     |
| `E3_q_termometria_conformidade`  | Conformidade térmica por equipamento                   |
| `E3_q_conferencia`               | Números de controle que E2, E4 e E6 devem repetir      |

> A lista completa dos 22 resultados está no [README da E3](E3/README.md).

## 🔎 Resultados da E5

O notebook [`E5/E5_eda.ipynb`](E5/E5_eda.ipynb) segue o roteiro: indicadores × metas → tempo → bivariada com o alvo → pax × sobra → pré-preparo e FC → anomalias, e fecha as hipóteses da E1.

| #  | Achado                                  | Evidência                                                                     |
|----|-----------------------------------------|-------------------------------------------------------------------------------|
| 1  | A ceia é o principal foco               | 48,5 g por refeição servida · 540 de 540 turnos não conformes                 |
| 2  | O alvo é estável no tempo               | 47,6% a 49,7% por mês, sem tendência semanal                                 |
| 3  | 12 dias atípicos                        | Um a cada ~15 dias: previsão pior e sobra de 24 g em todas as filiais; almoço de ~95 g de resto em Recife, Suape e Caruaru |
| 4  | O desvio de CMV é uniforme              | 7,2% a 9,1% por categoria · FC real acima da ficha nas 8.640 linhas          |
| 5  | Embutidos fora do limite no açougue     | 39 de 39 lotes · perda de 17,4% contra limite de 5%                           |
| 6  | Risco térmico no transporte             | Hot Box com 82,3% de conformidade · 275 turnos com sobra abaixo de 60 °C      |
| 7  | Turnos pequenos de fim de semana        | 150 turnos com menos de 150 refeições e CMV médio de 48%                      |

### 🧪 Hipóteses na E5

| #  | Resultado | Leitura |
|----|-----------|---------|
| H1 | ✅ Confirmada | Ceia 100%, jantar 53,3% e almoço 14,8% de turnos não conformes (V de Cramér 0,68) |
| H2 | 🟡 Em parte | 6 proteínas somam 76,5% do desvio em R$, mas são metade dos 12 insumos |
| H3 | 🟡 Em parte | Só o risco térmico se sustenta; sobra e alvo não mudam dentro do mesmo turno |
| H4 | ✅ Confirmada | FC real acima da ficha em 100% das linhas; 33,6% dos lotes do açougue acima do limite |
| H5 | 🟡 Em parte | 24,3 g de sobra na faixa de erro de 6% ou mais, mas o efeito se concentra nos 12 dias atípicos |
| H6 | ❌ Descartada | A diferença entre segmentos some dentro do mesmo turno (vem da ceia) |

> ⚠️ **Limites:** 6 meses não separam sazonalidade de tendência. Os turnos de um mesmo dia e filial não são independentes, então p-valores podem ser otimistas. Tudo é **associação, não causa**.

## 📊 Painel E6

O [`E6_Prato_Certo.pbix`](E6/) tem 8 páginas, todas com filtros sincronizados de mês, unidade, segmento e turno: **Visão executiva**, **Desperdício**, **Custo e CMV**, **Comensais**, **Insumos e Curva ABC**, **Açougue e estoque**, **Segurança térmica** e **Não conformes e anomalias**. O que foge das regras da CESIC e da RDC 216 aparece em vermelho (ou âmbar, na faixa de atenção). O [relatório do painel](E6/E6_relatorio_painel.pdf) explica cada página, e o [PEA](E6/E6_PEA_Prato_Certo.pdf) liga as perguntas analíticas aos indicadores, dados e entregas.

## ✔ Regras de Negócio

| Tema                   | Regra                                                                        |
|------------------------|------------------------------------------------------------------------------|
| Resto-ingesto          | peso do resto (g) ÷ refeições **servidas** · meta ≤ 35 g · sem custo em R$   |
| Desvio de CMV do turno | (Σ realizado − Σ orçado) ÷ Σ orçado · gatilho > 10%                          |
| CMV %                  | ≤ 32% saudável · 32,1–36% atenção · > 36% crítico                            |
| Margem bruta           | > 55% verde · 30–55% âmbar · < 30% vermelho                                  |
| Fator de correção      | peso bruto ÷ peso limpo, sempre ≥ 1                                          |
| Açougue                | `CRITICO_DESCONGELAMENTO` conta como `acima_do_limite`                       |
| Temperatura            | quente ≥ 60 °C · Hot Box ≥ 65 °C · frio ≤ 4 °C (proteínas), ≤ 5 °C (hortifrúti) |
| Unidades               | 1 galão = 5 L · azeite "UN" = frasco de 500 ml                               |
| Junções                | sempre por `id_filial` + data + turno, **nunca pelo nome**                   |

> Fonte: `gastrocore_schema.json` 2.2.0 e respostas da CESIC de 16/12/2026.

## 🧹 Tratamento de Dados

O SQL e a planilha tratada aplicam **as mesmas correções**, conferidas linha a linha por um script independente (**55 verificações, 0 falhas**).

- ✅ Remoção das 17 linhas duplicadas
- ✅ Turno padronizado (`almoco`, `jantar`, `ceia`) e corrigido pelo cardápio quando trocado
- ✅ Datas `dd/mm/aaaa` convertidas
- ✅ Nomes de filial sem espaços extras
- ✅ Sinal invertido em peso, quantidade e apara corrigido
- ✅ Custos e quantidades zerados recalculados pela regra
- ✅ Pax servido inválido substituído pelas refeições da balança
- ✅ Temperatura sem vírgula corrigida (645 → 64,5)
- ✅ Fator de correção menor que 1 recalculado
- ✅ Unidades padronizadas e galão convertido em litros

Na planilha `gastrocore_consolidado_tratado.xlsx`:

| Marcação     | Significado                                   | Quantidade |
|--------------|-----------------------------------------------|------------|
| 🟦 Azul      | Célula corrigida (motivo no comentário)       | 324        |
| 🟧 Laranja   | Pendente com a CESIC, fora das médias         | 42         |

## 🛡 Segurança e Privacidade

- ⚠️ O `schema.sql` de exemplo traz **7 senhas legíveis** em `app_users.password_hash` e acesso público às 15 tabelas
- ✅ Nenhuma entrega lê `app_users`, senhas ou PINs
- ✅ Nenhuma base ou relatório carrega dados de usuários
- ✅ O seed é usado só em ambiente de laboratório

## 📌 Pendências

- [x] Versionar os 8 CSVs da base de 6 meses e o JSON 2.2.0 em `dados_brutos/` (`docs/` guarda a base da Sprint 1)
- [x] Refazer a E4 com a base de 6 meses
- [x] E5: análise exploratória das hipóteses
- [x] E5: recalcular tudo direto da base da E4 (`E5/E5_eda.ipynb`)
- [x] E6: painel no Power BI, com nomes de exibição acentuados, camada Gold, relatório e PEA
- [x] Refazer o relatório analítico da E5 com os resultados do notebook novo (`E5/E5_relatorio_analitico.md`)
- [x] Remover os arquivos vazios `E3/resultados_csv/teste` e `E6/teste`
- [ ] Sprint 2: Kardex (`stock_movements`) sem dados; definir a fonte do consumo real diário por unidade
- [ ] Sprint 3: Previsão de Compras Sazonal; definir o per capita e o estoque válido
- [ ] Sprint 4: plano de economia em R$ e kg para o Demo Day; definir a meta (o mesmo "prejuízo evitável" do PEA)
- [ ] Sprint 4: trocar a fonte do painel dos CSVs para o schema `analytics` do PostgreSQL
- [ ] Resolver os 42 valores pendentes com a CESIC
- [ ] Validar com a CESIC os 150 turnos de fim de semana com menos de 150 pax e CMV de 48%
- [ ] Módulo 7: árvore de decisão com a base modelável da E4, comparada com a linha de base "ceia = não conforme"

### ❓ Perguntas abertas à CESIC

1. Qual campo de alérgenos vale: `allergens` ou `allergens_summary`?
2. A falta de chave estrangeira em `waste_records`, `stock_movements` e `kds_dish_status` é proposital?
3. Vai existir uma tabela de NF-e?
4. As senhas do seed serão removidas?
5. O banco vai aceitar `CRITICO_DESCONGELAMENTO` e a unidade galão?
6. Vai existir tabela para o CMV por insumo e o faturamento por turno?
7. O limite de perda de 5% dos embutidos (calabresa) está correto? Os 39 lotes perdem cerca de 17%
8. O que acontece nos 12 dias atípicos (um a cada ~15 dias), em que a previsão erra mais e o almoço de 3 filiais chega a ~95 g de resto?

## 📖 Glossário

| Termo           | Significado                                                   |
|-----------------|---------------------------------------------------------------|
| **UAN**         | Unidade de Alimentação e Nutrição: cozinha de refeições coletivas |
| **Pax**         | Pessoa atendida; uma refeição servida                         |
| **CMV**         | Custo da Mercadoria Vendida: custo dos insumos usados         |
| **Sobra limpa** | Comida pronta que não foi servida                             |
| **Resto-ingesto** | O que volta nos pratos                                      |
| **FC**          | Fator de correção: peso bruto ÷ peso limpo                    |
| **Curva ABC**   | Ranking em que poucos itens concentram a maior parte do custo |
| **Hot Box**     | Caixa térmica para transportar comida quente                  |
| **RDC 216**     | Norma da ANVISA de boas práticas em alimentação               |
| **FEFO**        | Primeiro que vence, primeiro que sai                          |
| **RT**          | Nutricionista responsável técnica                             |

## 📚 Documentação

- 📄 [E1 · Compreensão do negócio](E1/E1_compreensao_negocio.md)
- 📄 [E3 · README do SQL](E3/README.md)
- 📄 [E4 · README da preparação](E4/README.md)
- 📄 [E5 · README da análise exploratória](E5/README.md)
- 📓 [E5 · Notebook da EDA](E5/E5_eda.ipynb)
- 📄 [E5 · Relatório analítico](E5/E5_relatorio_analitico.md)
- 📄 [E6 · README do painel](E6/README.md)
- 📄 [E6 · Relatório do painel (PDF)](E6/E6_relatorio_painel.pdf)
- 📄 [E6 · Planejamento Estratégico - Analytics (PDF)](E6/E6_PEA_Prato_Certo.pdf)
- 📄 [E6 · Medidas DAX documentadas](E6/E6_medidas_dax.md)
- 📄 [Diagnóstico do Modelo de Dados do GastroCore](<Dicionário de Dados do GastroCore.md>)
- 📄 [Sprint 1 · EDA de qualidade e Data Quality Gate](analytics/squads/da-evoluiti/01-quality/README.md)
- 📄 [Sprint 2 · Star schema `analytics` no PostgreSQL](analytics/squads/da-evoluiti/02-star-schema/README.md)
- 📄 [Sprint 3 · Views Gold, Curva ABC e Z-Score](analytics/squads/da-evoluiti/03-gold-ml/README.md)
- 📄 [Sprint 4 · BI Executivo](analytics/squads/da-evoluiti/04-bi/README.md)
- 🎤 [Sprint 4 · Pitch do projeto (PDF)](analytics/squads/da-evoluiti/04-bi/EvoluiTI_Pitch_FAP2026.pdf)
- 📄 [Perguntas para a nutricionista RT](analytics/squads/da-evoluiti/01-quality/perguntas_rt.md)

## 📝 Licença

Este projeto foi desenvolvido para fins educacionais, com dados sintéticos fornecidos pela CESIC Tecnologias.

## 👥 Equipe

Desenvolvido pelo squad **EvoluiTI** (`da-evoluiti`) no Projeto Integrador APONTI.

[![GitHub](https://img.shields.io/badge/GitHub-Thyago1992-181717?style=flat&logo=github)](https://github.com/Thyago1992)
