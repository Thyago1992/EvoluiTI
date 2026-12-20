# E3 – Consultas e Integração em SQL · Prato Certo

Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · Módulo 3 · versão 3 (16/12/2026), base de 6 meses

## Conteúdo

| Arquivo | O que é |
|---|---|
| `E3_consultas_prato_certo.sql` | Todas as consultas, comentadas, em 12 blocos: carga → integração → camada de qualidade → indicadores → alvo → bivariadas → rankings → açougue, compras, estoque e temperatura → conferência → resumo das correções → exportação. A entrega é só SQL: o próprio arquivo grava os CSVs |
| `resultados_csv/E3_*.csv` | Os 22 resultados exportados pelo bloco 11 (UTF-8, separador vírgula, decimal com ponto) |

## Como rodar

Na raiz do projeto (os 8 CSVs originais já estão em `dados_brutos/`), com a pasta `dados_tratados/` criada:

```
duckdb prato_certo.duckdb < E3/E3_consultas_prato_certo.sql
```

As consultas rodam e os 22 CSVs são gravados em `dados_tratados/`. Depois, a E4 confere suas bases com esses resultados e o `E6/E6_gold.sql` monta a camada Gold no mesmo banco. Funciona no DuckDB 1.1 ou superior (testado em 1.1.3 e 2.0.1), pela linha de comando ou num cliente como o DBeaver. Leva cerca de 3 segundos.

Para abrir um CSV no Excel com os acentos certos: Dados > Obter Dados > De Texto/CSV. O Power BI lê direto.

## Resultados exportados

| CSV | Pergunta que responde |
|---|---|
| `E3_q_integracao` | As 8 fontes cruzam? (23 testes de volume, duplicadas, ids, órfãos, código ERP, cobertura e formato de data) |
| `E3_q_qualidade` | O que a camada de qualidade corrigiu, com o número de linhas de cada correção |
| `E3_vw_dia_filial_turno` | **Visão principal**: 2.160 turnos (dia × filial × turno) com pax previsto e servido, kg, g por refeição servida, R$, CMV teórico × real, desvio %, CMV % do faturamento, margem, semáforo e o alvo `dia_nao_conforme`. Vai para o Python (E4) e o Power BI (E6) |
| `E3_q_tipologia_alvo` | Tipologia (segmento industrial, hospitalar, escolar) × alvo |
| `E3_q_filial_alvo` | Filial × alvo, com o motivo (resto ou CMV) e o CMV % contra a meta contratual |
| `E3_q_turno_alvo` | Turno × alvo |
| `E3_q_dia_semana_alvo` | Dia da semana × alvo |
| `E3_q_mes_alvo` | Mês × alvo (tendência nos 6 meses) |
| `E3_q_tipologia_turno_alvo` | Tipologia × turno × alvo |
| `E3_q_hotbox_alvo` | Filial com ou sem Hot Box × alvo, sobra e risco térmico |
| `E3_q_motivo_alvo` | Qual condição disparou o alvo |
| `E3_q_erro_pax_sobra` | Faixa de erro de previsão de pax × sobra limpa (hipótese H5) |
| `E3_q_grupo_insumo_desvio` | Categoria de insumo × perda em R$ (desvio de CMV) |
| `E3_q_desperdicio_por_pax` | Desperdício em kg, g/pax e R$/pax por filial |
| `E3_q_ranking_insumos` | Insumos críticos, com Curva ABC do desvio e a classe ABC do CMV |
| `E3_q_ranking_pratos_sobra` | Pratos com mais sobra limpa por refeição servida |
| `E3_q_causas_sobra` | Causas padronizadas da sobra limpa |
| `E3_q_proteinas_tipologia` | Açougue: perda, degelo e FC por tipologia e tipo de carne |
| `E3_q_requisicoes_resumo` | Requisições e compras por tipo e filial |
| `E3_q_estoque_status` | Estoque por filial e status FEFO |
| `E3_q_termometria_conformidade` | Índice de conformidade térmica por equipamento |
| `E3_q_conferencia` | Números de controle que E2, E4 e E6 devem repetir |

## Principais resultados

- **Integração:** 15 de 23 testes ok. Os 8 alertas são sujeiras da origem, todas resolvidas na camada de qualidade: 17 linhas duplicadas em 6 arquivos, 4 nomes de filial com espaços e 3 datas dd/mm no cardápio (que também aparecem como 3 turnos "sem pesagem" e "sem CMV" antes da conversão). Não há id_filial órfão nem código ERP diferente do mapeamento.
- **Cobertura:** depois da camada de qualidade, os 2.160 turnos têm cardápio, pesagem de resto e CMV. O alvo foi avaliado com as duas condições em todos.
- **Alvo:** 1.057 de 2.160 turnos não conformes (48,9%): 794 só pelo resto-ingesto, 142 só pelo CMV e 121 pelos dois.
- **Turno é o fator mais forte:** a ceia é não conforme em 100% dos turnos (48,5 g por refeição servida), o jantar em 53,3% e o almoço em 14,8%.
- **Tipologia:** hospitalar 54,8% e industrial 50,8%, contra escolar 33,6% (a filial escolar não tem ceia). Filiais com Hot Box: 56,2% contra 43,7%, e são as únicas com sobra em risco térmico (275 turnos).
- **CMV:** teórico R$ 7.045.253,47 × real R$ 7.587.670,86, desvio de 7,70%. 263 turnos passam de 10%. Proteínas respondem por 76,6% da perda em R$; hortifrúti e grãos têm o maior desvio percentual (cerca de 9%).
- **Resultado:** CMV de 37,0% do faturamento (faixa crítica acima de 36%); todas as filiais acima da meta contratual.
- **Erro de previsão de pax:** turnos com 6% ou mais de erro têm 23,2 g de sobra por refeição, contra cerca de 15 a 16 g nos demais.
- **Temperatura:** 96,7% de conformidade; a expedição em Hot Box tem 82,3%.

## Camada de qualidade (bloco 2)

O SQL aplica as mesmas correções da planilha `gastrocore_consolidado_tratado.xlsx`, e o resultado é igual linha a linha (conferido por um script independente em Python, 55 verificações, 0 falhas):

- linhas 100% duplicadas removidas;
- turno em minúsculas (almoco, jantar, ceia) e, quando o registro tem os números de outro turno, corrigido pelo cardápio (pax previsto no desperdício; faturamento no CMV);
- data dd/mm/aaaa do cardápio convertida;
- sinal invertido de peso, quantidade e apara; custo vazio da sobra = peso × R$ 14,00; refeições servidas 0 ou vazias = as das outras pesagens do turno;
- custo unitário 0 do CMV = preço do insumo; quantidade 0 = CMV ÷ custo; FC real menor que 1 recalculado;
- pax servido do cardápio 0 ou maior que o previsto = refeições servidas da balança; custo do turno negativo ou vazio = soma do CMV do turno;
- temperatura sem a vírgula (645 → 64,5) quando o status diz "conforme"; temperaturas impossíveis ficam fora do índice;
- açougue: lançamentos com peso limpo maior que o bruto ficam fora das médias (regra da CESIC: FC ≥ 1);
- unidades padronizadas pela embalagem; azeite em galão convertido para litros (1 galão = 5 L).

## Regras aplicadas

- Grão: dia × filial × turno, com o cardápio como base (2.160 turnos). Os JOINs usam `id_filial` + data + turno, nunca o nome.
- Resto-ingesto em g por refeição **servida** (regra da CESIC). Desvio de CMV do turno = (Σ realizado − Σ orçado) ÷ Σ orçado.
- CMV % = custo ÷ faturamento × 100 e margem pelas faixas oficiais do `gastrocore_schema.json` 2.2.0.
- Tipologia = `segmento_uan` (industrial, hospitalar, escolar); o tipo de operação fica como detalhe.
- `CRITICO_DESCONGELAMENTO` = acima do limite (resposta da CESIC). Resto-ingesto sem custo em R$.
- Nenhuma consulta lê `app_users` nem senhas do schema.sql.

## Limites

- Os dados são sintéticos e imitam a operação real; os valores pendentes (marcados em laranja na planilha tratada) ficam fora das médias ou são usados como vieram, conforme indicado no bloco 2.
- O desvio de CMV é quase constante entre filiais e meses (7,4% a 7,9%); a variação do alvo vem principalmente do resto-ingesto e do turno.
