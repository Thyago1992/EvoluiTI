# Dicionário de dados · E4

Gerado pelo `E4/E4_preparacao.ipynb`. Grão das duas bases: **dia × filial × turno** (2.160 turnos, 18/06 a 14/12/2026).

- `dados_tratados/base_analitica.csv`: todas as 77 colunas abaixo.
- `dados_tratados/base_modelavel.csv`: só as marcadas com **sim** na coluna *modelável* (39 colunas). `data` e `id_filial` ficam como chaves para separar treino e teste.
- Vazio quer dizer "não medido" (tipo sem pesagem no turno), nunca zero.
- Os números entre parênteses (#n) são os problemas da planilha `gastrocore_consolidado_tratado.xlsx`.

| coluna | tipo | unidade / valores | o que é | origem ou regra | modelável | por que fica fora |
| --- | --- | --- | --- | --- | --- | --- |
| `data` | data | AAAA-MM-DD | Dia do turno | cardápio (dd/mm convertidas) | sim | fica como chave (separar treino e teste), não como variável |
| `ano` | inteiro |  | Ano | data | não | constante no período |
| `mes` | texto | AAAA-MM | Mês | data | não | repete mes_num |
| `mes_num` | inteiro | 1 a 12 | Mês | data | sim |  |
| `dia_mes` | inteiro | 1 a 31 | Dia do mês | data | sim |  |
| `dia_semana_num` | inteiro | 1 a 7 | Dia da semana (1 = segunda, 7 = domingo) | data (ISO, igual à E3) | sim |  |
| `dia_semana` | texto | segunda a domingo | Dia da semana, sem acento | dia_semana_num | não | repete dia_semana_num |
| `fim_de_semana` | 0/1 |  | 1 se sábado ou domingo | dia_semana_num >= 6 | sim |  |
| `semana_iso` | inteiro |  | Semana do ano (ISO) | data | sim |  |
| `turno` | texto | almoco, jantar, ceia | Refeição do turno | cardápio, padronizado (#2) | sim |  |
| `ordem_turno` | inteiro | 1 a 3 | Ordem do turno no dia | almoco 1, jantar 2, ceia 3 | sim |  |
| `id_filial` | inteiro | 1 a 5 | Filial (chave do cadastro) | id_filial | sim | fica como chave (separar treino e teste), não como variável |
| `codigo_unidade` | texto | FIL-* | Código da filial | filiais | não | repete id_filial |
| `nome_filial` | texto |  | Nome da filial no cadastro | filiais.nome_unidade | não | repete id_filial |
| `tipologia` | texto | industrial, hospitalar, escolar | Segmento da filial (tipologia do CESIC) | filiais.segmento_uan | sim |  |
| `tipo_operacao` | texto |  | Tipo de operação da cozinha (central, satélite, mista...) | filiais | sim |  |
| `codigo_erp_unidade` | texto | IND-01, HOSP-02, ESC-03 | Unidade no GastroCore (kitchen_units.code) | filiais | não | repete a tipologia |
| `recebe_transporte_hotbox` | booleano |  | Filial recebe refeição transportada em Hot Box | filiais | sim |  |
| `capacidade_refeicoes_dia` | inteiro | refeições/dia | Capacidade máxima da filial | filiais | sim |  |
| `preco_contrato_pax_reais` | decimal | R$/refeição | Preço contratado por refeição | filiais | sim |  |
| `meta_cmv_percentual` | decimal | % | Meta contratual de CMV da filial | filiais | sim |  |
| `prato_principal` | texto |  | Prato principal do cardápio do turno | cardápio | sim |  |
| `pax_previsto` | inteiro | refeições | Refeições planejadas e produzidas | cardápio | sim |  |
| `pax_servido` | inteiro | refeições | Pessoas que comeram no turno | cardápio; 0 ou > previsto vem da balança (#9) | sim |  |
| `erro_pax` | inteiro | refeições | Erro de previsão (positivo = produziu mais do que serviu) | pax_previsto − pax_servido | sim |  |
| `erro_pax_pct` | decimal | % | Erro de previsão sobre o previsto | erro_pax ÷ pax_previsto x 100 | sim |  |
| `faixa_erro_pax` | texto | Menos de 2%, 2% a 4%, 4% a 6%, 6% ou mais | Faixa do erro de previsão de pax | erro_pax_pct arredondado a 2 casas (como E3 e E6) | sim |  |
| `pax_servido_dia` | inteiro | refeições | Refeições servidas no dia pela filial | soma de pax_servido por data x filial | sim |  |
| `ocupacao_capacidade_pct` | decimal | % | Refeições servidas no dia sobre a capacidade | pax_servido_dia ÷ capacidade x 100 | sim |  |
| `n_pesagens` | inteiro |  | Pesagens válidas no turno | contagem em desperdício | não | conta a pesagem de resto |
| `sobra_limpa_kg` | decimal | kg | Comida pronta que não foi servida. Vazio = sem pesagem | soma das pesagens de sobra limpa | sim |  |
| `sobra_limpa_g_pax` | decimal | g/refeição servida | Sobra limpa por refeição servida | sobra_limpa_kg x 1000 ÷ pax_servido | sim |  |
| `pre_preparo_kg` | decimal | kg | Cascas e aparas do pré-preparo. Vazio = sem pesagem | soma das pesagens de pré-preparo | sim |  |
| `pre_preparo_g_pax` | decimal | g/refeição servida | Pré-preparo por refeição servida | pre_preparo_kg x 1000 ÷ pax_servido | sim |  |
| `resto_ingesto_kg` | decimal | kg | Resto deixado nos pratos | soma das pesagens de resto-ingesto | não | define o alvo (resto-ingesta) |
| `resto_ingesto_g_pax` | decimal | g/refeição servida | Resto-ingesta por refeição servida (meta: até 35 g) | resto_ingesto_kg x 1000 ÷ pax_servido | não | define o alvo (resto-ingesta) |
| `desvio_resto_meta_g` | decimal | g/refeição servida | Distância do resto até a meta (positivo = acima) | resto_ingesto_g_pax − 35 | não | define o alvo (resto-ingesta) |
| `desperdicio_total_kg` | decimal | kg | Total descartado no turno | sobra + resto + pré-preparo | não | soma o resto-ingesta |
| `desperdicio_total_g_pax` | decimal | g/refeição servida | Total descartado por refeição servida | desperdicio_total_kg x 1000 ÷ pax_servido | não | soma o resto-ingesta |
| `custo_desperdicio_reais` | decimal | R$ | Custo do descarte (sobra R$ 14,00/kg; pré-preparo R$ 5,50/kg; resto sem custo) | soma de custo_estimado_reais | não | custo do desperdício (regra do plano) |
| `custo_desperdicio_por_pax` | decimal | R$/refeição servida | Custo do descarte por refeição servida | custo_desperdicio_reais ÷ pax_servido | não | custo do desperdício (regra do plano) |
| `temp_sobra_c` | decimal | °C | Menor temperatura válida das sobras do turno | mín. da temperatura entre −5 e 100 °C (#10, #11) | sim |  |
| `flag_risco_termico` | 0/1 |  | 1 se alguma pesagem do turno está em risco térmico | status_sanitario = risco_termico | sim |  |
| `causa_sobra` | texto |  | Causa padronizada da sobra limpa | desperdício.causa_padronizada | não | rótulo dado à sobra já pesada |
| `n_insumos` | inteiro |  | Insumos com CMV no turno | contagem em consumo_cmv | sim |  |
| `qtd_prevista_kg` | decimal | kg | Quantidade planejada dos insumos do turno | soma de qtd_prevista_kg | sim |  |
| `qtd_real_kg` | decimal | kg | Quantidade usada dos insumos do turno | soma de qtd_real_kg (#8, #9) | não | com a quantidade prevista e o custo devolve o desvio |
| `cmv_orcado_reais` | decimal | R$ | CMV teórico do turno | soma de cmv_orcado_reais | sim |  |
| `cmv_orcado_por_pax_previsto` | decimal | R$/refeição | CMV teórico por refeição planejada | cmv_orcado_reais ÷ pax_previsto | sim |  |
| `pct_proteina_cmv_orcado` | decimal | % | Peso das proteínas no CMV teórico | orçado de proteínas ÷ orçado x 100 | sim |  |
| `fc_teorico_medio` | decimal |  | Fator de correção da ficha técnica, médio ponderado | soma(FC teórico x prevista) ÷ soma(prevista) | sim |  |
| `fc_real_medio` | decimal |  | Fator de correção real, médio ponderado | soma(FC real x real) ÷ soma(real) (#12) | não | FC real = FC teórico x real ÷ prevista: devolve o desvio de quantidade |
| `cmv_realizado_reais` | decimal | R$ | CMV real do turno | soma de cmv_realizado_reais | não | realizado − orçado = desvio de CMV |
| `cmv_realizado_por_pax` | decimal | R$/refeição servida | CMV real por refeição servida | cmv_realizado_reais ÷ pax_servido | não | realizado − orçado = desvio de CMV |
| `desvio_cmv_reais` | decimal | R$ | Desvio de CMV do turno (positivo = gastou mais) | realizado − orçado | não | define o alvo (desvio de CMV) |
| `desvio_cmv_pct` | decimal | % | Desvio de CMV do turno sobre o orçado (gatilho: 10%) | (Σ realizado − Σ orçado) ÷ Σ orçado x 100 | não | define o alvo (desvio de CMV) |
| `maior_desvio_insumo_pct` | decimal | % | Maior desvio de um insumo no turno | máx. de desvio_cmv_pct dos insumos | não | desvio de CMV de um insumo do turno |
| `desvio_qtd_pct` | decimal | % | Quantidade real acima (+) ou abaixo (−) da prevista | (real ÷ prevista − 1) x 100 | não | desvio de quantidade: com custo fixo é o desvio de CMV |
| `faturamento_previsto_reais` | decimal | R$ | Faturamento planejado do turno | cardápio | sim |  |
| `faturamento_real_reais` | decimal | R$ | Faturamento do turno | cardápio | sim |  |
| `cmv_orcado_pct_faturamento_previsto` | decimal | % | CMV teórico sobre o faturamento previsto (plano do turno) | cmv_orcado_reais ÷ faturamento_previsto x 100 | sim |  |
| `custo_total_realizado_reais` | decimal | R$ | Custo realizado do turno | cardápio; negativo ou vazio = soma do CMV do turno (#9) | não | é a soma do CMV realizado do turno: devolve o desvio |
| `cmv_pct_faturamento` | decimal | % | CMV % do faturamento (≤ 32 saudável; ≤ 36 atenção; > 36 crítico) | custo ÷ faturamento real x 100 | não | vem do custo realizado: devolve o desvio |
| `margem_bruta_pct` | decimal | % | Margem bruta (> 55 verde; 30 a 55 âmbar; < 30 vermelho) | (faturamento − custo) ÷ faturamento x 100 | não | vem do custo realizado: devolve o desvio |
| `semaforo_cmv` | texto | verde, ambar, vermelho | Faixa oficial do CMV % | cmv_pct_faturamento | não | vem do custo realizado |
| `semaforo_margem` | texto | verde, ambar, vermelho | Faixa oficial da margem | margem_bruta_pct | não | vem do custo realizado |
| `acima_meta_cmv` | 0/1 |  | 1 se o CMV % passou da meta contratual da filial | cmv_pct_faturamento > meta_cmv_percentual | não | vem do custo realizado |
| `z_resto_g_pax` | decimal | desvios-padrão | Quanto o resto do turno está acima do normal da mesma filial e turno | Z-score por filial × turno, 180 dias (5.3) | não | Z-score do resto-ingesta (reconstrói o alvo) |
| `z_desvio_cmv` | decimal | desvios-padrão | Quanto o desvio de CMV do turno está acima do normal da mesma filial e turno | Z-score por filial × turno, 180 dias (5.3) | não | Z-score do desvio de CMV (reconstrói o alvo) |
| `anomalia_resto` | 0/1 |  | 1 se o Z do resto passa de +2 | z_resto_g_pax > 2 | não | vem do Z do resto-ingesta |
| `anomalia_desvio` | 0/1 |  | 1 se o Z do desvio de CMV passa de +2 | z_desvio_cmv > 2 | não | vem do Z do desvio de CMV |
| `dia_atipico` | 0/1 |  | 1 nos 12 dias em que o resto médio do dia foge do padrão dos 180 dias | Z do resto médio do dia > 2 (5.3) | não | vem do resto-ingesta médio do dia |
| `flag_resto_acima_35g` | 0/1 | vazio = não medido | Componente do alvo: resto acima de 35 g por refeição servida | resto_ingesto_g_pax > 35 | não | componente do alvo |
| `flag_cmv_acima_10pct` | 0/1 | vazio = não medido | Componente do alvo: desvio de CMV do turno acima de 10% | desvio_cmv_pct > 10 | não | componente do alvo |
| `motivo_alvo` | texto | so_resto, so_cmv, resto_e_cmv, conforme | Condição que fez o alvo valer 1 | flags do alvo | não | descreve por que o alvo é 1 |
| `cobertura_alvo` | texto | completo, parcial, sem medicao | Medidas disponíveis para o alvo | resto e CMV existem? | não | descreve quais medidas entraram no alvo |
| `dia_nao_conforme` | 0/1 |  | ALVO: 1 se resto > 35 g por refeição servida ou desvio de CMV do turno > 10% | regra do alvo (E1) | sim |  |
