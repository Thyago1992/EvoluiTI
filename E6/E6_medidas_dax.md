# E6 · Medidas DAX documentadas · Prato Certo

Todas as 106 medidas ficam na tabela `_Medidas`, organizadas em pastas. Percentuais são sempre razão das somas. Cores seguem as regras oficiais da CESIC e da RDC 216.

## 1. Alvo

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Turnos | Quantidade de turnos (dia × filial × turno) no filtro. | `#,0` | `COUNTROWS ( fato_cardapio )` |
| Turnos não conformes | Turnos com o alvo = 1: resto acima de 35 g por refeição servida ou desvio de CMV acima de 10%. | `#,0` | `SUM ( fato_cardapio[dia_nao_conforme] )` |
| % não conforme | Parte dos turnos que ficou fora da meta. | `0.0%` | `DIVIDE ( [Turnos não conformes], [Turnos] )` |
| Turnos com resto > 35 g | Turnos que passaram da meta de resto-ingesto. | `#,0` | `SUM ( fato_cardapio[flag_resto_acima_35g] )` |
| Turnos com desvio > 10% | Turnos em que o CMV realizado passou o orçado em mais de 10%. | `#,0` | `SUM ( fato_cardapio[flag_cmv_acima_10pct] )` |
| Pax previsto | Refeições previstas no cardápio. | `#,0` | `SUM ( fato_cardapio[pax_previsto] )` |
| Pax servido | Refeições efetivamente servidas. | `#,0` | `SUM ( fato_cardapio[pax_servido] )` |
| Erro de previsão % | Quanto o previsto ficou acima do servido, em % do previsto. | `0.0%` | `DIVIDE ( SUM ( fato_cardapio[erro_pax] ), [Pax previsto] )` |

## 2. Desperdício

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Resto-ingesto (kg) | Peso do resto devolvido nos pratos. | `#,0` | `SUM ( fato_cardapio[resto_ingesto_kg] )` |
| Sobra limpa (kg) | Peso da comida pronta que não foi servida. | `#,0` | `SUM ( fato_cardapio[sobra_limpa_kg] )` |
| Resto-ingesto (g/pax) | Resto por refeição servida, em gramas (meta da CESIC: até 35 g). | `#,0.0` | `DIVIDE ( [Resto-ingesto (kg)] * 1000, [Pax servido] )` |
| Sobra limpa (g/pax) | Sobra limpa por refeição servida, em gramas. | `#,0.0` | `DIVIDE ( [Sobra limpa (kg)] * 1000, [Pax servido] )` |
| Meta resto (g/pax) | Meta fixa de 35 g, para linhas de referência. | `0` | `35` |
| Desperdício (kg) | Soma das pesagens: sobra limpa, resto-ingesto e pré-preparo. | `#,0` | `SUM ( fato_desperdicio[peso_kg] )` |
| Desperdício (t) | O mesmo desperdício, em toneladas. | `#,0.0` | `DIVIDE ( [Desperdício (kg)], 1000 )` |
| Desperdício (g/pax) | Desperdício total por refeição servida. | `#,0.0` | `DIVIDE ( [Desperdício (kg)] * 1000, [Pax servido] )` |
| Custo do desperdício | Valor das pesagens (sobra e pré-preparo); o resto não tem custo, pois já está no CMV. | `\R\$ #,0` | `SUM ( fato_desperdicio[custo_reais] )` |
| Turnos em risco térmico | Turnos com sobra aferida abaixo de 60 °C (RDC 216). | `#,0` | `SUM ( fato_cardapio[flag_risco_termico] )` |

## 3. Custo e CMV

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Faturamento | Faturamento real dos turnos. | `\R\$ #,0` | `SUM ( fato_cardapio[faturamento_real_reais] )` |
| Custo realizado | Custo total realizado dos turnos (cardápio). | `\R\$ #,0` | `SUM ( fato_cardapio[custo_total_realizado_reais] )` |
| CMV % | Custo ÷ faturamento. Faixas: até 32% saudável, até 36% atenção, acima crítico. | `0.0%` | `DIVIDE ( [Custo realizado], [Faturamento] )` |
| Margem bruta % | (Faturamento − custo) ÷ faturamento. Faixas: acima de 55% verde, 30–55% âmbar, abaixo vermelho. | `0.0%` | `DIVIDE ( [Faturamento] - [Custo realizado], [Faturamento] )` |
| CMV orçado | Custo previsto pela ficha técnica. | `\R\$ #,0` | `SUM ( fato_cardapio[cmv_orcado_reais] )` |
| CMV realizado | Custo efetivo dos insumos. | `\R\$ #,0` | `SUM ( fato_cardapio[cmv_realizado_reais] )` |
| Desvio de CMV (R$) | Realizado − orçado, em reais. | `\R\$ #,0` | `SUM ( fato_cardapio[desvio_cmv_reais] )` |
| Desvio de CMV % | Desvio ÷ orçado (gatilho de auditoria: 10%). | `0.0%` | `DIVIDE ( [Desvio de CMV (R$)], [CMV orçado] )` |
| Meta desvio CMV % | Gatilho fixo de 10%, para linhas de referência. | `0%` | `0.10` |
| Meta CMV % (contrato) | Meta de CMV do contrato de cada filial, ponderada pelo faturamento quando há mais de uma. | `0.0%` | `DIVIDE ( SUMX ( VALUES ( dim_unidade[id_filial] ), CALCULATE ( MAX ( dim_unidade[meta_cmv_pct] ) ) * [Faturamento] ), [Faturamento] ) / 100` |
| CMV acima da meta (p.p.) | Distância entre o CMV e a meta do contrato, em pontos percentuais. | `+0.0;-0.0;0.0` | `( [CMV %] - [Meta CMV % (contrato)] ) * 100` |
| Faixa CMV | Texto da faixa do CMV: Saudável, Atenção ou Crítico. | `` | `SWITCH ( TRUE (), ISBLANK ( [CMV %] ), BLANK (), [CMV %] <= 0.32, "Saudável", [CMV %] <= 0.36, "Atenção", "Crítico" )` |
| Faixa margem | Texto da faixa da margem: Verde, Âmbar ou Vermelho. | `` | `SWITCH ( TRUE (), ISBLANK ( [Margem bruta %] ), BLANK (), [Margem bruta %] > 0.55, "Verde", [Margem bruta %] >= 0.30, "Âmbar", "Vermelho" )` |

## 4. Temperatura

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Aferições válidas | Aferições de temperatura com valor possível (exclui erros de sensor). | `#,0` | `SUM ( fato_termometria[afericao_valida] )` |
| Aferições conformes | Aferições dentro do limite da RDC 216 / CESIC. | `#,0` | `SUM ( fato_termometria[conforme] )` |
| Aferições fora da faixa | Aferições válidas fora do limite. | `#,0` | `[Aferições válidas] - [Aferições conformes]` |
| Conformidade térmica % | Aferições conformes ÷ aferições válidas. | `0.0%` | `DIVIDE ( [Aferições conformes], [Aferições válidas] )` |
| Temperatura média (°C) | Média das temperaturas aferidas. | `#,0.0` | `AVERAGE ( fato_termometria[temperatura_c] )` |
| Tempo de rota médio (min) | Tempo médio de transporte nas aferições com Hot Box. | `#,0.0` | `CALCULATE ( AVERAGE ( fato_termometria[tempo_rota_min] ), fato_termometria[houve_transporte] = "Sim" )` |

## 5. Insumos

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| CMV orçado (insumos) | CMV orçado aberto por insumo (mesmo total da página de custo). | `\R\$ #,0` | `SUM ( fato_consumo[cmv_orcado_reais] )` |
| CMV realizado (insumos) | CMV realizado aberto por insumo. | `\R\$ #,0` | `SUM ( fato_consumo[cmv_realizado_reais] )` |
| Desvio por insumo (R$) | Desvio de CMV de cada insumo, em reais. | `\R\$ #,0` | `SUM ( fato_consumo[desvio_cmv_reais] )` |
| Desvio por insumo % | Desvio ÷ orçado do insumo. | `0.0%` | `DIVIDE ( [Desvio por insumo (R$)], [CMV orçado (insumos)] )` |
| Participação no desvio % | Parte do desvio total que cabe a cada insumo. | `0.0%` | `DIVIDE ( [Desvio por insumo (R$)], CALCULATE ( [Desvio por insumo (R$)], ALLSELECTED ( dim_insumo ) ) )` |
| Desvio acumulado % | Curva de Pareto: desvio acumulado do maior para o menor insumo. | `0.0%` | `VAR Atual = [Desvio por insumo (R$)] VAR Acumulado = CALCULATE ( SUMX ( FILTER ( VALUES ( dim_insumo[nome_insumo] ), [Desvio por insumo (R$)] >= Atual ), [Desvio por insumo (R$)] ), ALLSELECTED ( dim_insumo ) ) VAR Total = CALCULATE ( [Desvio por insumo (R$)], ALLSELECTED ( dim_insumo ) ) RETURN IF ( ISBLANK ( Atual ), BLANK (), DIVIDE ( Acumulado, Total ) )` |
| Classe ABC (filtro atual) | Classe ABC recalculada com os filtros (A até 80%, B até 95%, C o resto). | `` | `SWITCH ( TRUE (), ISBLANK ( [Desvio acumulado %] ), BLANK (), [Desvio acumulado %] <= 0.80, "A", [Desvio acumulado %] <= 0.95, "B", "C" )` |
| Qtd prevista (kg) | Quantidade prevista de insumos. | `#,0` | `SUM ( fato_consumo[qtd_prevista_kg] )` |
| Qtd real (kg) | Quantidade real consumida. | `#,0` | `SUM ( fato_consumo[qtd_real_kg] )` |
| FC da ficha (médio) | Fator de correção previsto na ficha técnica (média das linhas). | `0.000` | `AVERAGE ( fato_consumo[fc_ficha] )` |
| FC real (médio) | Fator de correção real (média das linhas). | `0.000` | `AVERAGE ( fato_consumo[fc_real] )` |
| Deriva do FC | FC real − FC da ficha. Positivo = rende menos do que a ficha prevê. | `+0.000;-0.000;0.000` | `[FC real (médio)] - [FC da ficha (médio)]` |

## 6. Açougue

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Lotes processados | Lotes do açougue com lançamento válido (peso limpo até o bruto). | `#,0` | `CALCULATE ( COUNTROWS ( fato_proteinas ), fato_proteinas[lancamento_valido] = 1 )` |
| Peso bruto (kg) | Peso das carnes como chegaram. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[peso_bruto_kg] ), fato_proteinas[lancamento_valido] = 1 )` |
| Peso limpo (kg) | Peso aproveitável depois da limpeza. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[peso_limpo_kg] ), fato_proteinas[lancamento_valido] = 1 )` |
| Perda no açougue (kg) | Peso bruto − peso limpo. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[perda_total_kg] ), fato_proteinas[lancamento_valido] = 1 )` |
| Perda no açougue % | Perda ÷ peso bruto. | `0.0%` | `DIVIDE ( [Perda no açougue (kg)], [Peso bruto (kg)] )` |
| FC real do açougue | Peso bruto ÷ peso limpo (sempre maior ou igual a 1). | `0.00` | `DIVIDE ( [Peso bruto (kg)], [Peso limpo (kg)] )` |
| Limite de perda % (ponderado) | Limite de perda de cada corte, ponderado pelo peso bruto. | `0.0%` | `DIVIDE ( CALCULATE ( SUMX ( fato_proteinas, fato_proteinas[peso_bruto_kg] * fato_proteinas[limite_perda_pct] ), fato_proteinas[lancamento_valido] = 1 ), [Peso bruto (kg)] ) / 100` |
| Lotes acima do limite | Lotes com perda acima do limite (inclui crítico no degelo). | `#,0` | `CALCULATE ( [Lotes processados], fato_proteinas[status_perda] = "Acima do limite" )` |
| % lotes acima do limite | Parte dos lotes acima do limite. | `0.0%` | `DIVIDE ( [Lotes acima do limite], [Lotes processados] )` |
| Lotes críticos no degelo | Lotes marcados como crítico no descongelamento. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[critico_descongelamento] ), fato_proteinas[lancamento_valido] = 1 )` |
| Perda no degelo (kg) | Peso perdido ao descongelar. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[perda_degelo_kg] ), fato_proteinas[lancamento_valido] = 1 )` |
| Aparas (kg) | Peso retirado como aparas. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[apara_kg] ), fato_proteinas[lancamento_valido] = 1 )` |
| Rejeito (kg) | Peso descartado como impróprio. | `#,0` | `CALCULATE ( SUM ( fato_proteinas[rejeito_kg] ), fato_proteinas[lancamento_valido] = 1 )` |

## 7. Estoque

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Valor em estoque | Valor dos lotes em estoque em 14/12/2026. | `\R\$ #,0` | `SUM ( fato_estoque[valor_reais] )` |
| Lotes em estoque | Quantidade de lotes na foto do estoque. | `#,0` | `COUNTROWS ( fato_estoque )` |
| Valor vencido | Valor dos lotes com status vencido. | `\R\$ #,0` | `CALCULATE ( [Valor em estoque], fato_estoque[status_estoque] = "Vencido" )` |
| Valor vencendo | Valor dos lotes que vencem em até 5 dias. | `\R\$ #,0` | `CALCULATE ( [Valor em estoque], fato_estoque[status_estoque] = "Vencendo" )` |
| Valor em risco | Vencido + vencendo. | `\R\$ #,0` | `[Valor vencido] + [Valor vencendo]` |
| % do estoque em risco | Valor em risco ÷ valor em estoque. | `0.0%` | `DIVIDE ( [Valor em risco], [Valor em estoque] )` |
| Lotes abaixo do mínimo | Lotes com saldo igual ou menor que o estoque mínimo. | `#,0` | `SUM ( fato_estoque[abaixo_do_minimo] )` |
| Lotes pendentes com a CESIC | Lotes com dado a confirmar (validade antes do recebimento, embalagem trocada). | `#,0` | `SUM ( fato_estoque[pendente_cesic] )` |

## 8. Cores

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Cor CMV % | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `SWITCH ( TRUE (), ISBLANK ( [CMV %] ), BLANK (), [CMV %] <= 0.32, "#2E7D32", [CMV %] <= 0.36, "#F2A900", "#C62828" )` |
| Cor margem | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `SWITCH ( TRUE (), ISBLANK ( [Margem bruta %] ), BLANK (), [Margem bruta %] > 0.55, "#2E7D32", [Margem bruta %] >= 0.30, "#F2A900", "#C62828" )` |
| Cor resto | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( ISBLANK ( [Resto-ingesto (g/pax)] ), BLANK (), IF ( [Resto-ingesto (g/pax)] > 35, "#C62828", "#2E7D32" ) )` |
| Fundo resto | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( ISBLANK ( [Resto-ingesto (g/pax)] ), BLANK (), IF ( [Resto-ingesto (g/pax)] > 35, "#F8D7DA", "#D4EDDA" ) )` |
| Cor desvio CMV | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( ISBLANK ( [Desvio de CMV %] ), BLANK (), IF ( [Desvio de CMV %] > 0.10, "#C62828", "#2E7D32" ) )` |
| Cor perda açougue | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( ISBLANK ( [Perda no açougue %] ), BLANK (), IF ( [Perda no açougue %] > [Limite de perda % (ponderado)], "#C62828", "#2E7D32" ) )` |
| Cor classe ABC | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `SWITCH ( [Classe ABC (filtro atual)], "A", "#C62828", "B", "#F2A900", "C", "#6C757D" )` |
| Período selecionado | Texto com a primeira e a última data do filtro. | `` | `"De " & FORMAT ( MIN ( dim_tempo[data] ), "dd/mm/yyyy" ) & " a " & FORMAT ( MAX ( dim_tempo[data] ), "dd/mm/yyyy" )` |

## 9. Alertas

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Fundo alerta resto | Cor de fundo (vermelho ou âmbar claro) quando resto está fora da regra; vazio se está dentro. | `` | `IF ( [Resto-ingesto (g/pax)] > 35, "#F8D7DA" )` |
| Fundo alerta desvio | Cor de fundo (vermelho ou âmbar claro) quando desvio está fora da regra; vazio se está dentro. | `` | `IF ( [Desvio de CMV %] > 0.10, "#F8D7DA" )` |
| Fundo alerta CMV | Cor de fundo (vermelho ou âmbar claro) quando CMV está fora da regra; vazio se está dentro. | `` | `SWITCH ( TRUE (), [CMV %] > 0.36, "#F8D7DA", [CMV %] > 0.32, "#FFF3CD" )` |
| Fundo alerta perda | Cor de fundo (vermelho ou âmbar claro) quando perda está fora da regra; vazio se está dentro. | `` | `IF ( [Perda no açougue %] > [Limite de perda % (ponderado)], "#F8D7DA" )` |
| Fundo alerta estoque | Cor de fundo (vermelho ou âmbar claro) quando estoque está fora da regra; vazio se está dentro. | `` | `SWITCH ( SELECTEDVALUE ( fato_estoque[status_estoque] ), "Vencido", "#F8D7DA", "Vencendo", "#FFF3CD" )` |
| Fundo alerta risco térmico | Cor de fundo (vermelho ou âmbar claro) quando risco térmico está fora da regra; vazio se está dentro. | `` | `IF ( [Turnos em risco térmico] > 0, "#F8D7DA" )` |
| Cor alerta risco térmico | Número em vermelho quando há ocorrência de risco térmico. | `` | `IF ( [Turnos em risco térmico] > 0, "#C62828" )` |
| Cor alerta fora da faixa | Número em vermelho quando há ocorrência de fora da faixa. | `` | `IF ( [Aferições fora da faixa] > 0, "#C62828" )` |
| Cor alerta estoque em risco | Número em vermelho quando há ocorrência de estoque em risco. | `` | `IF ( [Valor em risco] > 0, "#C62828" )` |
| Cor alerta abaixo do mínimo | Número em vermelho quando há ocorrência de abaixo do mínimo. | `` | `IF ( [Lotes abaixo do mínimo] > 0, "#C62828" )` |
| Cor alerta degelo | Número em vermelho quando há ocorrência de degelo. | `` | `IF ( [Lotes críticos no degelo] > 0, "#C62828" )` |
| Cor alerta lotes acima | Número em vermelho quando há ocorrência de lotes acima. | `` | `IF ( [Lotes acima do limite] > 0, "#C62828" )` |
| Cor aferição | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( SUM ( fato_termometria[conforme] ) = 0, "#C62828", "#2E7D32" )` |
| Cor causa | Cor da formatação condicional (verde, âmbar ou vermelho) conforme a regra oficial. | `` | `IF ( SELECTEDVALUE ( fato_desperdicio[causa] ) = "Atraso no transporte (Hot Box)", "#C62828", "#1F4E79" )` |
| Fundo alerta Z resto | Cor de fundo (vermelho ou âmbar claro) quando Z resto está fora da regra; vazio se está dentro. | `` | `IF ( [Z resto (g/pax)] > 2, "#F8D7DA" )` |
| Fundo alerta Z desvio | Cor de fundo (vermelho ou âmbar claro) quando Z desvio está fora da regra; vazio se está dentro. | `` | `IF ( [Z desvio CMV] > 2, "#F8D7DA" )` |
| Cor alerta anomalias resto | Número em vermelho quando há ocorrência de anomalias resto. | `` | `IF ( [Anomalias de resto] > 0, "#C62828" )` |
| Cor alerta anomalias desvio | Número em vermelho quando há ocorrência de anomalias desvio. | `` | `IF ( [Anomalias de desvio] > 0, "#C62828" )` |

## 10. Comensais

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Erro de previsão (pax) | Previsto − servido, em refeições. | `#,0` | `SUM ( fato_cardapio[erro_pax] )` |
| Taxa de comparecimento % | Servido ÷ previsto. | `0.0%` | `DIVIDE ( [Pax servido], [Pax previsto] )` |
| Turnos com erro de 6% ou mais | Turnos em que o previsto passou o servido em 6% ou mais. | `#,0` | `CALCULATE ( [Turnos], fato_cardapio[faixa_erro_pax] = "6% ou mais" )` |
| Pax previsto por dia | Refeições previstas por dia (média), para comparar meses com número diferente de dias. | `#,0` | `DIVIDE ( [Pax previsto], DISTINCTCOUNT ( fato_cardapio[data] ) )` |
| Pax servido por dia | Refeições servidas por dia (média). | `#,0` | `DIVIDE ( [Pax servido], DISTINCTCOUNT ( fato_cardapio[data] ) )` |
| Ocupação da capacidade % | Refeições servidas ÷ capacidade diária da filial nos dias com operação. | `0.0%` | `DIVIDE ( [Pax servido], SUMX ( SUMMARIZE ( fato_cardapio, fato_cardapio[data], dim_unidade[id_filial], dim_unidade[capacidade_refeicoes_dia] ), dim_unidade[capacidade_refeicoes_dia] ) )` |

## 11. Anomalias

| Medida | O que calcula | Formato | DAX |
| --- | --- | --- | --- |
| Z resto (g/pax) | Quantos desvios-padrão o resto do turno está acima do normal da mesma filial e turno. | `+0.00;-0.00;0.00` | `VAR f = SELECTEDVALUE ( fato_cardapio[id_filial] ) VAR tu = SELECTEDVALUE ( fato_cardapio[turno] ) VAR Base = CALCULATETABLE ( fato_cardapio, REMOVEFILTERS ( fato_cardapio ), REMOVEFILTERS ( dim_tempo ), REMOVEFILTERS ( dim_unidade ), REMOVEFILTERS ( dim_turno ), REMOVEFILTERS ( dim_receita ), fato_cardapio[id_filial] = f, fato_cardapio[turno] = tu ) VAR Media = AVERAGEX ( Base, DIVIDE ( fato_cardapio[resto_ingesto_kg] * 1000, fato_cardapio[pax_servido] ) ) VAR DP = STDEVX.P ( Base, DIVIDE ( fato_cardapio[resto_ingesto_kg] * 1000, fato_cardapio[pax_servido] ) ) RETURN IF ( HASONEVALUE ( fato_cardapio[id_filial] ) && HASONEVALUE ( fato_cardapio[turno] ) && HASONEVALUE ( fato_cardapio[data] ), DIVIDE ( [Resto-ingesto (g/pax)] - Media, DP ) )` |
| Z desvio CMV | O mesmo, para o desvio de CMV do turno. | `+0.00;-0.00;0.00` | `VAR f = SELECTEDVALUE ( fato_cardapio[id_filial] ) VAR tu = SELECTEDVALUE ( fato_cardapio[turno] ) VAR Base = CALCULATETABLE ( fato_cardapio, REMOVEFILTERS ( fato_cardapio ), REMOVEFILTERS ( dim_tempo ), REMOVEFILTERS ( dim_unidade ), REMOVEFILTERS ( dim_turno ), REMOVEFILTERS ( dim_receita ), fato_cardapio[id_filial] = f, fato_cardapio[turno] = tu ) VAR Media = AVERAGEX ( Base, DIVIDE ( fato_cardapio[desvio_cmv_reais], fato_cardapio[cmv_orcado_reais] ) ) VAR DP = STDEVX.P ( Base, DIVIDE ( fato_cardapio[desvio_cmv_reais], fato_cardapio[cmv_orcado_reais] ) ) RETURN IF ( HASONEVALUE ( fato_cardapio[id_filial] ) && HASONEVALUE ( fato_cardapio[turno] ) && HASONEVALUE ( fato_cardapio[data] ), DIVIDE ( [Desvio de CMV %] - Media, DP ) )` |
| Anomalias de resto | Turnos com Z de resto acima de +2. | `#,0` | `COUNTROWS ( FILTER ( SUMMARIZE ( fato_cardapio, fato_cardapio[data], fato_cardapio[id_filial], fato_cardapio[turno] ), [Z resto (g/pax)] > 2 ) )` |
| Anomalias de desvio | Turnos com Z de desvio de CMV acima de +2. | `#,0` | `COUNTROWS ( FILTER ( SUMMARIZE ( fato_cardapio, fato_cardapio[data], fato_cardapio[id_filial], fato_cardapio[turno] ), [Z desvio CMV] > 2 ) )` |
