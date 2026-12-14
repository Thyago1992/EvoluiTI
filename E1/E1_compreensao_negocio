# E1 - Compreensão do Negócio · Prato Certo

**Projeto Integrador APONTI · Desafio de Análise de Dados CESIC / GastroCore ERP · Módulo 1 · 01/12/2026**

## 1. Problema

A Bondegusto, cliente piloto do GastroCore ERP (CESIC Tecnologias), opera refeições coletivas em cozinhas centrais, satélites e de produção local em Pernambuco. Duas perdas corroem o resultado: o desperdício (sobra limpa não distribuída, aparas do pré-preparo e resto devolvido no prato) e o desvio do CMV (consumo real de insumos acima do previsto na ficha técnica). Hoje essas perdas são pesadas e registradas, mas não se sabe onde nascem: em qual filial, turno, tipologia de cozinha, insumo ou preparação. Sem isso, a diretoria não sabe onde agir primeiro.

## 2. Decisores e uso da análise

| Decisor | Decisão que a análise apoia |
|---|---|
| Diretoria do CESIC (cliente piloto Bondegusto) | Onde concentrar o plano de redução de perdas e quanto ele vale em R$ e kg. |
| Nutricionistas RT | Revisar porcionamento, cardápio e fichas técnicas (fator de correção). |
| Gerentes de filial | Ajustar produção ao público do turno e controlar a cadeia quente (Hot Box). |
| Compras / almoxarifado | Comprar pela necessidade real (FC real, pax previsto) e cobrar padrão do fornecedor. |

## 3. Perguntas

**Principal:** onde nasce o desperdício? Quais padrões de consumo, cardápios e tipologias de cozinha mais geram distorção no CMV e descarte excessivo?

**Secundárias:**

- (a) A variação imprevista de pax se associa a mais sobra limpa?
- (b) Quais insumos e categorias concentram as perdas no pré-preparo e o desvio de CMV em R$ (Curva ABC)?
- (c) Há picos de não conformidade por dia da semana, turno ou filial?

## 4. Indicadores e metas

| Indicador | Fórmula | Meta CESIC | Papel |
|---|---|---|---|
| Resto-ingesto por comensal | peso do resto dos pratos (g) / pax servidos | < 35 g/pax | Forma o alvo |
| Desvio de CMV | (CMV realizado − CMV orçado) / CMV orçado | ≤ 10% sobre o teto orçado | Forma o alvo |
| Margem bruta operacional | (faturamento − CMV) / faturamento | > 25% | Indicador de resultado |
| CMV por pax | CMV realizado / pax | meta de CMV por filial (32,5% a 35%) | Apoio |
| Desperdício total | sobra limpa + resto-ingesto + pré-preparo, em kg e em R$ (kg × custo por kg) | sem meta (tendência) | Apoio |
| Sobra limpa | kg e g/pax produzidos e não distribuídos | sem meta (tendência) | Apoio |
| Insumos críticos | Curva ABC (80/15/5) do CMV realizado e do desvio em R$ por insumo | acompanhar a classe A | Apoio |
| Perdas no pré-preparo | kg e R$ por categoria; FC real vs. FC da ficha | FC real ≤ FC da ficha | Apoio |
| Conformidade térmica (opcional) | sobras e hot box aferidos ≥ 60 °C (hot box ≥ 65 °C) | 100% (RDC 216 como referência) | Apoio; só se explicar sobra |

Fórmulas de sobra limpa e resto-ingesto vêm da literatura de nutrição em UAN; a RDC 216/2004 da ANVISA é citada como referência de boas práticas, não de fórmula. O roteiro original cita cerca de 10% de resto como faixa aceitável; o CESIC define 35 g por comensal, que é a regra do alvo. O percentual fica como indicador complementar.

## 5. Alvo e grão

**Grão:** uma linha por dia × filial × turno (almoço, jantar, ceia).

**Alvo binário** `dia_nao_conforme = 1` quando, naquele dia × filial × turno, o resto-ingesto passa de 35 g/pax **ou** o desvio de CMV passa de 10%; caso contrário, 0. Basta uma das duas condições. A margem bruta é indicador de resultado e não entra na regra. O alvo orienta as análises bivariadas (E3, E5) e a árvore de decisão do Módulo 7; por isso a base modelável sai sem as colunas que o formam.

## 6. Hipóteses iniciais

Todas medem associação, não causa; o desenho é observacional e não permite atribuir efeito.

| # | Hipótese | Como testar |
|---|---|---|
| H1 | Turnos noturnos (jantar e ceia) têm resto-ingesto maior que o almoço (superporcionamento). | g/pax e % não conforme por turno |
| H2 | Poucos insumos (15% a 20%, sobretudo proteínas) explicam ~80% do desvio de CMV em R$. | Curva ABC 80/15/5 do desvio |
| H3 | Cozinhas satélites, que recebem refeição transportada, têm mais sobra e risco térmico. | Tipologia × alvo; sobras < 60 °C |
| H4 | O fator de correção real deriva acima da ficha técnica no pré-preparo e no açougue. | FC real − FC ficha; perda % × limite |
| H5 | Erros de previsão de pax se associam a mais sobra limpa. | Correlação erro de pax × sobra g/pax |

## 7. Dados, público e restrições

**Fontes:** 5 CSVs do Portal APONTI (pesagens da balança RDC 216, consumo/CMV com FC, filiais de PE, açougue de proteínas e requisições/compras), o `schema.sql` v0.4.0 (15 tabelas) e o dicionário de dados.

**Público do resultado:** diretoria (dashboard de 5 minutos) e equipes técnicas (notebooks e bases).

**Restrições conhecidas:** a amostra cobre 4 dias e não 6 meses; não há faturamento nem pax previsto nos CSVs; açougue e requisições usam unidades (IND-01, HOSP-02, ESC-03) sem chave com as filiais de PE. Essas lacunas serão levadas ao CESIC na primeira semana e registradas no E2.
