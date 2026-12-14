# Prato Certo · E4 · Preparação dos dados

Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP

A E4 transforma os 5 CSVs brutos do CESIC em uma **base analítica** (EDA e dashboard) e uma **base modelável** (Módulo 7). Também gera o dicionário de dados e o log com cada decisão de tratamento. Parte do diagnóstico da E2 (`E2_exploracao.xlsx`) e segue o encaminhamento que a aba Problemas_qualidade deu para cada problema.

## Estrutura

```
dados_brutos/                      5 CSVs do CESIC, como vieram (nunca editados)
notebooks/E4_preparacao.ipynb      todo o tratamento, do bruto às bases
dados_tratados/
  base_analitica.csv               16 linhas x 66 colunas · dia x filial x turno · completa
  base_modelavel.csv               16 linhas x 38 colunas · sem as colunas que definem o alvo
  dicionario_dados.csv             dicionário das duas bases (mesmo conteúdo do .md)
  log_tratamento.csv               59 decisões: regra, linhas afetadas, decisão e situação
  tabelas_limpas/                  as 5 fontes limpas, no grão original
dicionario_dados.md                dicionário em formato de leitura
README.md                          este arquivo
```

## Como rodar

```bash
pip install pandas numpy jupyter
jupyter nbconvert --to notebook --execute notebooks/E4_preparacao.ipynb
```

Ou abra o notebook e rode todas as células. Ele lê só `dados_brutos/` e grava só em `dados_tratados/` e `dicionario_dados.md`. No início e no fim, confere o hash SHA-256 dos 5 CSVs brutos: se algum mudar, o notebook para com erro.

## O grão e o alvo

Cada linha das duas bases é um **dia × filial × turno com pesagem**: 16 linhas, de 4 dias (01 a 04/03/2026) e 4 filiais. É o mesmo grão da aba Alvo_1a_leitura da E2.

**Alvo:** `dia_nao_conforme = 1` quando o resto-ingesto passa de 35 g/pax **ou** o desvio de CMV do dia passa de 10%. Quando o turno não tem uma das medidas, o alvo usa só a outra (3 turnos sem pesagem de resto, 3 sem CMV no dia). Resultado: 6 de 16 linhas não conformes, igual à E2. O notebook confere essa igualdade com um `assert`.

## Decisões de tratamento

O notebook segue sete seções. A tabela abaixo mostra onde está cada passo do plano.

| Seção do notebook | Passo do plano |
| --- | --- |
| 1. Verificar a qualidade dos dados | 1. Inspecionar |
| 2. Selecionar os dados | Separação das bases |
| 3. Limpar os dados (3.1 a 3.6) | 2. Padronizar |
| 3. Limpar os dados (3.7 e 3.8) | 3. Tratar pesagens |
| 4. Integrar os dados e 5. Construir os dados | 4. Derivar variáveis |
| 6. Formatar as bases | Separação das bases |
| 7. Documentar | Dicionário de dados e README |

### 1. Verificar a qualidade dos dados

Dimensões, tipos, nulos, duplicados (linha inteira e chave) e categorias de cada fonte. Não há nulos nem duplicados. O problema está nos **zeros que querem dizer "não medido"** e nas grafias diferentes entre fontes.

### 2. Selecionar os dados

O critério é o grão do alvo (dia × filial × turno das filiais de Pernambuco). Entra nas bases o que tem chave com esse grão e ajuda a explicar o alvo.

| O quê | Decisão | Por quê |
| --- | --- | --- |
| Desperdício, CMV e filiais | Entram nas bases | Mesmas filiais e datas (01 a 04/03/2026) |
| Açougue e requisições | Só tabelas limpas | Unidades IND/HOSP/ESC (nov/2026), sem chave com as filiais de PE |
| `app_users` do `schema.sql` | Não é lido | Senhas legíveis no seed |
| Filial 5 (Vitória) | Fora das bases | Sem pesagem nem consumo |
| `responsavel_tecnica` | Fora das bases | Dado de pessoa; não explica o alvo |
| `motivo_declarado`, `motivo_desvio` | Fora das bases | Texto livre, quase um valor por linha |
| `nome_filial` dos fatos | Descartada | Repete o cadastro e diverge dele |

### 3. Limpar os dados

**3.1 a 3.6: padronizar categorias, filiais e unidades**

| O quê | Decisão |
| --- | --- |
| Datas | Texto `AAAA-MM-DD` vira tipo data |
| Turno | `Almoco/Jantar/Ceia` vira `almoco/jantar/ceia`, igual às outras fontes. `geral` (compras) é mantido |
| Filial | O nome nos fatos é descartado, porque diverge do cadastro ("Satelite" × "Satélite"). A filial vem sempre do cadastro por `id_filial` |
| Tipologia | É o tipo de operação da filial (`cozinha_central`, `cozinha_satelite`...). A tipologia industrial/hospitalar/escolar do roteiro não existe nas filiais de PE |
| Categorias de insumo | Ficam em `snake_case`. O novo `grupo_insumo` (proteinas, hortifruti, graos_cereais, laticinios, secos) é comum a CMV, açougue e requisições |
| Tipo de proteína | Segue o domínio do `schema.sql` (bovino, aves, suino, peixe...) no CMV e no açougue. "Proteina Caprina/Bovina" (carne de sol) vira `bovino` de forma provisória |
| Tipo de descarte, status, movimento | Viram os valores aceitos pelo `schema.sql` (`sobra_limpa`, `resto_ingesto`, `pre_preparo`; `requisicao_d1`, `transferencia`...) |
| Unidades | Pesos em kg e resto em g/pax. `KG → kg`; `UNI` e `UND → un`. Itens vendidos por unidade são convertidos para kg pela embalagem do nome ("Cafe 250g" = 0,25 kg). O galão (`GL`) aguarda o volume para virar L |
| Contas truncadas na origem | Desvio %, FC real e resto por pax são recalculados com precisão total |
| Curva ABC | Recalculada pelo CMV realizado (A até 80%, B até 95%). Mudam de classe os mesmos 5 insumos da E2 |
| Status do açougue | `critico_descongelamento` não existe no banco. O status pela regra (perda ≤ limite) fica em `status_perda_regra`, e o original é mantido |

**3.7 e 3.8: tratar as pesagens**

Todas as regras rodam sobre todas as pesagens, mesmo as que não encontram nenhum caso nesta base. O log registra cada uma, para a base de 6 meses já chegar protegida.

| Regra | Casos | Decisão |
| --- | --- | --- |
| Peso negativo | 0 | Peso vira vazio; pesagem inválida |
| Peso zero com pax ≥ 300 | 0 | Balança não usada, não desperdício zero: peso vira vazio |
| Acima do produzido (> 500 g/pax, uma refeição inteira por pessoa) | 0 | Peso vira vazio; pesagem inválida. Os dados não trazem o peso produzido, por isso o critério é por pax |
| Soma do turno acima de 500 g/pax | 0 | Checado |
| Pax diferente no mesmo turno | 0 | Checado |
| Temperatura 0,0 °C no resto de prato | 13 | Vira vazio (resto não é aferido) |
| Resto por pax 0,0 em sobra e pré-preparo | 17 | Vira vazio (não se aplica) |
| Resto por pax truncado | 2 | Recalculado: peso × 1000 ÷ pax |
| Sobra abaixo de 60 °C | 2 | Mantidas e marcadas como risco térmico (as duas na Suape) |
| Custo por kg fora do padrão | 1 | Custo original mantido; `custo_padrao_reais` ao lado |
| Açougue: PB ≥ PL, FC ≥ 1, perda = soma das partes | 0 | Checado nos 18 lotes |
| Requisição: entregue maior que o saldo | 1 | Mantida e marcada (ESC-03, extrato de tomate, 04/11) |

### 4. Integrar os dados

As três fontes selecionadas viram uma tabela no grão dia × filial × turno com pesagem. As pesagens válidas são somadas por tipo de descarte no turno (tipo sem pesagem fica vazio, não zero). A filial entra pelo cadastro, e o CMV entra somado por dia × filial.

### 5. Construir os dados

| Bloco | Variáveis | Como |
| --- | --- | --- |
| Calendário | dia do mês, dia da semana, fim de semana, semana ISO | Da data |
| Turno | turno, ordem do turno | almoco 1, jantar 2, ceia 3 |
| Tipologia | tipologia, capacidade, meta de CMV | Do cadastro |
| Sobra limpa | kg, g/pax, menor temperatura, risco térmico | Soma das pesagens de sobra do turno |
| Resto-ingesta | kg, g/pax, distância até a meta de 35 g | Pesagem de resto do turno |
| CMV/pax | orçado e realizado por refeição | CMV do dia ÷ pax do dia |
| Desvios | desvio de CMV (R$ e %), desvio de quantidade | Realizado − orçado, sobre o orçado |
| Margem | margem bruta do cenário, orçada e realizada | 1 − CMV/pax ÷ R$ 15,40 |
| Erro de pax | erro em refeições e em % | Pax − mediana da mesma filial e turno |
| Alvo | `dia_nao_conforme` | Regra da E2 |

Três escolhas que mudam a leitura:


- **O CMV não tem turno na origem.** O desvio % do dia vale para todos os turnos do dia; os valores em R$ são rateados pelo peso do turno no pax do dia.
- **O CMV/pax é parcial.** O CMV registrado cobre de 1 a 6 insumos por dia, não o cardápio inteiro. Por isso o CMV/pax vai de R$ 0,54 a R$ 12,13 e a margem do cenário fica entre 21% e 97%. Serve para comparar turnos, não como margem real.
- **Margem e erro de pax são aproximações.** Não há faturamento nem pax previsto nos dados. A margem usa como preço a média dos 3 contratos do `schema.sql` (R$ 15,40), e o erro de pax compara o pax com o normal da filial e turno. Nos 3 turnos com uma só observação (jantar de Recife, jantar e ceia da Suape), o erro é 0 por construção.

### 6. Formatar as bases

A base modelável é a analítica menos 28 colunas. O motivo de cada uma está no dicionário (coluna "por que fica fora"):

1. **Regra do plano:** resto-ingesta, desvio de CMV e custo do desperdício.
2. **Colunas que reconstroem o alvo:** o CMV realizado é o orçado mais o desvio, então qualquer coluna de CMV realizado, quantidade real, FC real ou margem realizada, junto com o orçado, devolve o desvio. Pela mesma lógica sai o desperdício total, que soma o resto.
3. **Colunas que descrevem o cálculo do alvo:** `alvo_base`, `motivo_alvo`, os indicadores de pesagem de resto e de CMV e a contagem de pesagens.
4. **Redundantes ou constantes:** código, rótulo, região e cidade repetem a filial; ano, mês e preço do cenário são constantes.

`data` e `id_filial` ficam na modelável como chaves, para separar treino e teste por tempo ou por filial. Não devem entrar como variáveis.

**Para o Módulo 7:**

- A sobra limpa e a temperatura também são medidas no fim do serviço. Se o modelo for prever antes do turno, elas não estarão disponíveis na hora da previsão.
- Os vazios são reais (tipo sem pesagem, dia sem CMV). A imputação deve ser feita dentro do pipeline, ajustada só no treino.
- São 16 linhas e 6 positivos: dá para montar e testar o pipeline, não para tirar conclusões.

### 7. Documentar

O dicionário (`dicionario_dados.md` e `.csv`) traz tipo, unidade, regra e o motivo de cada coluna fora da modelável. O `log_tratamento.csv` registra as 59 decisões, e o notebook confere no fim que `dados_brutos/` não mudou.

## Os 28 problemas da E2 e onde cada um foi tratado

O número entre parênteses é a linha `n` de `log_tratamento.csv`.

| # | Problema (E2) | Na E4 | Situação |
| --- | --- | --- | --- |
| 1 | Dois grupos sem chave comum | Bases só com FIL-*; açougue e requisições ficam nas tabelas limpas (6) | Pendente: de-para do CESIC |
| 2 | Volume e período curtos | Aviso no notebook e neste README | Pendente: base de 6 meses |
| 3 | Sem pax previsto | `erro_pax_proxy` (55) | Contornado |
| 4 | Sem faturamento nem preço por pax | Margem como cenário (57) | Contornado |
| 5 e 6 | Açougue e requisições fora do layout do JSON | Tabelas limpas seguem o layout real dos arquivos | Tratado |
| 7 | Senhas no `schema.sql` | `app_users` não é lido; nenhuma saída tem usuários ou senhas (7) | Tratado |
| 8 | Vitória sem dados | Fica só na tabela de filiais (8) | Tratado |
| 9 | Tipologia do roteiro ausente | Tipo de operação como tipologia (11) | Contornado |
| 10 | Temperatura 0,0 °C | Vazio (37) | Tratado |
| 11 | Resto 0,0 g/pax onde não se aplica | Vazio (38) | Tratado |
| 12 | Resto com custo zero | Resto medido em kg e g/pax (42) | Tratado |
| 13 | Custo por kg fora do padrão | `custo_padrao_reais` (41) | Contornado |
| 14 | Turnos sem pesagem de resto | Alvo usa só o CMV (58) | Tratado |
| 15 | CMV sem turno | Desvio % do dia + rateio por pax (56) | Tratado |
| 16 | Dia × filial sem CMV | Alvo usa só o resto (53) | Tratado |
| 17 | Curva ABC diferente | Recalculada (23) | Tratado |
| 18 | Status fora do padrão | `status_perda_regra` (26) | Contornado |
| 19 | Unidades misturadas | kg/un/gl e conversão para kg (29 a 31) | Parcial: volume do galão |
| 20 | Entrega maior que o saldo | Linha marcada (50) | Pendente: saldo do CESIC |
| 21 | Nome de filial diferente | Só `id_filial` (16, 24) | Tratado |
| 22 | Turno com grafias diferentes | Minúsculas (12) | Tratado |
| 23 | Resto por pax truncado | Recalculado (39) | Tratado |
| 24 | Categorias fragmentadas | `grupo_insumo` e `tipo_proteina` (17, 18) | Tratado |
| 25 | Desvio % e FC truncados | Recalculados (20, 21) | Tratado |
| 26 | Proteínas fora do schema | Domínio do schema (25) | Tratado |
| 27 | Tipo de movimento fora do schema | Domínio do schema (27) | Tratado |
| 28 | Turno `geral` | Mantido (28) | Tratado |

## Pendências com o CESIC

1. De-para entre IND-01, HOSP-02, ESC-03 e as filiais FIL-*.
2. Base de 6 meses, com pax previsto e faturamento ou preço por refeição das filiais.
3. Volume do galão do azeite (para converter `gl` em L).
4. Saldo correto do extrato de tomate na ESC-03 em 04/11.
5. Preço por kg da sobra do registro 1 (R$ 13,50 ou R$ 14,00).
6. Se `critico_descongelamento` entra no banco ou vira `acima_do_limite`.
7. Categoria exata da carne de sol (hoje `bovino`, provisório).
