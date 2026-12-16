# E1 – Compreensão do Negócio · Prato Certo

> **Projeto Integrador APONTI** · Desafio de Análise de Dados CESIC / GastroCore ERP · Módulo 1
> Versão de 01/12/2026, revisada em 16/12/2026 (base de 6 meses e respostas do CESIC)

---

## 1. Problema

A **Bondegusto**, cliente piloto do GastroCore ERP (CESIC Tecnologias), opera refeições coletivas em **5 filiais de Pernambuco**, de três segmentos (industrial, hospitalar e escolar), com cozinha central, satélites abastecidas por Hot Box e produção local.

Duas perdas corroem o resultado:

- **Desperdício:** sobra limpa não distribuída, aparas do pré-preparo e resto devolvido no prato.
- **Desvio do CMV:** consumo real de insumos acima do previsto na ficha técnica.

Hoje essas perdas são pesadas e registradas, mas não se sabe **onde nascem**: em qual filial, turno, tipologia de cozinha, insumo ou preparação. Sem isso, a diretoria não sabe onde agir primeiro.

---

## 2. Decisores e uso da análise

| Decisor | Decisão que a análise apoia |
| --- | --- |
| Diretoria do CESIC (cliente piloto Bondegusto) | Onde concentrar o plano de redução de perdas e quanto ele vale em R$ e kg |
| Nutricionistas RT | Revisar porcionamento, cardápio e fichas técnicas (fator de correção) |
| Gerentes de filial | Ajustar a produção ao público do turno e controlar a cadeia quente (Hot Box) |
| Compras / almoxarifado | Comprar pela necessidade real (FC real, pax previsto) e cobrar padrão do fornecedor |

---

## 3. Perguntas

### Principal

**Onde nasce o desperdício?** Quais padrões de consumo, cardápios e tipologias de cozinha mais geram distorção no CMV e descarte excessivo?

### Secundárias

- **a)** A diferença entre pax previsto e pax servido se associa a mais sobra limpa?
- **b)** Quais insumos e categorias concentram as perdas no pré-preparo e o desvio de CMV em R$ (Curva ABC)?
- **c)** Há picos de não conformidade por dia da semana, turno, filial ou segmento?
- **d)** O transporte em Hot Box se associa a mais sobra e risco térmico?

---

## 4. Indicadores e metas

### Indicadores que formam o alvo

| Indicador | Fórmula | Meta CESIC |
| --- | --- | --- |
| Resto-ingesto por comensal | peso do resto dos pratos (g) ÷ refeições **servidas** (não as produzidas) | ≤ 35 g/pax |
| Desvio de CMV do turno | (Σ CMV realizado − Σ CMV orçado) ÷ Σ CMV orçado, por dia × filial × turno | ≤ 10% (gatilho de auditoria) |

### Indicadores de resultado

| Indicador | Fórmula | Faixas oficiais |
| --- | --- | --- |
| CMV % | custo total de insumos ÷ faturamento × 100 | ≤ 32% saudável · 32,1–36% atenção · > 36% crítico (meta contratual por filial: 32,5% a 35%) |
| Margem bruta | (faturamento − custo) ÷ faturamento × 100 | > 55% verde · 30–55% âmbar · < 30% vermelho |

### Indicadores de apoio

| Indicador | Fórmula | Meta |
| --- | --- | --- |
| Desperdício total | sobra limpa + resto-ingesto + pré-preparo, em kg e em R$ (kg × custo por kg) | sem meta (tendência) |
| Sobra limpa | kg e g/pax produzidos e não distribuídos | sem meta (tendência) |
| Insumos críticos | Curva ABC (80/15/5) do CMV realizado e do desvio em R$ por insumo | acompanhar a classe A |
| Perdas no pré-preparo | kg e R$ por categoria; FC real × FC da ficha | FC real ≤ FC da ficha |
| Conformidade térmica | aferições conformes ÷ total (balcão, câmaras, Hot Box) | quente ≥ 60 °C (Hot Box ≥ 65 °C); frio ≤ 4 °C proteínas, ≤ 5 °C hortifrúti |

> **Notas**
> - Fórmulas e faixas oficiais do CESIC (`gastrocore_schema.json` 2.2.0 e respostas de 16/12/2026).
> - O resto-ingesto **não tem custo em R$**: o valor já está no CMV da refeição, então é medido em kg e g/pax. A sobra limpa carrega o custo da perda evitável.
> - A RDC 216/2004 da ANVISA é a referência para as faixas de temperatura.

---

## 5. Alvo e grão

| | |
| --- | --- |
| **Grão** | Uma linha por **dia × filial × turno** (almoço, jantar, ceia), o mesmo do cardápio e do CMV: 2.160 turnos em 180 dias |
| **Tipologia** | O segmento da filial (industrial, hospitalar, escolar), com o tipo de operação como detalhe |

### Regra do alvo

```
dia_nao_conforme = 1  quando  resto-ingesto > 35 g/pax
                         OU   desvio de CMV do turno > 10%
dia_nao_conforme = 0  caso contrário
```

- Basta **uma** das duas condições.
- Turno sem uma das medidas é avaliado pela outra (falta de lançamento não é zero).
- CMV % e margem são indicadores de resultado e **não entram** na regra.
- O alvo orienta as análises bivariadas (E3, E5) e a árvore de decisão do Módulo 7; por isso a base modelável sai sem as colunas que o formam.

---

## 6. Hipóteses iniciais

> Todas medem **associação, não causa**: o desenho é observacional e não permite atribuir efeito.

| # | Hipótese | Como testar |
| --- | --- | --- |
| H1 | Turnos noturnos (jantar e ceia) têm resto-ingesto maior que o almoço (superporcionamento) | g/pax e % não conforme por turno |
| H2 | Poucos insumos (15% a 20%, sobretudo proteínas) explicam ~80% do desvio de CMV em R$ | Curva ABC 80/15/5 do desvio |
| H3 | Filiais que recebem refeição em Hot Box (Suape e Vitória) têm mais sobra, risco térmico e não conformidade | `houve_transporte` × alvo; sobras < 60 °C |
| H4 | O fator de correção real deriva acima da ficha técnica no pré-preparo e no açougue | FC real − FC ficha; perda % × limite |
| H5 | Erros de previsão de pax (previsto − servido) se associam a mais sobra limpa | Correlação erro de pax × sobra g/pax |
| H6 | O segmento (industrial, hospitalar, escolar) muda a taxa de não conformidade | Segmento × alvo |

---

## 7. Dados, público e restrições

### Fontes

**8 CSVs do Portal APONTI**, com 6 meses de dados (18/06 a 14/12/2026):

- pesagens da balança RDC 216;
- consumo/CMV por insumo e turno;
- cardápios e faturamento;
- filiais, com o mapeamento para IND-01, HOSP-02 e ESC-03;
- açougue;
- requisições;
- estoque por lote;
- termometria.

Documentação: `schema.sql` v0.4.0 (15 tabelas), `gastrocore_schema.json` 2.2.0 e o dicionário de dados.

### Público do resultado

- **Diretoria:** dashboard de 5 minutos.
- **Equipes técnicas:** notebooks e bases.

### Restrições conhecidas

- Dados sintéticos que imitam a operação real, **com sujeira de propósito** (duplicados, turnos e unidades escritos de vários jeitos, valores impossíveis), que exigem uma camada de qualidade antes da análise.
- O banco não guarda CMV por insumo nem faturamento: esses dados só existem nos CSVs.
- O `schema.sql` traz senhas legíveis, que não entram em nenhuma base.

Os problemas e o tratamento ficam registrados no **E2**.
