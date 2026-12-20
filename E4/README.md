# E4 · Preparação dos dados · Prato Certo

Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · base de 6 meses (18/06 a 14/12/2026)

A E4 transforma os 8 CSVs brutos do CESIC em uma **base analítica** (EDA e painel) e uma **base modelável** (Módulo 7), no grão **dia × filial × turno**. Também gera as 8 tabelas limpas, o dicionário de dados e o log com cada decisão de tratamento. A camada de qualidade é a mesma da E3 e da planilha `gastrocore_consolidado_tratado.xlsx`, e o notebook confere que chega nos mesmos números da E3.

## Conteúdo

```
E4/
├── E4_preparacao.ipynb              todo o tratamento, do bruto às bases (já executado)
├── README.md                        este arquivo
├── dicionario_dados.md              dicionário das duas bases
└── dados_tratados/
    ├── base_analitica.csv           2.160 turnos x 77 colunas · completa
    ├── base_modelavel.csv           2.160 turnos x 39 colunas · sem as colunas que definem o alvo
    ├── dicionario_dados.csv         o mesmo dicionário, em CSV
    ├── log_tratamento.csv           88 decisões: problema (#1 a #19), regra, linhas afetadas, situação
    └── tabelas_limpas/              as 8 fontes depois da camada de qualidade, no grão original
```

## Como rodar

Na raiz do repositório. Os 8 CSVs originais já estão versionados em `dados_brutos/` (os mesmos da E3):

```bash
pip install pandas numpy jupyter
jupyter nbconvert --to notebook --execute --inplace E4/E4_preparacao.ipynb
```

Ou abra o notebook e rode todas as células. Ele lê só `dados_brutos/` e `E3/resultados_csv/` e grava só em `E4/`. Leva menos de 1 minuto. No início e no fim, confere o hash SHA-256 dos 8 CSVs brutos: se algum mudar, o notebook para com erro.

## Grão, alvo e números de controle

Cada linha das duas bases é um **turno do cardápio** (dia × filial × turno): 2.160 turnos em 180 dias e 5 filiais. O cardápio é a espinha; pesagens e CMV são somados por turno e entram por `id_filial` + data + turno.

**Alvo:** `dia_nao_conforme = 1` quando o resto-ingesto passa de **35 g por refeição servida** ou o desvio de CMV do turno passa de **10%**. Os 2.160 turnos têm as duas medidas.

A seção 5.2 do notebook compara a E4 com a E3 e para se algo divergir: as 42 colunas da `E3_vw_dia_filial_turno.csv` saem iguais nos 2.160 turnos, e os 16 números de `E3_q_conferencia.csv` também.

| Indicador | Valor |
| --- | --- |
| Turnos não conformes | 1.057 de 2.160 (48,9%): 794 só resto, 142 só CMV, 121 os dois |
| Por turno | ceia 100% · jantar 53,3% · almoço 14,8% |
| Resto-ingesto global | 33,99 g por refeição servida |
| Desvio de CMV global | 7,70% (R$ 542.417,39) |
| CMV % do faturamento | 37,02% |

## Decisões de tratamento

O notebook segue sete seções:

| Seção do notebook | Passo do plano |
| --- | --- |
| 1. Verificar a qualidade dos dados | 1. Inspecionar |
| 2. Selecionar os dados | Separação das bases |
| 3. Limpar os dados (3.1 a 3.6 e 3.8) | 2. Padronizar |
| 3. Limpar os dados (3.7) | 3. Tratar pesagens |
| 4. Integrar os dados e 5. Construir os dados | 4. Derivar variáveis |
| 6. Formatar as bases | Separação das bases |
| 7. Documentar | Dicionário de dados e README |

### 1. Verificar a qualidade dos dados

Dimensões, tipos, vazios, duplicados, período e perfil de cada coluna das 8 fontes, mais as checagens entre fontes: ids órfãos, código ERP, nome de filial e cobertura dos turnos. Resultado: 17 linhas duplicadas, 3 datas dd/mm, turnos com grafia irregular ou lançados no turno errado, nomes de filial com espaços e valores que não fecham (sinais, zeros, vazios, temperaturas impossíveis). Não há id órfão nem código ERP diferente do cadastro.

### 2. Selecionar os dados

| O quê | Decisão | Por quê |
| --- | --- | --- |
| Cardápio, desperdício, CMV e filiais | Entram nas bases | Têm o grão dia × filial × turno (ou somam até ele) |
| Termometria | Só tabela limpa | Todas as aferições são do almoço: no grão, jantar e ceia ficariam sem medida |
| Açougue, requisições e estoque | Só tabelas limpas | Grão de lote, de pedido D-1 ou foto de estoque, não de turno servido |
| `app_users` do `schema.sql` | Não é lido | Senhas legíveis no seed |
| `responsavel_tecnica`, `motivo_declarado`, `motivo_desvio` | Fora das bases | Dado de pessoa e texto livre; a causa padronizada já cobre |
| CMV %, margem e semáforos da origem | Recalculados | Dependem do custo e do pax que a limpeza corrige |

### 3. Limpar os dados

Só se corrige o que a própria linha (ou outra fonte) confirma. O que não dá para corrigir com segurança fica **marcado** e sai das médias.

| # | Problema | Decisão |
| --- | --- | --- |
| #1 | 17 linhas 100% duplicadas | Removidas |
| #2 | Turno escrito de vários jeitos | Minúsculas sem espaço (almoco, jantar, ceia) |
| #3 | 2 pesagens e 2 itens de CMV no turno errado | Turno corrigido pelo cardápio (refeições produzidas; faturamento) |
| #4 | Classe ABC irregular ou trocada | Curva ABC do insumo (A até 80% do CMV realizado, B até 95%) |
| #5 | Unidades misturadas e azeite em galão | kg, un e l pela embalagem; galão = 5 L (quantidades × 5, preço ÷ 5) |
| #6 | Nome de filial com espaços | A filial vem do cadastro por `id_filial` |
| #7 | 3 datas dd/mm/aaaa no cardápio | Convertidas |
| #8 | Peso, quantidade e apara negativos | Sinal corrigido |
| #9 | Custo 0 ou vazio, quantidade 0, pax servido 0 ou acima do previsto, custo do turno negativo, saldo negativo | Recuperados da própria linha ou de outra fonte (preço do insumo, CMV ÷ custo, peso × R$ 14,00, pax da balança, soma do CMV do turno, valor ÷ custo) |
| #10 | Temperatura sem vírgula (645 °C) | Dividida por 10 |
| #11 | Temperatura impossível ou vazia (−45 °C, 999 °C, −18,5 °C numa sobra) | Fora do índice térmico e da menor temperatura do turno |
| #12 | FC real menor que 1 | Recalculado (FC teórico × real ÷ prevista) |
| #13 | Peso limpo maior que o bruto (4 lotes) | Marcado; fora das médias de perda e FC |
| #14 | Entrega maior que o pedido ou o saldo (7) | Marcado; aguarda o CESIC |
| #15 | Azeite em frasco com números de outro item | Marcado; não convertido |
| #16 | Validade vazia ou incoerente | Marcado |
| #17 | Fornecedor ou lote vazio no açougue | Marcado |
| #18 | Tempo de rota negativo ou zero com transporte | Marcado |
| #19 | Valores fora do domínio do `schema.sql` | Convertidos (sobra_limpa, bovino, requisicao_d1...); CRITICO_DESCONGELAMENTO vira acima_do_limite, com a marca `critico_descongelamento` |

**Tratamento das pesagens (3.7).** As regras rodam sobre as 4.860 pesagens e ficam no log, mesmo quando não acham nenhum caso:

| Regra | Casos | Decisão |
| --- | --- | --- |
| Peso negativo | 3 | Sinal corrigido (#8) |
| Peso zero com 300 ou mais refeições servidas | 0 | Balança não usada: peso vira vazio |
| Pesagem acima de 500 g por refeição servida (acima do produzido) | 0 | Peso vira vazio e a pesagem é marcada |
| Soma do turno acima de 500 g por refeição | 0 | Checado |
| Refeições produzidas diferentes no mesmo turno | 0 | Checado |
| Sobra limpa abaixo de 60 °C | 274 | Mantidas; o risco térmico do turno vem do status sanitário |
| Preço por kg fora do padrão | 0 | Checado: sobra R$ 14,00; pré-preparo R$ 5,50; resto sem custo (regra do CESIC) |

### 4. Integrar os dados

O cardápio (2.160 turnos) recebe as pesagens válidas somadas por tipo de descarte, o CMV somado por turno e o cadastro da filial. Depois da limpeza, as três fontes cobrem exatamente os mesmos turnos: nenhum turno fica sem pesagem de resto nem sem CMV.

### 5. Construir os dados

| Bloco | Variáveis |
| --- | --- |
| Calendário | mês, dia do mês, dia da semana (1 = segunda), fim de semana, semana ISO |
| Turno e tipologia | ordem do turno; tipologia = segmento (industrial, hospitalar, escolar); tipo de operação; Hot Box |
| Pax | erro de previsão (previsto − servido) em refeições e %; pax servido do dia; ocupação da capacidade |
| Pesagens | sobra limpa, pré-preparo, resto e total em kg e em g por refeição servida; distância do resto até a meta; custo do desperdício por pax; menor temperatura da sobra; risco térmico; causa da sobra |
| CMV e desvios | CMV orçado por pax previsto; peso das proteínas; FC teórico e real médios; CMV realizado por pax; desvio do turno (R$ e %); maior desvio de um insumo; desvio de quantidade |
| Resultado | CMV orçado sobre o faturamento previsto; CMV % do faturamento; margem bruta; semáforos oficiais; acima da meta da filial |
| Marcadores da E5 e do painel E6 (5.3) | faixa de erro de previsão (mesmos cortes do painel); Z-score do resto e do desvio de CMV por filial e turno; anomalias (Z acima de +2); dias atípicos |
| Alvo | as duas condições, o motivo, a cobertura e `dia_nao_conforme` |

**Marcadores para a E5 e o painel E6 (5.3).** A seção confere as contagens com o painel e para se não baterem:

| Marcador | Resultado |
| --- | --- |
| `faixa_erro_pax` | menos de 2%: 681 · 2% a 4%: 690 · 4% a 6%: 713 · 6% ou mais: 76 turnos (o erro é arredondado a 2 casas, como na E3 e no Gold) |
| `anomalia_resto` / `anomalia_desvio` | 36 / 30 turnos, todos entre os não conformes (mesma regra das medidas Z do painel) |
| `dia_atipico` | 12 dias (144 turnos), um a cada ~15 dias, com resto médio do dia acima de 50 g |

### 6. Formatar as bases

A base modelável é a analítica menos 38 colunas. O motivo de cada uma está no dicionário (coluna "por que fica fora"):

1. **O que o plano manda tirar:** resto-ingesta, desvio de CMV e custo do desperdício.
2. **O que reconstrói o alvo:** o custo realizado do turno é a soma do CMV realizado, e realizado − orçado = desvio. Por isso saem CMV realizado, custo do turno, CMV % do faturamento, margem, semáforos, meta, quantidade real e FC real. O desperdício total sai porque soma o resto.
3. **O que descreve o cálculo do alvo:** as duas flags, o motivo, a cobertura e a contagem de pesagens. Também saem os Z-scores, as anomalias e o dia atípico, que vêm do resto e do desvio de CMV.
4. **Redundantes ou constantes:** código, nome e código ERP da filial; ano; mês e dia da semana em texto.
5. **Diagnóstico depois do serviço:** a causa da sobra.

`data` e `id_filial` ficam como chaves para separar treino e teste, não como variáveis do modelo.

**Para o Módulo 7:**

- **Linha de base por turno:** a ceia é não conforme em 100% dos turnos. Isso não é vazamento, é o padrão real. Mesmo assim, um modelo que só aprende "ceia" parece bom sem ajudar a operação, então vale compará-lo com essa linha de base.
- **Sobra, temperatura, pax servido, erro de pax e a faixa de erro** são medidos no fim do serviço. Para prever antes do turno, use só o que se sabe antes: calendário, turno, filial, prato, pax previsto, CMV orçado e faturamento previsto.
- **Separação temporal:** treinar nos primeiros meses e testar nos últimos, e deixar a imputação (pré-preparo vazio em 1.620 turnos) dentro do pipeline.

### 7. Documentar

O `dicionario_dados.md` e o `.csv` trazem tipo, unidade, regra e o motivo de cada coluna fora da modelável. O `log_tratamento.csv` registra as 88 decisões (42 tratadas, 32 checadas, 8 pendentes, 4 contornadas e 2 parciais), cada uma com o número do problema da planilha tratada.

## Os 22 problemas da E2 e onde cada um foi tratado

| # E2 | Problema | Na E4 |
| --- | --- | --- |
| 1 | Linhas 100% duplicadas | 3.1 (#1) |
| 2 | Turno escrito de vários jeitos | 3.3 a 3.5 e 3.8 (#2) |
| 3 | Lançamento no turno errado | 3.4 e 3.5 (#3) |
| 4 | Pax servido 0, vazio ou maior que o previsto | 3.4 e 3.6 (#9) |
| 5 | Custo do turno negativo ou vazio | 3.6 (#9) |
| 6 | Senhas legíveis no `schema.sql` | 2: `app_users` não é lido |
| 7 | Custo unitário 0 e quantidade negativa ou zero | 3.5 (#8, #9) |
| 8 | FC real menor que 1 | 3.5 (#12) |
| 9 | Peso negativo e custo vazio | 3.4 (#8, #9) |
| 10 | Temperatura impossível | 3.4 e 3.8 (#10, #11) |
| 11 | Unidades misturadas e azeite em galão | 3.8 (#5) |
| 12 | Item com números de outro item | 3.8 (#15), marcado |
| 13 | Peso limpo maior que o bruto | 3.8 (#13), marcado |
| 14 | Entrega maior que o pedido ou o saldo | 3.8 (#14), marcado |
| 15 | Data dd/mm/aaaa | 3.3 (#7) |
| 16 | CSVs diferentes das tabelas do banco | 3.4, 3.8 (#19) |
| 17 | Classe ABC escrita de 7 jeitos | 3.5 (#4) |
| 18 | Nome da filial com espaços | 3.4 (#6) |
| 19 | Validade incoerente ou vazia | 3.8 (#16), marcado |
| 20 | Fornecedor ou lote vazio | 3.8 (#17), marcado |
| 21 | Tempo de rota incoerente | 3.8 (#18), marcado |
| 22 | O JSON conta as duplicadas | 1 e 3.1: as contagens das bases são sem duplicadas |

## O que mudou em relação à versão de março

| Antes (base de março, 5 CSVs) | Agora (base de 6 meses, 8 CSVs) |
| --- | --- |
| 16 linhas (4 dias, 4 filiais) | 2.160 turnos (180 dias, 5 filiais) |
| Resto por refeição produzida | Resto por refeição **servida** (regra do CESIC) |
| Desvio de CMV do dia, rateado entre os turnos | Desvio de CMV **do turno** (o CMV agora tem turno) |
| Margem de cenário (R$ 15,40, CMV parcial) | CMV % e margem **oficiais**, com o faturamento do cardápio |
| Erro de pax por proxy (mediana) | Erro de pax **real** (previsto − servido) |
| Tipologia = tipo de operação | Tipologia = **segmento** (industrial, hospitalar, escolar) |
| Açougue e requisições sem chave com as filiais | Todas as fontes ligadas por `id_filial` e código ERP |
| Galão sem conversão | Galão = 5 L |

## Pendências com o CESIC

1. Valor correto das 7 entregas acima do pedido ou do saldo (#14).
2. Números certos das 2 requisições e do lote de azeite em frasco (#15).
3. Validades vazias ou incoerentes (#16), fornecedor e lote vazios no açougue (#17) e tempos de rota incoerentes (#18).
4. Os 4 lotes do açougue com peso limpo maior que o bruto (#13).
