# Sprint 1 · 01-quality: Data Quality Gate e exploração dos CSVs do GastroCore

> Análise exploratória dos dados sintéticos, antes de qualquer modelo: perfil de cada arquivo, comportamento dos números, o que parece estranho e as perguntas para validar com a nutricionista RT.
> O dicionário de dados validado está em [`Dicionário de Dados do GastroCore.md`](<../../../../Dicionário de Dados do GastroCore.md>), na raiz. Aqui não repetimos o dicionário: o foco é o gate e o que os números mostram.

## Resumo

- **Os cálculos batem, os registros é que são incompletos.** Não há nulos nem duplicatas, e todas as fórmulas conferidas (PL, perda, FC, CMV, desvio, pendência, valor) batem linha a linha. Os problemas estão em cobertura (dias, turnos e filiais sem registro), em categorias não padronizadas e em dois cenários de unidades que não se ligam.
- **A Suape concentra o problema de desperdício.** As 4 medições de resto-ingesta da Suape passam da meta de 35 g (média de 45,9 g) e ela tem a maior sobra limpa por refeição (21,7 g, o dobro de Recife). As duas sobras em risco térmico (< 60 °C) também são dela. Se a regra de Hot Box (≥ 65 °C) valer para a Suape, as 5 sobras ficam fora.
- **No beneficiamento, 8 dos 18 lotes de proteína passam do limite de perda**, 5 deles na IND-01. A perda total é de 23,3% do peso bruto: 43% vem de apara, 30% de rejeito e 27% de degelo.
- **As requisições D-1 não conversam com o beneficiamento.** Só 1 dos 18 lotes beneficiados tem requisição, e foi feita no mesmo dia (não D-1). As 7 compras (R$ 14.179) seguem sem nenhuma entrega.
- **O mesmo conceito aparece com nomes diferentes em cada arquivo:** três taxonomias de proteína, três grafias de turno, quatro unidades de medida e nomes de item diferentes para o mesmo produto. O acém tem quatro fatores de correção diferentes (1,25 a 1,47).
- **18 perguntas para a RT** estão em [`perguntas_rt.md`](perguntas_rt.md). As 5 marcadas com ★ travam a Sprint 2.

## O que tem nesta pasta

| Arquivo | O que é |
| --- | --- |
| `dq_gate.py` | **Data Quality Gate** sobre a base de 6 meses (seção logo abaixo) |
| `eda_01_quality.py` | Script reproduzível: lê os CSVs de `docs/`, grava `outputs/` e `figs/` e imprime todos os números usados aqui |
| `outputs/perfil_arquivos.csv`, `outputs/perfil_colunas.csv` | Perfil de arquivos e colunas (tipo, nulos, únicos, zeros, faixas, valores) |
| `outputs/*_checagens.csv` | Conferência das fórmulas, linha a linha, por arquivo |
| `outputs/*_enriquecido.csv` | Cada CSV com as colunas derivadas usadas na análise (degelo %, valor entregue, g por refeição etc.) |
| `outputs/desperdicio_cobertura_registros.csv`, `outputs/requisicoes_x_proteinas.csv`, `outputs/consumo_cmv_abc_recalculada.csv`, `outputs/dominios_entre_arquivos.csv` | Tabelas de apoio dos achados |
| `figs/` | Os 4 gráficos deste relatório |
| `perguntas_rt.md` | Perguntas de negócio para a nutricionista RT |
| `perguntas_rt_grupo.md` | Versão curta das mesmas perguntas, para enviar no grupo |

Como rodar, a partir da raiz do repositório:

```bash
pip install pandas matplotlib
python analytics/squads/da-evoluiti/01-quality/eda_01_quality.py
```

## Data Quality Gate (base de 6 meses)

O `dq_gate.py` é o gate da Sprint 1: roda sobre os **8 CSVs da base de 6 meses** (`dados_brutos/`) e grava o relatório de inconsistências em `outputs/gate/`.

```bash
pip install pandas
python analytics/squads/da-evoluiti/01-quality/dq_gate.py              # relatório
python analytics/squads/da-evoluiti/01-quality/dq_gate.py --estrito    # termina com erro se uma regra obrigatória reprovar
```

| Código | Regra obrigatória da sprint | Inconsistências no dado bruto |
| --- | --- | --- |
| R01 | PB >= PL | 4 lotes |
| R02, R03 | FC >= 1 (açougue e consumo) | 4 e 4 |
| R04, R05 | Insumos vencidos (estoque em 14/12/2026 e lote vencido entregue em requisição) | 7 e 1 |
| R06 | Ruptura: saldo <= estoque mínimo | 8 lotes |
| R07 | Zero chaves órfãs (id_filial e unidade ERP contra o cadastro) | 0 ✅ |
| R08 | Pesagem ou consumo sem turno no cardápio | 1 (consumo de jantar em Vitória, que não serve jantar) |

Mais 6 regras de alerta: 17 duplicadas, 3 datas DD/MM/AAAA, 2 saldos negativos, FC × PB ÷ PL, 129 pedidos com saldo abaixo do mínimo e 2 lotes com validade antes do recebimento.

| Arquivo em `outputs/gate/` | O que é |
| --- | --- |
| `dq_relatorio.md` | Resumo por regra, com o tratamento que a E3 e a E4 aplicam |
| `dq_resumo.csv` | O mesmo resumo em CSV |
| `dq_inconsistencias.csv` | Uma linha por registro reprovado, com a chave e o valor que falhou |

"Reprovado" quer dizer que o dado bruto tem o problema. A camada de qualidade da E3 e a E4 tratam ou marcam cada caso, e os números batem com o painel (7 lotes vencidos, 8 abaixo do mínimo, 4 lançamentos inválidos no açougue).

> As seções abaixo são a exploração da Sprint 1, feita sobre a base antiga de 5 CSVs em `docs/`.

## 1. Perfil dos 5 CSVs

| Arquivo | Linhas | Colunas | Nulos | Duplicadas | Período | Unidades |
| --- | --- | --- | --- | --- | --- | --- |
| `gastrocore_filiais_pe.csv` | 5 | 11 | 0 | 0 | cadastro | FIL-REC-01 a FIL-VIT-05 |
| `gastrocore_desperdicio_rdc216.csv` | 30 | 13 | 0 | 0 | 01 a 04/03/2026 | filiais 1 a 4 |
| `gastrocore_consumo_cmv.csv` | 20 | 17 | 0 | 0 | 01 a 04/03/2026 | filiais 1 a 4 |
| `gastrocore_processamento_proteinas.csv` | 18 | 15 | 0 | 0 | 02 a 14/11/2026 | IND-01, HOSP-02, ESC-03 |
| `gastrocore_requisicoes_compras.csv` | 18 | 13 | 0 | 0 | 02 a 13/11/2026 | IND-01, HOSP-02, ESC-03 |

**Leitura rápida do perfil**

- **Nenhum nulo, mas há zeros que significam "não se aplica".** No desperdício, 13 temperaturas e 13 custos estão em 0 (resto de prato) e 17 valores de resto-ingesta estão em 0 (sobra e apara). Como zero, eles puxam as médias para baixo: a temperatura média do arquivo dá 33,5 °C.
- **As datas vêm como texto `AAAA-MM-DD`** em todos os arquivos. Precisam virar tipo data na Silver.
- **Os textos livres** (`motivo_declarado`, `motivo_desvio`) são quase todos únicos, com 29 valores distintos em 30 linhas. Servem para leitura humana, não para agrupar.
- **A filial 5 (Vitória)** existe no cadastro, mas não aparece em nenhum arquivo de fatos.

### Perfil por coluna

Faixa = mínimo e máximo. Zeros = quantas linhas valem exatamente 0. Em colunas com até 8 valores distintos, a última coluna lista todos com a contagem.

#### `gastrocore_filiais_pe.csv`

| Coluna | Tipo | Nulos | Únicos | Zeros | Faixa (mín – máx) | Valores |
| --- | --- | --- | --- | --- | --- | --- |
| `id_filial` | inteiro | 0 | 5 | 0 | 1 – 5 | 1 (1); 2 (1); 3 (1); 4 (1); 5 (1) |
| `codigo_unidade` | texto | 0 | 5 |  |  | FIL-REC-01 (1); FIL-SUA-02 (1); FIL-CAR-03 (1); FIL-PET-04 (1); FIL-VIT-05 (1) |
| `nome_unidade` | texto | 0 | 5 |  |  | Cozinha Central Recife Antigo (1); Cozinha Satélite Complexo Suape (1); Unidade Polo Caruaru (1); Unidade Vale Petrolina (1); Refeitório Industrial Vitória (1) |
| `regiao` | texto | 0 | 5 |  |  | Metropolitana do Recife (1); Litoral Sul (1); Agreste Central (1); Sertão do São Francisco (1); Zona da Mata (1) |
| `cidade` | texto | 0 | 5 |  |  | Recife (1); Ipojuca (1); Caruaru (1); Petrolina (1); Vitória de Santo Antão (1) |
| `uf` | texto | 0 | 1 |  |  | PE (5) |
| `tipo_operacao` | texto | 0 | 5 |  |  | Cozinha Central (Produção & Distribuição) (1); Cozinha Satélite (Termofinalização) (1); Produção Local Mista (1); Produção Local Hospitalar/Corporativa (1); Refeitório Satélite (Regeneração) (1) |
| `capacidade_refeicoes_dia` | inteiro | 0 | 5 | 0 | 1400 – 4500 | 4500 (1); 3200 (1); 2800 (1); 2100 (1); 1400 (1) |
| `meta_cmv_percentual` | decimal | 0 | 5 | 0 | 32,5 – 35 | 32.5 (1); 34.0 (1); 33.0 (1); 35.0 (1); 33.5 (1) |
| `responsavel_tecnica` | texto | 0 | 5 |  |  | Dra. Mariana Albuquerque (CRN-6 4521) (1); Dra. Camila Cavalcanti (CRN-6 7812) (1); Dr. Rodrigo Bezerra (CRN-6 9340) (1); Dra. Larissa Vasconcelos (CRN-6 6129) (1); Dra. Juliana Mendes (CRN-6 8841) (1) |
| `status_operacional` | texto | 0 | 1 |  |  | Ativa (5) |

#### `gastrocore_desperdicio_rdc216.csv`

| Coluna | Tipo | Nulos | Únicos | Zeros | Faixa (mín – máx) | Valores |
| --- | --- | --- | --- | --- | --- | --- |
| `id_registro` | inteiro | 0 | 30 | 0 | 1 – 30 |  |
| `data_registro` | data (texto AAAA-MM-DD) | 0 | 4 |  | 2026-03-01 – 2026-03-04 | 2026-03-01 (13); 2026-03-02 (9); 2026-03-03 (4); 2026-03-04 (4) |
| `id_filial` | inteiro | 0 | 4 | 0 | 1 – 4 | 1 (12); 2 (9); 3 (5); 4 (4) |
| `nome_filial` | texto | 0 | 4 |  |  | Cozinha Central Recife Antigo (12); Cozinha Satelite Complexo Suape (9); Unidade Polo Caruaru (5); Unidade Vale Petrolina (4) |
| `turno` | texto | 0 | 3 |  |  | Almoco (26); Jantar (3); Ceia (1) |
| `tipo_descarte` | texto | 0 | 3 |  |  | Sobra Limpa (Nao Distribuida) (15); Resto Ingesta (Descarte Prato) (13); Perda em Pre-Preparo (Aparas) (2) |
| `peso_kg` | decimal | 0 | 30 | 0 | 8,5 – 58,4 |  |
| `custo_estimado_reais` | decimal | 0 | 18 | 13 | 0 – 434 |  |
| `refeicoes_produzidas_pax` | inteiro | 0 | 16 | 0 | 320 – 1920 |  |
| `resto_ingesta_por_pax_gramas` | decimal | 0 | 13 | 17 | 0 – 56,88 |  |
| `temp_afericao_celsius` | decimal | 0 | 18 | 13 | 0 – 69,2 |  |
| `status_sanitario` | texto | 0 | 4 |  |  | Conforme RDC 216 (13); Descarte Obrigatorio (13); Apara Organica (2); Risco Termico (<60C) (2) |
| `motivo_declarado` | texto | 0 | 29 |  |  | 29 textos distintos |

#### `gastrocore_consumo_cmv.csv`

| Coluna | Tipo | Nulos | Únicos | Zeros | Faixa (mín – máx) | Valores |
| --- | --- | --- | --- | --- | --- | --- |
| `id_consumo` | inteiro | 0 | 20 | 0 | 1 – 20 |  |
| `data_competencia` | data (texto AAAA-MM-DD) | 0 | 4 |  | 2026-03-01 – 2026-03-04 | 2026-03-01 (12); 2026-03-02 (3); 2026-03-04 (3); 2026-03-03 (2) |
| `id_filial` | inteiro | 0 | 4 | 0 | 1 – 4 | 1 (11); 2 (4); 3 (3); 4 (2) |
| `nome_filial` | texto | 0 | 4 |  |  | Cozinha Central Recife Antigo (11); Cozinha Satelite Complexo Suape (4); Unidade Polo Caruaru (3); Unidade Vale Petrolina (2) |
| `categoria_insumo` | texto | 0 | 8 |  |  | Hortifruti (6); Proteina Bovina (5); Proteina Ave (2); Graos e Cereais (2); Proteina Suina (2); Proteina Caprina/Bovina (1); Proteina Peixe (1); Laticinios (1) |
| `nome_insumo` | texto | 0 | 17 |  |  | 17 textos distintos |
| `qtd_prevista_kg` | decimal | 0 | 18 | 0 | 70 – 420 |  |
| `qtd_real_kg` | decimal | 0 | 20 | 0 | 72 – 432 |  |
| `custo_unitario_kg` | decimal | 0 | 17 | 0 | 4,8 – 44 |  |
| `cmv_orcado_reais` | decimal | 0 | 20 | 0 | 455 – 15840 |  |
| `cmv_realizado_reais` | decimal | 0 | 20 | 0 | 468 – 17512 |  |
| `desvio_cmv_reais` | decimal | 0 | 20 | 0 | 13 – 1672 |  |
| `desvio_cmv_percentual` | decimal | 0 | 17 | 0 | 1,67 – 20 |  |
| `classificacao_abc` | texto | 0 | 3 |  |  | Curva A (12); Curva B (5); Curva C (3) |
| `fator_correcao_teorico` | decimal | 0 | 11 | 0 | 1 – 1,35 |  |
| `fator_correcao_real` | decimal | 0 | 16 | 0 | 1,02 – 1,62 |  |
| `motivo_desvio` | texto | 0 | 20 |  |  | 20 textos distintos |

#### `gastrocore_processamento_proteinas.csv`

| Coluna | Tipo | Nulos | Únicos | Zeros | Faixa (mín – máx) | Valores |
| --- | --- | --- | --- | --- | --- | --- |
| `data_processamento` | data (texto AAAA-MM-DD) | 0 | 11 |  | 2026-11-02 – 2026-11-14 |  |
| `unidade_codigo` | texto | 0 | 3 |  |  | IND-01 (9); HOSP-02 (5); ESC-03 (4) |
| `turno` | texto | 0 | 3 |  |  | almoco (15); ceia (2); jantar (1) |
| `tipo_proteina` | texto | 0 | 6 |  |  | BOVINA (7); AVES (5); SUINA (2); EMBUTIDOS (2); PESCADOS (1); MIUDOS (1) |
| `nome_proteina` | texto | 0 | 16 |  |  | 16 textos distintos |
| `peso_bruto_kg` | decimal | 0 | 16 | 0 | 15 – 60 |  |
| `peso_pos_descong_kg` | decimal | 0 | 18 | 0 | 15 – 56 |  |
| `apara_kg` | decimal | 0 | 16 | 0 | 0,4 – 8,5 |  |
| `rejeito_kg` | decimal | 0 | 16 | 0 | 0,2 – 11,5 |  |
| `peso_limpo_kg` | decimal | 0 | 18 | 0 | 13,5 – 38 |  |
| `perda_total_kg` | decimal | 0 | 18 | 0 | 0,8 – 23 |  |
| `perda_pct` | decimal | 0 | 17 | 0 | 4 – 38,33 |  |
| `fator_correcao_real` | decimal | 0 | 15 | 0 | 1,04 – 1,62 |  |
| `limite_perda_pct` | decimal | 0 | 13 | 0 | 5 – 35 |  |
| `status_perda` | texto | 0 | 3 |  |  | DENTRO_DA_META (10); ACIMA_DO_LIMITE (7); CRITICO_DESCONGELAMENTO (1) |

#### `gastrocore_requisicoes_compras.csv`

| Coluna | Tipo | Nulos | Únicos | Zeros | Faixa (mín – máx) | Valores |
| --- | --- | --- | --- | --- | --- | --- |
| `tipo_movimento` | texto | 0 | 3 |  |  | requisicao_estoque (8); solicitacao_compra (7); transferencia_unidade (3) |
| `data_solicitacao` | data (texto AAAA-MM-DD) | 0 | 11 |  | 2026-11-02 – 2026-11-13 |  |
| `unidade_codigo` | texto | 0 | 3 |  |  | IND-01 (9); HOSP-02 (5); ESC-03 (4) |
| `turno` | texto | 0 | 3 |  |  | almoco (9); geral (7); ceia (2) |
| `categoria_item` | texto | 0 | 2 |  |  | SECOS (11); PROTEINAS (7) |
| `nome_item` | texto | 0 | 15 |  |  | 15 textos distintos |
| `unidade_medida` | texto | 0 | 4 |  |  | KG (14); UNI (2); UND (1); GL (1) |
| `saldo_estoque` | decimal | 0 | 18 | 0 | 4 – 190 |  |
| `qtd_solicitada` | decimal | 0 | 17 | 0 | 1,2 – 200 |  |
| `qtd_entregue` | decimal | 0 | 12 | 7 | 0 – 70 |  |
| `qtd_pendente` | decimal | 0 | 12 | 7 | 0 – 200 |  |
| `valor_unit_estimado` | decimal | 0 | 15 | 0 | 4,45 – 89 |  |
| `valor_total_estimado` | decimal | 0 | 18 | 0 | 17,76 – 3948 |  |

## 2. Desperdício e temperatura (RDC 216)

No total são 30 registros, com 849,5 kg descartados: 517,9 kg de resto de prato, 257,7 kg de sobra limpa e 73,9 kg de aparas. O custo estimado é de R$ 4.005, sendo R$ 3.599 em sobra limpa. O resto de prato não tem custo registrado.

![Resto-ingesta por registro](figs/01_resto_ingesta.png)

**Resto-ingesta**

- 5 dos 13 registros passam da meta de 35 g por refeição: os 4 da Suape e o jantar de Recife (01/03, 41,9 g). Nas outras filiais, os valores ficam entre 25,8 e 30,5 g.
- A média simples (34,9 g) e a ponderada pelas refeições (32,7 g) ficam dentro da meta. Isso esconde o problema concentrado na Suape, então o KPI precisa ser olhado por filial e turno.
- A ceia da Suape (56,9 g, com 320 refeições) é o único valor com Z > 2 (Z = 2,35). É também o único registro de ceia no arquivo.
- O índice é calculado com as refeições **produzidas** (conferido: peso × 1000 ÷ refeições, 13/13). A fórmula do KPI no `gastrocore_schema.json` fala em refeições **servidas**. Com sobra limpa em quase todo turno, servidas < produzidas, e o resto real por pessoa é maior que o registrado (pergunta 4).

![Temperatura das sobras limpas](figs/02_temperatura_sobras.png)

**Temperatura**

- O status bate com a regra de 60 °C: as 2 sobras abaixo de 60 °C (Suape, 01 e 02/03, 58,4 e 56,9 °C) estão como `Risco Termico`, e as 13 conformes vão de 61,5 a 69,2 °C.
- A Suape é cozinha satélite de termofinalização e recebe comida em Hot Box, cuja meta no briefing é ≥ 65 °C. Nenhuma das 5 sobras da Suape chega a 65 °C. Se essa regra valer para ela, são 5 não conformidades, não 2 (pergunta 2).
- Recife, Caruaru e Petrolina ficam entre 64,2 e 69,2 °C. Recife é sempre a mais quente (65,1 a 69,2 °C).
- As 2 aparas de pré-preparo (Recife) foram medidas a 18,2 e 17,9 °C e classificadas só como `Apara Organica`, sem avaliação sanitária (pergunta 6).

**Sobra limpa por refeição produzida**

| Filial | Registros | kg | R$ | g por refeição (média) |
| --- | --- | --- | --- | --- |
| FIL-SUA-02 | 5 | 113,0 | 1.582,00 | 21,7 |
| FIL-PET-04 | 2 | 27,9 | 390,60 | 16,8 |
| FIL-REC-01 | 5 | 87,8 | 1.220,00 | 10,6 |
| FIL-CAR-03 | 3 | 29,0 | 406,00 | 10,1 |

**O que parece estranho**

- **Cobertura irregular.** Nem todo dia, filial e turno tem os três tipos de registro. Petrolina não tem nada em 03 e 04/03. Caruaru não tem nada em 03/03, e em 04/03 só tem sobra. A Suape tem só sobra em 04/03, e na ceia tem só resto. O jantar só aparece em 01/03, e o pré-preparo só em Recife (01 e 02/03). A tabela completa está em `outputs/desperdicio_cobertura_registros.csv`.
- **Custo plano.** A sobra limpa custa sempre R$ 13,50 ou R$ 14,00/kg, seja arroz, sopa ou frango ensopado. A apara custa sempre R$ 5,50/kg. O custo é uma estimativa por tipo de descarte, não pelo prato (pergunta 9).
- **Turnos com denominadores diferentes.** O jantar de Recife (950 refeições) e a ceia da Suape (320) têm muito menos refeições que o almoço. Comparar g por refeição entre turnos exige cuidado.

## 3. Beneficiamento de proteínas

Foram 18 lotes, com 594 kg de peso bruto e 138,2 kg perdidos (23,3%). Todas as 8 checagens passam nas 18 linhas: PL = pós-degelo − apara − rejeito, perda = PB − PL, perda %, FC = PB ÷ PL, PB ≥ PL, FC ≥ 1, pós-degelo ≤ PB e status coerente com o limite (`outputs/proteinas_checagens.csv`).

![Perda no beneficiamento de proteínas](figs/03_proteinas_perda.png)

**De onde vem a perda**

| Tipo | Lotes | PB (kg) | Perda (kg) | Perda % (ponderada) | FC médio | Fora do limite |
| --- | --- | --- | --- | --- | --- | --- |
| SUINA | 2 | 58,0 | 16,6 | 28,6 | 1,40 | 2 |
| BOVINA | 7 | 284,0 | 69,8 | 24,6 | 1,31 | 3 |
| PESCADOS | 1 | 24,0 | 5,8 | 24,2 | 1,32 | 1 |
| AVES | 5 | 171,0 | 39,1 | 22,9 | 1,29 | 1 |
| MIUDOS | 1 | 22,0 | 4,6 | 20,9 | 1,26 | 1 |
| EMBUTIDOS | 2 | 35,0 | 2,3 | 6,6 | 1,08 | 0 |

- Do total perdido, 60,0 kg são de apara (43%), 40,9 kg de rejeito (30%) e 37,3 kg de degelo (27%).
- Por unidade, a IND-01 tem 5 dos 9 lotes fora do limite e perda ponderada de 25,5%. A HOSP-02 tem 2 de 5 (22,1%) e a ESC-03, 1 de 4 (18,9%).
- O lote mais distante do limite é o filé de frango da ESC-03 em 05/11: perda de 35% contra limite de 25%, o único `CRITICO_DESCONGELAMENTO`. O degelo dele foi de 15% do peso, contra 8% e 7,1% nos outros dois lotes do mesmo item.

**O que parece estranho**

- **A regra de "crítico" não é o degelo.** O filé de peixe da HOSP-02 perdeu 20% no degelo (o maior do arquivo) e está só como `ACIMA_DO_LIMITE` (pergunta 11).
- **O mesmo item varia muito entre lotes.** O filé de frango teve perda de 20%, 35% e 16,8%, com FC de 1,25, 1,54 e 1,20.
- **O limite é por item, não por tipo.** Na mesma categoria AVES, o limite vai de 15% (asinha) a 26% (coxa). A origem dos limites não está documentada (pergunta 10).
- **Perda exatamente igual ao limite conta como dentro.** Charque (22%) e bacon (10%) estão como `DENTRO_DA_META`.
- **As costelas têm muito rejeito.** O rejeito é 19,2% do peso na costela bovina (11,5 kg, o maior do arquivo) e 14% na costela suína. Provavelmente é osso, o que é perda esperada do corte e não desperdício (pergunta 12).
- **O nome nem sempre diz a conservação.** "Coxa com Sobrecoxa" e "Costela Bovina Serrada" não dizem se são congeladas, mas perderam peso no degelo (7,1% e 6,7%). Para analisar degelo, a conservação precisa virar uma coluna própria.

## 4. Requisições D-1

São 18 linhas, com R$ 17.887 solicitados, R$ 3.391 entregues e R$ 14.496 pendentes. As 3 checagens passam: pendente = solicitada − entregue, total = solicitada × unitário e entregue ≤ solicitada.

![Requisições: valor entregue x pendente](figs/04_requisicoes_valor.png)

| Tipo de movimento | Linhas | Solicitado (R$) | Entregue (R$) | Pendente (R$) | Linhas com pendência |
| --- | --- | --- | --- | --- | --- |
| `requisicao_estoque` | 8 | 2.291,46 | 2.211,96 | 79,50 | 2 |
| `transferencia_unidade` | 3 | 1.417,00 | 1.179,50 | 237,50 | 2 |
| `solicitacao_compra` | 7 | 14.179,00 | 0,00 | 14.179,00 | 7 |

**O que parece estranho**

- **Atendimento parcial com estoque sobrando.** No arroz da HOSP-02 (03/11), o saldo era de 190 kg, o pedido foi de 80 e a entrega, de 70. No caldo de galinha da ESC-03 (09/11), o saldo era de 9, o pedido de 3 e a entrega de 2.
- **Entregue maior que o saldo.** Na transferência de extrato de tomate da ESC-03, foram entregues 15 unidades com saldo de 12. Então o saldo deve ser da unidade que pede, não da que entrega. Não está documentado de qual estoque ele é (pergunta 16).
- **O saldo encadeia quando dá para conferir.** Açúcar da IND-01: saldo de 85, menos 60 entregues em 02/11, deixa 25, que é o saldo informado na compra de 06/11. É o único par item/unidade que se repete.
- **O "D-1" não aparece nos dados.** Cruzando com o beneficiamento pelo nome do item e pela unidade (`outputs/requisicoes_x_proteinas.csv`), só 1 dos 18 lotes beneficiados tem requisição: o filé de frango da IND-01, pedido e beneficiado no mesmo dia (02/11). Os outros 17 lotes (como 50 kg de acém da IND-01 em 02/11) não têm requisição (pergunta 14).
- **Beneficiamento sem estoque.** A compra de charque da IND-01 (10/11) informa saldo de 8 kg e nada entregue, mas em 12/11 foram beneficiados 25 kg de charque.
- **Compra sem fator de correção aparente.** Compras de proteína como 150 kg de filé de frango (ESC-03) não indicam se a quantidade é bruta ou limpa. Na mesma unidade, o FC desse item variou de 1,20 a 1,54 (pergunta 15).
- **Medidas misturadas.** São 14 linhas em KG, 2 em UNI, 1 em UND e 1 em GL. A embalagem vem dentro do nome ("Extrato de Tomate 1kg" medido em UNI, "Caldo de Galinha 1kg" em UND). Todas as 7 compras usam `turno = geral`.

## 5. Consumo e CMV (apoio às inconsistências)

Não estava no escopo direto do card, mas foi conferido porque cruza com proteínas e desperdício. As 6 checagens de fórmula passam nas 20 linhas.

- **O desvio é sempre positivo.** Nos 20 registros, o real superou o previsto, com desvio de 1,7% a 20%. Não há nenhum caso de consumo abaixo do previsto (pergunta 18).
- **O "FC real" é derivado, não medido.** Em 20 de 20 linhas, ele é igual a FC teórico × qtd real ÷ qtd prevista. Ou seja, todo o desvio de consumo é atribuído ao fator de correção.
- **A Curva ABC informada não se reproduz neste arquivo.** Recalculando 80/15/5 pelo valor realizado, 5 dos 17 itens mudam de classe. Coxa e sobrecoxa e queijo coalho passam de A para B; macaxeira, cenoura e feijão, de B para C. A ABC provavelmente foi calculada sobre outra base (`outputs/consumo_cmv_abc_recalculada.csv`).
- **As metas de CMV das filiais (32,5% a 35%) estão todas acima da meta do briefing (≤ 32%).** Pela régua do briefing, todas cairiam na faixa de "atenção" (32,1% a 36%) (pergunta 17).

## 6. Categorias não padronizadas e inconsistências entre arquivos

| Conceito | Como aparece | Onde |
| --- | --- | --- |
| Unidade | `id_filial` 1 a 5 / `FIL-REC-01`… vs `IND-01`, `HOSP-02`, `ESC-03` | desperdício, CMV e filiais vs proteínas e requisições. Não existe chave entre os dois cenários |
| Período | março/2026 vs novembro/2026 | desperdício e CMV vs proteínas e requisições. Não dá para cruzar no tempo |
| Turno | `Almoco`, `Jantar`, `Ceia` / `almoco`, `jantar`, `ceia` / `geral` | desperdício / proteínas / requisições (`geral` não é turno de produção) |
| Categoria de proteína | `Proteina Bovina`, `Proteina Ave`, `Proteina Caprina/Bovina`… / `BOVINA`, `AVES`, `MIUDOS`… / `PROTEINAS` | CMV / proteínas / requisições: três taxonomias |
| Nome do mesmo item | `Acem Bovina em Cubos` x `Acem Bovino Congelado`; `Coxa e Sobrecoxa Desossada` x `Coxa com Sobrecoxa`; `Carne Moida Patinho` x `Carne Moida Congelada`; `Peito de Frango Sem Osso` x `File de Frango Congelado` | CMV x proteínas e requisições. Juntar por nome não funciona sem de-para |
| Fator de correção do acém | 1,25 (teórico), 1,39 e 1,40 (CMV), "FC 1.28" (texto do desperdício), 1,47 (proteínas) | três arquivos, quatro valores (pergunta 13) |
| Status | frases (`Conforme RDC 216`, `Risco Termico (<60C)`) vs constantes (`DENTRO_DA_META`, `ACIMA_DO_LIMITE`) | desperdício vs proteínas |
| Unidade de medida | `KG`, `UNI`, `UND`, `GL` vs `kg`, `un`, `l` do `schema.sql` | requisições |
| Nome da filial | "Cozinha Satelite Complexo Suape" (fatos) vs "Cozinha Satélite Complexo Suape" (cadastro) | juntar sempre por `id_filial` |
| Responsável técnica | uma RT por filial de PE; nenhuma para IND-01, HOSP-02 e ESC-03 | filiais (pergunta 1) |
| Preço do mesmo produto | acém R$ 34,50/kg (CMV, cubos) vs R$ 32,90/kg (requisição, congelado); coxa R$ 16,50 (desossada) vs R$ 13,40 | períodos e cortes diferentes. Não é erro, mas não dá para usar um preço único |

## 7. Perguntas para a nutricionista RT

As 18 perguntas, agrupadas por tema e com o que motivou cada uma, estão em [`perguntas_rt.md`](perguntas_rt.md). As 5 prioritárias (★):

1. Quem valida cada base, já que cada filial tem uma RT e as unidades IND/HOSP/ESC não têm nenhuma?
2. Na Suape (Hot Box), a sobra deve ser avaliada pela regra de 60 °C ou de 65 °C?
3. O resto-ingesta deve ser calculado sobre refeições produzidas ou servidas?
4. De onde vêm os limites de perda de cada proteína?
5. A data da requisição D-1 é o dia do pedido ou o dia de uso, e todo beneficiamento deveria ter requisição?
