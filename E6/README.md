# E6 · BI Executivo (camada Gold) · Prato Certo

Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · base de 6 meses (18/06 a 14/12/2026)

O painel responde, em uma tela por assunto, à pergunta do projeto: **onde nasce o desperdício e o gasto acima do previsto**. Ele usa um modelo estrela com 5 dimensões e 6 fatos, gerado em SQL a partir da camada de qualidade da E3.

O painel pronto é o `E6_Prato_Certo.pbix` (8 páginas). Para usá-lo, siga a seção 0. Se quiser montar do zero, este guia traz tudo para copiar e colar: as consultas de carga, os relacionamentos, as 106 medidas DAX, o tema de cores, o desenho das 8 páginas e os números para conferir. O relatório didático (`E6_relatorio_painel.pdf`) explica cada página em linguagem simples.

---

## Sumário

0. [Atalho: usar o .pbix pronto](#0-atalho-usar-o-pbix-pronto)
1. [O que tem nesta pasta](#1-o-que-tem-nesta-pasta)
2. [O modelo estrela](#2-o-modelo-estrela)
3. [Gerar a camada Gold](#3-gerar-a-camada-gold)
4. [Carregar no Power BI](#4-carregar-no-power-bi)
5. [Relacionamentos e ajustes do modelo](#5-relacionamentos-e-ajustes-do-modelo)
6. [Medidas DAX](#6-medidas-dax)
7. [As 8 páginas do painel](#7-as-8-páginas-do-painel)
8. [Conferência dos números](#8-conferência-dos-números)
9. [Cuidados de leitura](#9-cuidados-de-leitura)

---

## 0. Atalho: usar o .pbix pronto

Se você já carregou as 11 tabelas, use o `E6_Prato_Certo.pbix`. Ele já traz as 8 páginas montadas, com o tema e os filtros sincronizados. Falta só colocar as medidas e 5 relacionamentos no modelo:

1. Abra o `E6_Prato_Certo.pbix`. Os gráficos aparecem com erro até o passo 3: é normal, porque as medidas ainda não existem.
2. Na barra da esquerda, clique em **Exibição TMDL** (ícone "TMDL").
3. Cole todo o conteúdo de `E6_modelo.tmdl` e clique em **Aplicar**. Isso cria a tabela `_Medidas` com 78 medidas e liga a `dim_tempo` às 5 fatos com data.
4. Na **Exibição de tabela**, faça as classificações por coluna da seção 5 (mês, dia da semana, turno, faixa de erro de pax, insumo e situação do estoque).
5. Confira os números da seção 8 e salve.
6. **Alertas, comensais e anomalias:** na Exibição TMDL, abra a aba **Script 2** (ou cole `E6_alertas.tmdl`) e clique em **Aplicar**. Ele cria 28 medidas nas pastas `9. Alertas`, `10. Comensais` e `11. Anomalias`. As de alerta pintam de vermelho (fora da regra) ou âmbar (atenção) o que descumpre as regras da CESIC e da RDC 216:
   - resto acima de 35 g, desvio de CMV acima de 10%, CMV acima de 36% (âmbar entre 32% e 36%);
   - perda no açougue acima do limite do corte; lotes vencidos (vermelho) ou vencendo (âmbar);
   - aferições da Hot Box abaixo de 65 °C e sobra em risco térmico (abaixo de 60 °C);
   - cartões de ocorrências (risco térmico, fora da faixa, estoque em risco, abaixo do mínimo, degelo crítico, lotes acima do limite) ficam com o número em vermelho quando há pelo menos um caso.
   Os alertas recalculam com os filtros da tela.

Se quiser montar tudo do zero, siga as seções 4 a 7.

---

## 1. O que tem nesta pasta

| Arquivo | O que é |
| --- | --- |
| `E6_gold.sql` | Cria as 11 tabelas Gold a partir da E3, confere os totais e grava os CSVs |
| `dados_gold/*.csv` | As 11 tabelas prontas para o Power BI (UTF-8, vírgula, ponto decimal, datas AAAA-MM-DD) |
| `E6_Prato_Certo.pbix` | Painel pronto, com as 8 páginas (precisa dos passos 3 e 6 da seção 0) |
| `E6_modelo.tmdl` | Script com as 78 medidas e os 5 relacionamentos da `dim_tempo`, para colar na Exibição TMDL |
| `E6_alertas.tmdl` | Script com as 28 medidas de alertas, comensais e anomalias (Z-score), para a Exibição TMDL |
| `E6_medidas_dax.md` | As 106 medidas DAX documentadas (nome, o que calcula, formato e fórmula) |
| `E6_relatorio_painel.pdf` | Relatório didático do painel, com a conferência dos números |
| `E6_PEA_Prato_Certo.pdf` | Planejamento Estratégico - Analytics da equipe |
| `tema_prato_certo.json` | Tema de cores do painel (verde, âmbar e vermelho das faixas oficiais) |
| `README.md` | Este guia |

> **PostgreSQL:** as mesmas 11 tabelas também podem ser publicadas no schema `analytics` do PostgreSQL ([Sprint 2](../analytics/squads/da-evoluiti/02-star-schema/README.md)), com as views e algoritmos da [Sprint 3](../analytics/squads/da-evoluiti/03-gold-ml/README.md). O [README da Sprint 4](../analytics/squads/da-evoluiti/04-bi/README.md) explica como trocar a fonte do painel dos CSVs para `analytics.*`.

---

## 2. O modelo estrela

| Tabela | Tipo | Grão (uma linha por...) | Linhas | Chave |
| --- | --- | --- | --- | --- |
| `dim_tempo` | dimensão | dia, de 18/06 a 14/12/2026 | 180 | `data` |
| `dim_unidade` | dimensão | filial, com segmento, unidade do ERP, Hot Box e meta de CMV | 5 | `id_filial` |
| `dim_turno` | dimensão | turno (almoço, jantar, ceia) | 3 | `turno` |
| `dim_receita` | dimensão | prato principal do cardápio, mais a linha 0 para o pré-preparo | 11 | `id_receita` |
| `dim_insumo` | dimensão | insumo do CMV, com as Curvas ABC | 12 | `id_insumo` |
| `fato_cardapio` | fato | dia × filial × turno, **com o alvo** | 2.160 | `id_cardapio` |
| `fato_desperdicio` | fato | pesagem da balança | 4.860 | `id_registro` |
| `fato_termometria` | fato | aferição de temperatura | 4.140 | `id_afericao` |
| `fato_consumo` | fato | insumo × dia × filial × turno (CMV orçado × realizado e fator de correção) | 8.640 | `id_consumo` |
| `fato_proteinas` | fato | lote processado no açougue | 436 | `id_lote_processado` |
| `fato_estoque` | fato (foto) | lote em estoque na data de referência, 14/12/2026 | 130 | `id_lote` |

```mermaid
erDiagram
    dim_tempo   ||--o{ fato_cardapio    : data
    dim_tempo   ||--o{ fato_desperdicio : data
    dim_tempo   ||--o{ fato_termometria : data
    dim_unidade ||--o{ fato_cardapio    : id_filial
    dim_unidade ||--o{ fato_desperdicio : id_filial
    dim_unidade ||--o{ fato_termometria : id_filial
    dim_turno   ||--o{ fato_cardapio    : turno
    dim_turno   ||--o{ fato_desperdicio : turno
    dim_receita ||--o{ fato_cardapio    : id_receita
    dim_receita ||--o{ fato_desperdicio : id_receita
    dim_tempo   ||--o{ fato_consumo     : data
    dim_unidade ||--o{ fato_consumo     : id_filial
    dim_turno   ||--o{ fato_consumo     : turno
    dim_receita ||--o{ fato_consumo     : id_receita
    dim_insumo  ||--o{ fato_consumo     : id_insumo
    dim_tempo   ||--o{ fato_proteinas   : data
    dim_unidade ||--o{ fato_proteinas   : id_filial
    dim_unidade ||--o{ fato_estoque     : id_filial
```

**Decisões de modelagem**

- **Além das 6 tabelas pedidas, entraram 5:**
  - `dim_turno`, para um filtro de turno valer ao mesmo tempo em todas as fatos;
  - `dim_insumo` e `fato_consumo`, para a Curva ABC, o ranking de insumos e o fator de correção (hipóteses H2 e H4);
  - `fato_proteinas`, para a perda no açougue;
  - `fato_estoque`, para o valor parado em lotes vencidos ou perto de vencer.
- **Requisições de compra ficaram de fora.** Para um painel executivo, elas acrescentam pouco ao que o consumo e o estoque já mostram.
- **A receita é o prato principal.** A balança pesa a sobra e o resto pelo prato principal do turno (100% das pesagens batem com o cardápio). Guarnição, salada e sobremesa têm só 2 opções cada e ficam como colunas da `fato_cardapio`. As aparas do pré-preparo não têm prato e usam a linha 0.
- **A termometria não liga com o turno.** Na origem, todas as 4.140 aferições vêm marcadas como almoço, então o filtro de turno não deve agir sobre elas.
- **A fato_cardapio guarda o alvo e os totais do turno** (sobra e resto em kg, CMV orçado e realizado). Assim o g/pax e o % não conforme respondem a qualquer filtro do turno, como a faixa de erro de pax. A `fato_desperdicio` serve para abrir o desperdício por tipo, causa e grupo de alimento. Os totais em kg das duas são iguais, e o SQL confere isso.
- **O CMV aparece em duas fatos, com o mesmo total.** A `fato_cardapio` tem o CMV do turno, que forma o alvo. A `fato_consumo` abre o mesmo valor por insumo. O SQL confere que os dois somam R$ 7.587.670,86.
- **O açougue e o estoque não ligam com o turno.** As proteínas são processadas para o dia, e o estoque é uma foto em 14/12/2026, sem ligação com o calendário: o filtro de mês não age sobre ele.
- **Nomes com acento só nas dimensões e nos textos das fatos.** As chaves continuam sem acento, iguais às da E3.
- **Sem dados de pessoas.** Não entram `responsavel_tecnica`, `app_users`, senhas nem PINs.

---

## 3. Gerar a camada Gold

Os CSVs já estão em `E6/dados_gold/`. Para gerá-los de novo, na raiz do repositório (os 8 CSVs originais estão em `dados_brutos/`):

```bash
mkdir -p dados_tratados dados_gold
duckdb prato_certo.duckdb < E3/E3_consultas_prato_certo.sql
duckdb prato_certo.duckdb < E6/E6_gold.sql
```

No Windows (PowerShell):

```powershell
mkdir dados_tratados, dados_gold
Get-Content E3\E3_consultas_prato_certo.sql | duckdb prato_certo.duckdb
Get-Content E6\E6_gold.sql | duckdb prato_certo.duckdb
```

O E6 lê as tabelas que a E3 deixa no banco `prato_certo.duckdb`, por isso a E3 roda antes. Os CSVs saem em `dados_gold/`, na pasta de onde o comando foi executado.

O script mostra uma tabela de conferência: os 17 números têm de aparecer como `ok`. Testado no DuckDB 1.1.3 e no 2.0.1, com saída idêntica nos dois.

---

## 4. Carregar no Power BI

O Power BI em português lê `32.5` como **325** se o tipo for convertido com a localidade do Brasil. As consultas abaixo já forçam a leitura em inglês (ponto decimal), então é só colar.

**Passo a passo**

1. **Página Inicial → Transformar dados** (abre o Power Query).
2. Crie o parâmetro da pasta: **Gerenciar parâmetros → Novo**.
   - Nome: `PastaGold`
   - Tipo: Texto
   - Valor: o caminho da pasta, terminando com a barra. Exemplo: `C:\EvoluiTI\E6\dados_gold\`
3. Para cada tabela: **Nova fonte → Consulta nula**, renomeie com o nome da tabela, abra o **Editor avançado** e cole o código correspondente.
4. **Fechar e aplicar.**

### `dim_tempo`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "dim_tempo.csv"), [Delimiter = ",", Columns = 14, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"data", type date},
        {"ano", Int64.Type},
        {"mes_num", Int64.Type},
        {"ano_mes", type text},
        {"mes_abrev", type text},
        {"mes_nome", type text},
        {"mes_rotulo", type text},
        {"trimestre", Int64.Type},
        {"semana_iso", Int64.Type},
        {"dia_mes", Int64.Type},
        {"ordem_dia_semana", Int64.Type},
        {"dia_semana", type text},
        {"dia_semana_abrev", type text},
        {"tipo_dia", type text}
    }, "en-US")
in
    Tipos
```

### `dim_unidade`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "dim_unidade.csv"), [Delimiter = ",", Columns = 13, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_filial", Int64.Type},
        {"codigo_unidade", type text},
        {"nome_unidade", type text},
        {"nome_curto", type text},
        {"cidade", type text},
        {"regiao", type text},
        {"segmento", type text},
        {"tipo_operacao", type text},
        {"unidade_erp", type text},
        {"recebe_hotbox", type text},
        {"capacidade_refeicoes_dia", Int64.Type},
        {"meta_cmv_pct", type number},
        {"preco_contrato_pax", type number}
    }, "en-US")
in
    Tipos
```

### `dim_turno`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "dim_turno.csv"), [Delimiter = ",", Columns = 3, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"turno", type text},
        {"turno_nome", type text},
        {"ordem_turno", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `dim_receita`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "dim_receita.csv"), [Delimiter = ",", Columns = 7, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_receita", Int64.Type},
        {"prato_origem", type text},
        {"nome_receita", type text},
        {"categoria", type text},
        {"proteina_principal", type text},
        {"turno_mais_comum", type text},
        {"turnos_no_cardapio", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `dim_insumo`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "dim_insumo.csv"), [Delimiter = ",", Columns = 8, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_insumo", Int64.Type},
        {"nome_origem", type text},
        {"nome_insumo", type text},
        {"categoria", type text},
        {"grupo", type text},
        {"classe_abc_cmv", type text},
        {"classe_abc_desvio", type text},
        {"ranking_desvio", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `fato_cardapio`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_cardapio.csv"), [Delimiter = ",", Columns = 26, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_cardapio", Int64.Type},
        {"data", type date},
        {"id_filial", Int64.Type},
        {"turno", type text},
        {"id_receita", Int64.Type},
        {"guarnicao", type text},
        {"salada", type text},
        {"sobremesa", type text},
        {"pax_previsto", Int64.Type},
        {"pax_servido", Int64.Type},
        {"erro_pax", Int64.Type},
        {"faixa_erro_pax", type text},
        {"ordem_faixa_erro_pax", Int64.Type},
        {"faturamento_previsto_reais", type number},
        {"faturamento_real_reais", type number},
        {"custo_total_realizado_reais", type number},
        {"cmv_orcado_reais", type number},
        {"cmv_realizado_reais", type number},
        {"desvio_cmv_reais", type number},
        {"sobra_limpa_kg", type number},
        {"resto_ingesto_kg", type number},
        {"flag_resto_acima_35g", Int64.Type},
        {"flag_cmv_acima_10pct", Int64.Type},
        {"dia_nao_conforme", Int64.Type},
        {"motivo_alvo", type text},
        {"flag_risco_termico", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `fato_desperdicio`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_desperdicio.csv"), [Delimiter = ",", Columns = 14, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_registro", Int64.Type},
        {"data", type date},
        {"id_filial", Int64.Type},
        {"turno", type text},
        {"id_receita", Int64.Type},
        {"tipo_descarte", type text},
        {"peso_kg", type number},
        {"custo_reais", type number},
        {"temperatura_c", type number},
        {"status_sanitario", type text},
        {"causa", type text},
        {"grupo_alimentar", type text},
        {"houve_transporte", type text},
        {"qtd_cubas_gn", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `fato_termometria`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_termometria.csv"), [Delimiter = ",", Columns = 12, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_afericao", Int64.Type},
        {"data", type date},
        {"hora_afericao", type time},
        {"id_filial", Int64.Type},
        {"equipamento", type text},
        {"cadeia_termica", type text},
        {"houve_transporte", type text},
        {"tempo_rota_min", Int64.Type},
        {"temperatura_c", type number},
        {"limite_referencia", type text},
        {"afericao_valida", Int64.Type},
        {"conforme", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `fato_consumo`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_consumo.csv"), [Delimiter = ",", Columns = 15, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_consumo", Int64.Type},
        {"data", type date},
        {"id_filial", Int64.Type},
        {"turno", type text},
        {"id_receita", Int64.Type},
        {"id_insumo", Int64.Type},
        {"qtd_prevista_kg", type number},
        {"qtd_real_kg", type number},
        {"custo_unitario_kg", type number},
        {"cmv_orcado_reais", type number},
        {"cmv_realizado_reais", type number},
        {"desvio_cmv_reais", type number},
        {"fc_ficha", type number},
        {"fc_real", type number},
        {"motivo_desvio", type text}
    }, "en-US")
in
    Tipos
```

### `fato_proteinas`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_proteinas.csv"), [Delimiter = ",", Columns = 17, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_lote_processado", Int64.Type},
        {"data", type date},
        {"id_filial", Int64.Type},
        {"categoria", type text},
        {"item", type text},
        {"fornecedor", type text},
        {"lote", type text},
        {"peso_bruto_kg", type number},
        {"perda_degelo_kg", type number},
        {"apara_kg", type number},
        {"rejeito_kg", type number},
        {"peso_limpo_kg", type number},
        {"perda_total_kg", type number},
        {"limite_perda_pct", type number},
        {"status_perda", type text},
        {"critico_descongelamento", Int64.Type},
        {"lancamento_valido", Int64.Type}
    }, "en-US")
in
    Tipos
```

### `fato_estoque`

```powerquery
let
    Fonte = Csv.Document(File.Contents(PastaGold & "fato_estoque.csv"), [Delimiter = ",", Columns = 19, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Cabecalho = Table.PromoteHeaders(Fonte, [PromoteAllScalars = true]),
    Tipos = Table.TransformColumnTypes(Cabecalho, {
        {"id_lote", type text},
        {"id_filial", Int64.Type},
        {"categoria", type text},
        {"item", type text},
        {"embalagem", type text},
        {"unidade", type text},
        {"fornecedor", type text},
        {"lote", type text},
        {"data_recebimento", type date},
        {"data_validade", type date},
        {"dias_para_vencer", Int64.Type},
        {"saldo", type number},
        {"estoque_minimo", type number},
        {"custo_unitario_reais", type number},
        {"valor_reais", type number},
        {"status_estoque", type text},
        {"ordem_status", Int64.Type},
        {"abaixo_do_minimo", Int64.Type},
        {"pendente_cesic", Int64.Type}
    }, "en-US")
in
    Tipos
```

---

## 5. Relacionamentos e ajustes do modelo

### Relacionamentos

Na **Exibição de modelo**, apague os relacionamentos que o Power BI criar sozinho e crie estes 18. Todos são **um para muitos (1:\*)**, com **direção de filtro única**.

| Dimensão (lado 1) | Fato (lado \*) |
| --- | --- |
| `dim_tempo[data]` | `fato_cardapio[data]` · `fato_desperdicio[data]` · `fato_termometria[data]` · `fato_consumo[data]` · `fato_proteinas[data]` |
| `dim_unidade[id_filial]` | `fato_cardapio[id_filial]` · `fato_desperdicio[id_filial]` · `fato_termometria[id_filial]` · `fato_consumo[id_filial]` · `fato_proteinas[id_filial]` · `fato_estoque[id_filial]` |
| `dim_turno[turno]` | `fato_cardapio[turno]` · `fato_desperdicio[turno]` · `fato_consumo[turno]` |
| `dim_receita[id_receita]` | `fato_cardapio[id_receita]` · `fato_desperdicio[id_receita]` · `fato_consumo[id_receita]` |
| `dim_insumo[id_insumo]` | `fato_consumo[id_insumo]` |

Não ligue as fatos entre si, e não ligue a `fato_estoque` à `dim_tempo` (as datas dela são de recebimento e validade, não do período).

### Ajustes

| Onde | O que fazer |
| --- | --- |
| `dim_tempo` | **Ferramentas de tabela → Marcar como tabela de datas → `data`** |
| `dim_tempo[mes_rotulo]` | **Classificar por coluna → `ano_mes`** |
| `dim_tempo[dia_semana]` e `[dia_semana_abrev]` | **Classificar por coluna → `ordem_dia_semana`** |
| `dim_turno[turno_nome]` | **Classificar por coluna → `ordem_turno`** |
| `fato_cardapio[faixa_erro_pax]` | **Classificar por coluna → `ordem_faixa_erro_pax`** |
| `dim_insumo[nome_insumo]` | **Classificar por coluna → `ranking_desvio`** |
| `fato_estoque[status_estoque]` | **Classificar por coluna → `ordem_status`** |
| Todas as colunas de chave nas fatos (`data`, `id_filial`, `turno`, `id_receita`, `id_insumo`) e `nome_origem` / `prato_origem` nas dimensões | **Ocultar no modo de exibição de relatório** (filtre sempre pelas dimensões) |
| Colunas numéricas das fatos | Ocultar também: o relatório usa só as medidas, que já tratam os percentuais do jeito certo |
| `dim_unidade[cidade]` | **Categoria de dados → Cidade** (permite mapa, se quiser) |
| Tema | **Exibir → Temas → Procurar temas → `tema_prato_certo.json`** |

Crie a tabela das medidas: **Página Inicial → Inserir dados**, nome `_Medidas`, **Carregar**. Depois de criar a primeira medida nela, apague a coluna vazia.

---

## 6. Medidas DAX

Crie cada medida em `_Medidas` (**Nova medida**) e aplique o formato indicado no comentário. Os percentuais são sempre **razão das somas**, nunca média de percentuais.

### Alvo e volume

```DAX
Turnos = COUNTROWS ( fato_cardapio )                                   -- #,0

Turnos não conformes = SUM ( fato_cardapio[dia_nao_conforme] )         -- #,0

% não conforme = DIVIDE ( [Turnos não conformes], [Turnos] )           -- 0,0%

Turnos com resto > 35 g = SUM ( fato_cardapio[flag_resto_acima_35g] )  -- #,0

Turnos com desvio > 10% = SUM ( fato_cardapio[flag_cmv_acima_10pct] )  -- #,0

Pax previsto = SUM ( fato_cardapio[pax_previsto] )                     -- #,0

Pax servido = SUM ( fato_cardapio[pax_servido] )                       -- #,0

Erro de previsão % = DIVIDE ( SUM ( fato_cardapio[erro_pax] ), [Pax previsto] )   -- 0,0%

Rótulo não conformes =
    FORMAT ( [Turnos não conformes], "#,0" ) & " de " & FORMAT ( [Turnos], "#,0" ) & " turnos"
```

### Desperdício

```DAX
Resto-ingesto (kg) = SUM ( fato_cardapio[resto_ingesto_kg] )           -- #,0

Sobra limpa (kg) = SUM ( fato_cardapio[sobra_limpa_kg] )               -- #,0

Resto-ingesto (g/pax) = DIVIDE ( [Resto-ingesto (kg)] * 1000, [Pax servido] )   -- 0,0

Sobra limpa (g/pax) = DIVIDE ( [Sobra limpa (kg)] * 1000, [Pax servido] )       -- 0,0

Meta resto (g/pax) = 35                                                -- 0

Desperdício (kg) = SUM ( fato_desperdicio[peso_kg] )                   -- #,0

Desperdício (t) = DIVIDE ( [Desperdício (kg)], 1000 )                  -- #,0,0

Desperdício (g/pax) = DIVIDE ( [Desperdício (kg)] * 1000, [Pax servido] )       -- 0,0

Custo do desperdício = SUM ( fato_desperdicio[custo_reais] )           -- R$ #,0

Turnos em risco térmico = SUM ( fato_cardapio[flag_risco_termico] )    -- #,0
```

### Custo e CMV

```DAX
Faturamento = SUM ( fato_cardapio[faturamento_real_reais] )            -- R$ #,0

Custo realizado = SUM ( fato_cardapio[custo_total_realizado_reais] )   -- R$ #,0

CMV % = DIVIDE ( [Custo realizado], [Faturamento] )                    -- 0,0%

Margem bruta % = DIVIDE ( [Faturamento] - [Custo realizado], [Faturamento] )    -- 0,0%

CMV orçado = SUM ( fato_cardapio[cmv_orcado_reais] )                   -- R$ #,0

CMV realizado = SUM ( fato_cardapio[cmv_realizado_reais] )             -- R$ #,0

Desvio de CMV (R$) = SUM ( fato_cardapio[desvio_cmv_reais] )           -- R$ #,0

Desvio de CMV % = DIVIDE ( [Desvio de CMV (R$)], [CMV orçado] )        -- 0,0%

Meta desvio CMV % = 0.10                                               -- 0%

-- Meta contratual de cada filial, ponderada pelo faturamento quando há mais de uma
Meta CMV % (contrato) =
DIVIDE (
    SUMX (
        VALUES ( dim_unidade[id_filial] ),
        CALCULATE ( MAX ( dim_unidade[meta_cmv_pct] ) ) * [Faturamento]
    ),
    [Faturamento]
) / 100                                                                -- 0,0%

CMV acima da meta (p.p.) = ( [CMV %] - [Meta CMV % (contrato)] ) * 100 -- +0,0;-0,0

Faixa CMV =
SWITCH (
    TRUE (),
    ISBLANK ( [CMV %] ), BLANK (),
    [CMV %] <= 0.32, "Saudável",
    [CMV %] <= 0.36, "Atenção",
    "Crítico"
)

Faixa margem =
SWITCH (
    TRUE (),
    ISBLANK ( [Margem bruta %] ), BLANK (),
    [Margem bruta %] > 0.55, "Verde",
    [Margem bruta %] >= 0.30, "Âmbar",
    "Vermelho"
)
```

### Temperatura

```DAX
Aferições válidas = SUM ( fato_termometria[afericao_valida] )          -- #,0

Aferições conformes = SUM ( fato_termometria[conforme] )               -- #,0

Aferições fora da faixa = [Aferições válidas] - [Aferições conformes]  -- #,0

Conformidade térmica % = DIVIDE ( [Aferições conformes], [Aferições válidas] )  -- 0,0%

Temperatura média (°C) = AVERAGE ( fato_termometria[temperatura_c] )   -- 0,0

Tempo de rota médio (min) =
CALCULATE ( AVERAGE ( fato_termometria[tempo_rota_min] ), fato_termometria[houve_transporte] = "Sim" )   -- 0
```

### Insumos e Curva ABC

```DAX
CMV orçado (insumos) = SUM ( fato_consumo[cmv_orcado_reais] )          -- R$ #,0

CMV realizado (insumos) = SUM ( fato_consumo[cmv_realizado_reais] )    -- R$ #,0

Desvio por insumo (R$) = SUM ( fato_consumo[desvio_cmv_reais] )        -- R$ #,0

Desvio por insumo % = DIVIDE ( [Desvio por insumo (R$)], [CMV orçado (insumos)] )   -- 0,0%

Participação no desvio % =
DIVIDE ( [Desvio por insumo (R$)], CALCULATE ( [Desvio por insumo (R$)], ALLSELECTED ( dim_insumo ) ) )   -- 0,0%

-- Curva de Pareto: soma do desvio dos insumos com desvio maior ou igual ao atual.
-- ALLSELECTED ( dim_insumo ) limpa também a coluna de classificação (ranking_desvio).
Desvio acumulado % =
VAR Atual = [Desvio por insumo (R$)]
VAR Acumulado =
    CALCULATE (
        SUMX (
            FILTER ( VALUES ( dim_insumo[nome_insumo] ), [Desvio por insumo (R$)] >= Atual ),
            [Desvio por insumo (R$)]
        ),
        ALLSELECTED ( dim_insumo )
    )
VAR Total = CALCULATE ( [Desvio por insumo (R$)], ALLSELECTED ( dim_insumo ) )
RETURN
    IF ( ISBLANK ( Atual ), BLANK (), DIVIDE ( Acumulado, Total ) )                          -- 0,0%

-- Recalcula a classe com os filtros da tela (A até 80%, B até 95%)
Classe ABC (filtro atual) =
SWITCH (
    TRUE (),
    ISBLANK ( [Desvio acumulado %] ), BLANK (),
    [Desvio acumulado %] <= 0.80, "A",
    [Desvio acumulado %] <= 0.95, "B",
    "C"
)

Qtd prevista (kg) = SUM ( fato_consumo[qtd_prevista_kg] )              -- #,0

Qtd real (kg) = SUM ( fato_consumo[qtd_real_kg] )                      -- #,0

FC da ficha (médio) = AVERAGE ( fato_consumo[fc_ficha] )               -- 0,000

FC real (médio) = AVERAGE ( fato_consumo[fc_real] )                    -- 0,000

Deriva do FC = [FC real (médio)] - [FC da ficha (médio)]               -- +0,000;-0,000
```

### Açougue

Só os lotes com lançamento válido entram (peso limpo menor ou igual ao bruto).

```DAX
Lotes processados =
CALCULATE ( COUNTROWS ( fato_proteinas ), fato_proteinas[lancamento_valido] = 1 )   -- #,0

Peso bruto (kg) =
CALCULATE ( SUM ( fato_proteinas[peso_bruto_kg] ), fato_proteinas[lancamento_valido] = 1 )   -- #,0

Peso limpo (kg) =
CALCULATE ( SUM ( fato_proteinas[peso_limpo_kg] ), fato_proteinas[lancamento_valido] = 1 )   -- #,0

Perda no açougue (kg) =
CALCULATE ( SUM ( fato_proteinas[perda_total_kg] ), fato_proteinas[lancamento_valido] = 1 )  -- #,0

Perda no açougue % = DIVIDE ( [Perda no açougue (kg)], [Peso bruto (kg)] )                    -- 0,0%

FC real do açougue = DIVIDE ( [Peso bruto (kg)], [Peso limpo (kg)] )                         -- 0,00

Limite de perda % (ponderado) =
DIVIDE (
    CALCULATE (
        SUMX ( fato_proteinas, fato_proteinas[peso_bruto_kg] * fato_proteinas[limite_perda_pct] ),
        fato_proteinas[lancamento_valido] = 1
    ),
    [Peso bruto (kg)]
) / 100                                                                                       -- 0,0%

Lotes acima do limite =
CALCULATE ( [Lotes processados], fato_proteinas[status_perda] = "Acima do limite" )           -- #,0

% lotes acima do limite = DIVIDE ( [Lotes acima do limite], [Lotes processados] )             -- 0,0%

Lotes críticos no degelo =
CALCULATE ( SUM ( fato_proteinas[critico_descongelamento] ), fato_proteinas[lancamento_valido] = 1 )   -- #,0

Perda no degelo (kg) =
CALCULATE ( SUM ( fato_proteinas[perda_degelo_kg] ), fato_proteinas[lancamento_valido] = 1 )  -- #,0

Aparas (kg) =
CALCULATE ( SUM ( fato_proteinas[apara_kg] ), fato_proteinas[lancamento_valido] = 1 )         -- #,0

Rejeito (kg) =
CALCULATE ( SUM ( fato_proteinas[rejeito_kg] ), fato_proteinas[lancamento_valido] = 1 )       -- #,0
```

### Estoque

```DAX
Valor em estoque = SUM ( fato_estoque[valor_reais] )                   -- R$ #,0

Lotes em estoque = COUNTROWS ( fato_estoque )                          -- #,0

Valor vencido = CALCULATE ( [Valor em estoque], fato_estoque[status_estoque] = "Vencido" )     -- R$ #,0

Valor vencendo = CALCULATE ( [Valor em estoque], fato_estoque[status_estoque] = "Vencendo" )   -- R$ #,0

Valor em risco = [Valor vencido] + [Valor vencendo]                    -- R$ #,0

% do estoque em risco = DIVIDE ( [Valor em risco], [Valor em estoque] )   -- 0,0%

Lotes abaixo do mínimo = SUM ( fato_estoque[abaixo_do_minimo] )        -- #,0

Lotes pendentes com a CESIC = SUM ( fato_estoque[pendente_cesic] )     -- #,0
```

### Cores e textos (formatação condicional)

Use em **Formatação condicional → Valor do campo**.

```DAX
Cor CMV % =
SWITCH (
    TRUE (),
    ISBLANK ( [CMV %] ), BLANK (),
    [CMV %] <= 0.32, "#2E7D32",
    [CMV %] <= 0.36, "#F2A900",
    "#C62828"
)

Cor margem =
SWITCH (
    TRUE (),
    ISBLANK ( [Margem bruta %] ), BLANK (),
    [Margem bruta %] > 0.55, "#2E7D32",
    [Margem bruta %] >= 0.30, "#F2A900",
    "#C62828"
)

Cor resto =
IF ( ISBLANK ( [Resto-ingesto (g/pax)] ), BLANK (),
     IF ( [Resto-ingesto (g/pax)] > 35, "#C62828", "#2E7D32" ) )

Cor desvio CMV =
IF ( ISBLANK ( [Desvio de CMV %] ), BLANK (),
     IF ( [Desvio de CMV %] > 0.10, "#C62828", "#2E7D32" ) )

Cor perda açougue =
IF ( ISBLANK ( [Perda no açougue %] ), BLANK (),
     IF ( [Perda no açougue %] > [Limite de perda % (ponderado)], "#C62828", "#2E7D32" ) )

Cor classe ABC =
SWITCH ( [Classe ABC (filtro atual)], "A", "#C62828", "B", "#F2A900", "C", "#6C757D" )

Período selecionado =
"De " & FORMAT ( MIN ( dim_tempo[data] ), "dd/mm/yyyy" )
    & " a " & FORMAT ( MAX ( dim_tempo[data] ), "dd/mm/yyyy" )
```

> As faixas de CMV e margem, as metas de 35 g e 10% e a Curva ABC 80/15/5 são as oficiais da CESIC (`gastrocore_schema.json` 2.2.0). O limite de perda do açougue vem de cada lote. A conformidade térmica e o estoque em risco não têm meta oficial, então ficam sem cor.

---

## 7. As 8 páginas do painel

Tela 16:9 (1280 × 720). Em todas as páginas, a faixa de cima tem o título, a medida `Período selecionado` num cartão de texto e os filtros (segmentações):

| Filtro | Campo | Estilo |
| --- | --- | --- |
| Mês | `dim_tempo[mes_rotulo]` | Lista suspensa, seleção múltipla |
| Unidade | `dim_unidade[nome_curto]` | Lista suspensa |
| Segmento | `dim_unidade[segmento]` | Botões |
| Turno | `dim_turno[turno_nome]` | Botões (fora das páginas 6 e 7) |

Para os filtros valerem em todas as páginas: **Exibir → Sincronizar segmentações**.

### Página 1 · Visão executiva

*Pergunta: estamos dentro da meta? Onde está o problema?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (4 cartões) | Cartão | `% não conforme` (rótulo: `Rótulo não conformes`) · `Resto-ingesto (g/pax)` · `Desvio de CMV %` · `CMV %` | Valor do CMV % com cor por `Cor CMV %`; resto por `Cor resto`; desvio por `Cor desvio CMV` |
| Linha 2 (4 cartões) | Cartão | `Margem bruta %` · `Desperdício (t)` · `Custo do desperdício` · `Conformidade térmica %` | Margem com cor por `Cor margem` |
| Esquerda | Gráfico de colunas e linhas | Eixo `dim_tempo[mes_rotulo]`; colunas `Turnos não conformes`; linha `% não conforme` | Rótulos de dados na linha |
| Centro | Barras clusterizadas | Eixo `dim_turno[turno_nome]`; valor `% não conforme` | Título: "A ceia passa da meta em todos os turnos" |
| Direita | Barras clusterizadas | Eixo `dim_unidade[nome_curto]`; valor `% não conforme`; legenda `dim_unidade[recebe_hotbox]` | Ordenar do maior para o menor |
| Rodapé | Rosca | Legenda `fato_cardapio[motivo_alvo]`; valor `Turnos` | Filtro do visual: `motivo_alvo` diferente de "Conforme". Título: "O que disparou o alvo" |

> Para a cor nos cartões novos do Power BI: **Valor → Cor → fx → Valor do campo**.

### Página 2 · Onde nasce o desperdício

*Pergunta: em que turno, prato, causa e filial está o desperdício?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (5 cartões) | Cartão | `Desperdício (t)` · `Resto-ingesto (g/pax)` · `Sobra limpa (g/pax)` · `Custo do desperdício` · `Turnos em risco térmico` | — |
| Esquerda acima | Barras empilhadas | Eixo `dim_unidade[nome_curto]`; valor `Desperdício (kg)`; legenda `fato_desperdicio[tipo_descarte]` | — |
| Centro acima | Barras clusterizadas | Eixo `dim_receita[nome_receita]`; valor `Resto-ingesto (g/pax)` | Filtro do visual: `dim_receita[id_receita]` ≠ 0. **Analytics → Linha constante = 35** ("meta"). Cor das barras por `Cor resto` |
| Direita acima | Barras clusterizadas | Eixo `fato_desperdicio[causa]`; valor `Desperdício (kg)` | Ordenar do maior para o menor |
| Esquerda abaixo | Matriz (mapa de calor) | Linhas `dim_unidade[nome_curto]`; colunas `dim_turno[turno_nome]`; valor `Resto-ingesto (g/pax)` | **Cor da tela de fundo → Regras**: até 35 verde claro; acima de 35 vermelho claro |
| Centro abaixo | Colunas clusterizadas | Eixo `fato_cardapio[faixa_erro_pax]`; valor `Sobra limpa (g/pax)` | Título: "Quanto mais erra a previsão, mais sobra" (hipótese H5) |
| Direita abaixo | Tabela | `dim_unidade[recebe_hotbox]` · `% não conforme` · `Sobra limpa (g/pax)` · `Turnos em risco térmico` · `Conformidade térmica %` | Título: "Hot Box" (hipótese H3) |

### Página 3 · Custo e CMV

*Pergunta: quanto o custo passa do previsto e do contrato?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (6 cartões) | Cartão | `Faturamento` · `Custo realizado` · `CMV %` (subtítulo `Faixa CMV`) · `Margem bruta %` · `Desvio de CMV (R$)` · `Turnos com desvio > 10%` | Cores por `Cor CMV %` e `Cor margem` |
| Esquerda acima | Medidor | Valor `CMV %`; mínimo 0,25; máximo 0,45; destino `Meta CMV % (contrato)` | — |
| Centro acima | Barras clusterizadas | Eixo `dim_unidade[nome_curto]`; valores `CMV %` e `Meta CMV % (contrato)` | Título: "Todas as filiais acima da meta do contrato" |
| Direita acima | Gráfico de linhas | Eixo `dim_tempo[mes_rotulo]`; valores `CMV orçado` e `CMV realizado` | — |
| Esquerda abaixo | Colunas clusterizadas | Eixo `dim_turno[turno_nome]`; valor `Desvio de CMV %` | **Analytics → Linha constante = 0,10** ("gatilho de auditoria") |
| Centro abaixo | Colunas clusterizadas | Eixo `dim_unidade[segmento]`; valor `CMV %` | Cor por `Cor CMV %` |
| Direita abaixo | Tabela | `dim_receita[nome_receita]` · `Faturamento` · `CMV %` · `Desvio de CMV %` · `% não conforme` | Filtro: `id_receita` ≠ 0. Ícones ou cor no CMV % por `Cor CMV %` |

### Página 4 · Comensais

*Pergunta: o previsto bate com o servido? O erro de previsão custa sobra?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (6 cartões) | Cartão | `Pax previsto` · `Pax servido` · `Erro de previsão %` · `Taxa de comparecimento %` · `Ocupação da capacidade %` · `Turnos com erro de 6% ou mais` | — |
| Esquerda acima | Gráfico de linhas | Eixo `dim_tempo[mes_rotulo]`; valores `Pax previsto por dia` e `Pax servido por dia` | Título: "Refeições por dia: previsto × servido (média de cada mês)" |
| Direita acima | Barras clusterizadas | Eixo `dim_unidade[nome_curto]`; valor `Erro de previsão %` | — |
| Esquerda abaixo | Colunas clusterizadas | Eixo `fato_cardapio[faixa_erro_pax]`; valor `Sobra limpa (g/pax)` | Título: "Quanto mais erra a previsão, mais sobra (g/pax)" |
| Centro abaixo | Matriz | Linhas `dim_unidade[nome_curto]`; colunas `dim_turno[turno_nome]`; valor `Erro de previsão %` | — |
| Direita abaixo | Tabela | `dim_unidade[nome_curto]` · `Pax previsto` · `Pax servido` · `Taxa de comparecimento %` · `Ocupação da capacidade %` | Título: "Comensais por unidade" |

As medidas desta página estão na pasta `10. Comensais` (Script 2).

### Página 5 · Insumos e Curva ABC

*Pergunta: quais insumos explicam o gasto acima do previsto? A ficha técnica está certa?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (5 cartões) | Cartão | `CMV realizado (insumos)` · `Desvio por insumo (R$)` · `Desvio por insumo %` · `FC da ficha (médio)` · `FC real (médio)` | — |
| Esquerda acima (largo) | Gráfico de colunas e linhas | Eixo `dim_insumo[nome_insumo]`; colunas `Desvio por insumo (R$)`; linha `Desvio acumulado %` | Ordenar pelo desvio, do maior para o menor. Cor das colunas por `Cor classe ABC`. **Linha constante 0,80** no eixo secundário. Título: "Curva ABC do desvio: 6 proteínas somam 76,5%" |
| Direita acima | Rosca | Legenda `dim_insumo[grupo]`; valor `Desvio por insumo (R$)` | — |
| Esquerda abaixo | Tabela | `dim_insumo[nome_insumo]` · `Classe ABC (filtro atual)` · `dim_insumo[classe_abc_cmv]` · `Desvio por insumo (R$)` · `Desvio por insumo %` · `Participação no desvio %` · `Deriva do FC` | Barras de dados na participação |
| Centro abaixo | Barras clusterizadas | Eixo `dim_insumo[nome_insumo]`; valores `FC da ficha (médio)` e `FC real (médio)` | Título: "O FC real passa da ficha em todos os insumos" (hipótese H4) |
| Direita abaixo | Barras clusterizadas | Eixo `fato_consumo[motivo_desvio]`; valor `Desvio por insumo (R$)` | Ordenar do maior para o menor |

### Página 6 · Açougue e estoque

*Pergunta: quanto se perde ao limpar a carne e quanto dinheiro está parado em lotes vencidos?*

Sem o filtro de turno (**Editar interações**). O filtro de mês age no açougue, mas não no estoque: avise isso num texto pequeno abaixo dos cartões de estoque.

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1, esquerda (4 cartões) | Cartão | `Perda no açougue %` · `FC real do açougue` · `% lotes acima do limite` · `Lotes críticos no degelo` | Perda com cor por `Cor perda açougue` |
| Linha 1, direita (3 cartões) | Cartão | `Valor em estoque` · `Valor em risco` (subtítulo `% do estoque em risco`) · `Lotes abaixo do mínimo` | Texto abaixo: "Estoque: posição em 14/12/2026" |
| Esquerda acima | Colunas clusterizadas | Eixo `fato_proteinas[categoria]`; valores `Perda no açougue %` e `Limite de perda % (ponderado)` | Título: "Embutidos perdem 17% com limite de 5%" |
| Centro acima | Barras 100% empilhadas | Eixo `fato_proteinas[categoria]`; valores `Perda no degelo (kg)`, `Aparas (kg)`, `Rejeito (kg)` | Título: "De onde vem a perda" |
| Direita acima | Rosca | Legenda `fato_estoque[status_estoque]`; valor `Valor em estoque` | Cores: Vencido vermelho, Vencendo âmbar, Baixo cinza, Normal verde |
| Esquerda abaixo | Tabela | `fato_proteinas[fornecedor]` · `Lotes processados` · `Perda no açougue %` · `% lotes acima do limite` | Ordenar pela perda |
| Direita abaixo | Tabela | `fato_estoque[item]` · `dim_unidade[nome_curto]` · `fato_estoque[data_validade]` · `fato_estoque[dias_para_vencer]` · `Valor em estoque` · `fato_estoque[status_estoque]` | Filtro do visual: status Vencido ou Vencendo. Ordenar por dias para vencer |

### Página 7 · Segurança térmica

*Pergunta: a comida está na temperatura certa, inclusive a transportada?*

Sem o filtro de turno: em **Formatar → Editar interações**, desligue a segmentação de turno sincronizada nesta página.

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (4 cartões) | Cartão | `Conformidade térmica %` · `Aferições fora da faixa` · `Tempo de rota médio (min)` · `Turnos em risco térmico` | — |
| Esquerda acima | Barras clusterizadas | Eixo `fato_termometria[equipamento]`; valor `Conformidade térmica %` | Ordenar do menor para o maior. Título: "A expedição em Hot Box é o ponto fraco" |
| Direita acima | Barras clusterizadas | Eixo `dim_unidade[nome_curto]`; valor `Conformidade térmica %` | — |
| Esquerda abaixo | Gráfico de dispersão | Detalhes `fato_termometria[id_afericao]`; X `tempo_rota_min` (**Não resumir**); Y `temperatura_c` (**Não resumir**); legenda `fato_termometria[conforme]` | Filtro do visual: `equipamento` = "Expedição Hot Box". **Analytics → Linha constante Y = 65** |
| Direita abaixo | Gráfico de linhas | Eixo `dim_tempo[mes_rotulo]`; valor `Conformidade térmica %`; legenda `fato_termometria[cadeia_termica]` | — |

### Página 8 · Não conformes e anomalias

*Pergunta: quais turnos ficaram fora da meta? Quais fogem do padrão da própria filial e turno?*

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Linha 1 (4 cartões) | Cartão | `Turnos não conformes` · `% não conforme` · `Anomalias de resto` · `Anomalias de desvio` | Número em vermelho por `Cor alerta anomalias resto` e `Cor alerta anomalias desvio` |
| Direita acima | Colunas clusterizadas | Eixo `dim_unidade[nome_curto]`; valores `Anomalias de resto` e `Anomalias de desvio` | Título: "Anomalias por unidade (fora do padrão da própria filial e turno)" |

A anomalia compara cada turno com o normal da **mesma filial e do mesmo turno** nos 180 dias (Z-score acima de +2, medidas da pasta `11. Anomalias`). A matriz e a tabela abaixo seguem o desenho original; a tabela ganha as colunas `Z resto (g/pax)` e `Z desvio CMV`, com fundo por `Fundo alerta Z resto` e `Fundo alerta Z desvio`.

| Posição | Visual | Campos | Formatação |
| --- | --- | --- | --- |
| Acima | Matriz | Linhas `dim_unidade[nome_curto]` e, abaixo, `dim_turno[turno_nome]`; colunas `dim_tempo[mes_rotulo]`; valor `% não conforme` | **Cor da tela de fundo → Escala de cores** (verde no mínimo, vermelho no máximo) |
| Abaixo | Tabela | `dim_tempo[data]` · `dim_unidade[nome_curto]` · `dim_turno[turno_nome]` · `dim_receita[nome_receita]` · `Pax previsto` · `Pax servido` · `Resto-ingesto (g/pax)` · `Desvio de CMV %` · `fato_cardapio[motivo_alvo]` | Filtro do visual: `fato_cardapio[dia_nao_conforme]` = 1. Ordenar por resto, do maior para o menor. Cor do resto por `Cor resto` |

**Drill-through:** em **Construir visual → Drill-through**, arraste `dim_unidade[nome_curto]` e `dim_turno[turno_nome]`. Em qualquer gráfico das outras páginas, clique com o botão direito numa filial ou turno → **Drill-through → Não conformes e anomalias**.

**Dica de navegação:** na página 1, adicione 7 botões (**Inserir → Botões → Navegador de páginas**) para levar às outras páginas.

---

## 8. Conferência dos números

Com **todos os filtros limpos**, o painel tem de mostrar estes valores. Eles são os mesmos da E3 (`E3_q_conferencia.csv`), da planilha da E2 e da planilha tratada. Diferença maior que 0,1 indica relacionamento, tipo ou filtro errado.

### Geral

| Medida | Valor esperado |
| --- | --- |
| Turnos | 2.160 |
| Turnos não conformes / % não conforme | 1.057 / 48,9% |
| Turnos com resto > 35 g | 915 |
| Turnos com desvio > 10% | 263 |
| Pax servido | 1.346.843 |
| Resto-ingesto (g/pax) | 34,0 (33,99) |
| Sobra limpa (g/pax) | 15,9 |
| Desperdício (t) | 77,6 (77.649,1 kg) |
| Custo do desperdício | R$ 357.099 |
| Faturamento | R$ 20.495.958 |
| CMV % / Margem bruta % | 37,0% / 63,0% |
| Meta CMV % (contrato) | 33,7% |
| CMV orçado / CMV realizado | R$ 7.045.253 / R$ 7.587.671 |
| Desvio de CMV (R$) / % | R$ 542.417 / 7,7% |
| Erro de previsão % | 3,4% |
| Conformidade térmica % | 96,7% |
| Aferições válidas / fora da faixa | 4.135 / 137 |
| Turnos em risco térmico | 275 |
| Tempo de rota médio (min) | 34,7 |

### Por turno

| Turno | % não conforme | Resto-ingesto (g/pax) | Desvio de CMV % | CMV % |
| --- | --- | --- | --- | --- |
| Almoço | 14,8% | 31,4 | 7,7% | 36,8% |
| Jantar | 53,3% | 34,7 | 7,7% | 37,1% |
| Ceia | 100,0% | 48,5 | 7,7% | 38,2% |

### Por unidade

| Unidade | % não conforme | Resto (g/pax) | CMV % | Meta CMV % | Conformidade térmica % | Turnos em risco térmico |
| --- | --- | --- | --- | --- | --- | --- |
| Recife | 37,2% | 33,3 | 35,7% | 32,5% | 100,0% | 0 |
| Suape | 56,7% | 35,6 | 37,5% | 34,0% | 94,7% | 165 |
| Caruaru | 33,6% | 33,2 | 36,6% | 33,0% | 97,2% | 0 |
| Petrolina | 54,8% | 33,9 | 38,3% | 35,0% | 96,9% | 0 |
| Vitória | 55,6% | 33,9 | 37,0% | 33,5% | 94,8% | 110 |

### Por segmento e Hot Box

| Recorte | % não conforme | CMV % |
| --- | --- | --- |
| Industrial | 50,8% | 36,5% |
| Hospitalar | 54,8% | 38,3% |
| Escolar | 33,6% | 36,6% |
| Recebe Hot Box: Sim | 56,2% | 37,3% |
| Recebe Hot Box: Não | 43,7% | 36,9% |

### Desperdício e temperatura

| Recorte | Valor esperado |
| --- | --- |
| Desperdício por tipo (kg) | Resto-ingesto 45.776 · Sobra limpa 21.388 · Pré-preparo 10.485 |
| Maiores causas (kg) | Descarte normal de bandejas 28.705 · Superestimativa de produção 19.134 · Limpeza e descasque 10.485 |
| Sobra limpa (g/pax) por faixa de erro de pax | Menos de 2%: 15,2 · 2% a 4%: 15,6 · 4% a 6%: 15,9 · 6% ou mais: 24,3 |
| Resto-ingesto (g/pax) dos pratos da ceia | Caldo Verde 48,7 · Escondidinho 48,7 · Sopa Cremosa 48,2 (os outros pratos ficam entre 30,0 e 34,8) |
| Conformidade térmica por equipamento | Expedição Hot Box 82,3% · demais equipamentos entre 98,8% e 98,9% |

### Insumos

| Insumo | Desvio (R$) | Desvio % | Acumulado | Classe |
| --- | --- | --- | --- | --- |
| Acém Bovino em Cubos | 70.607 | 7,5% | 13,0% | A |
| Coxa e Sobrecoxa Desossada | 70.492 | 7,5% | 26,0% | A |
| Peito de Frango Sem Osso | 69.865 | 7,4% | 38,9% | A |
| Alcatra Fatiada p/ Bife | 68.691 | 7,3% | 51,6% | A |
| Filé de Tilápia Fresco | 67.825 | 7,2% | 64,1% | A |
| Lombo Suíno Fatiado | 67.584 | 7,2% | 76,5% | A |
| Batata Inglesa Lisa | 21.922 | 9,3% | 80,6% | B |
| Feijão Carioca Selecionado | 21.636 | 9,2% | 84,6% | B |
| Mandioca Manteiga Macaxeira | 21.163 | 9,0% | 88,5% | B |
| Abóbora Jacarezinho | 21.035 | 9,1% | 92,3% | B |
| Arroz Parboilizado Tipo 1 | 20.981 | 8,9% | 96,2% | C |
| Tomate Longa Vida | 20.615 | 8,8% | 100,0% | C |

| Medida | Valor esperado |
| --- | --- |
| Desvio por insumo (R$) / % | R$ 542.417 / 7,7% (igual ao da página 3) |
| Desvio por grupo | Proteínas 76,5% · Hortifrúti 15,6% · Grãos e cereais 7,9% |
| FC da ficha (médio) / FC real (médio) | 1,159 / 1,254 |
| Maior motivo do desvio | Porcionamento ou perda térmica no turno: R$ 234.228 |

### Açougue e estoque

| Medida | Valor esperado |
| --- | --- |
| Lotes processados (válidos) | 432 |
| Perda no açougue % / FC real do açougue | 21,2% / 1,27 |
| Lotes acima do limite / % | 145 / 33,6% |
| Lotes críticos no degelo | 33 |
| Perda por origem (kg) | Degelo 841 · Aparas 1.850 · Rejeito 952 |
| Perda × limite por categoria | Aves 23,7% × 25,5% · Bovino 20,3% × 24,8% · Embutidos 17,4% × 5,0% · Miúdos 17,8% × 20,0% · Peixe 23,8% × 22,0% · Suíno 22,9% × 26,5% |
| Valor em estoque / lotes | R$ 97.560 / 130 |
| Valor vencido / vencendo | R$ 4.266 (7 lotes) / R$ 5.348 (8 lotes) |
| Valor em risco / % | R$ 9.615 / 9,9% |
| Lotes abaixo do mínimo | 8 |
| Lotes pendentes com a CESIC | 3 |

> A E3 mostra a sobra por faixa de erro de pax como **média dos turnos** (15,2 / 15,7 / 15,9 / 23,2). O painel mostra a **razão das somas** (kg total ÷ pax total), por isso a última faixa dá 24,3. As duas leituras apontam o mesmo salto.

> **Detalhe da E5.** 60 dos 76 turnos com erro de 6% ou mais caem em 12 dias atípicos (um a cada ~15 dias). Fora desses dias, a sobra fica entre 15,0 e 15,7 g em todas as faixas. Por isso a E5 dá a H5 como **confirmada em parte**: errar a previsão custa sobra, mas o erro grande se concentra nesses dias.

### Comensais e anomalias

| Indicador | Valor |
| --- | --- |
| Pax previsto / servido | 1.394.540 / 1.346.843 |
| Erro de previsão % / taxa de comparecimento | 3,4% / 96,6% |
| Ocupação da capacidade | 53,4% |
| Turnos com erro de 6% ou mais | 76 |
| Anomalias de resto / de desvio (Z acima de +2) | 36 / 30 (todas entre os não conformes) |
| Maior resto entre as anomalias | 107,8 g (Recife, 22/09), Z de +4,5 |

> A E5 (seção 9 do `E5_eda.ipynb`) recalcula 18 desses números a partir da base da E4, e todos batem.

---

## 9. Cuidados de leitura

- **Associação, não causa.** O painel mostra onde as perdas se concentram, não por que acontecem. Exemplo: os três pratos com 100% de não conformidade são justamente os servidos na ceia, então o prato e o turno se misturam.
- **O desvio de CMV quase não varia** entre filiais e meses (7,4% a 7,9%). Quem move o % não conforme é o resto-ingesto.
- **Resto-ingesto não tem custo em R$**: o valor já está no CMV da refeição (regra da CESIC). O custo do desperdício vem da sobra limpa e do pré-preparo.
- **Falta de lançamento não é zero.** Na base de 6 meses todos os 2.160 turnos têm cardápio, pesagem de resto e CMV, mas as medidas usam `DIVIDE`, que devolve vazio quando não há dado.
- **A classe ABC tem duas versões.** A coluna `classe_abc_desvio` da `dim_insumo` é fixa, calculada na base inteira. A medida `Classe ABC (filtro atual)` recalcula com os filtros da tela e pode mudar ao filtrar uma filial ou um mês.
- **O FC médio é a média simples das linhas**, igual à E3. Serve para comparar a ficha com o real, não para calcular compra.
- **O estoque é uma foto em 14/12/2026.** O filtro de mês não muda os valores de estoque. Três lotes têm pendência com a CESIC (validade anterior ao recebimento e um frasco de azeite com números de galão) e ficam marcados, sem correção.
- **Lotes inválidos do açougue** (peso limpo maior que o bruto, 4 lotes) ficam fora de todas as medidas do açougue.
- **Dados sintéticos.** A base imita a operação real, mas não pertence a clientes.
