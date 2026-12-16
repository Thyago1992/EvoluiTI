-- =============================================================================
-- PRATO CERTO · E3 – Consultas e Integração em SQL (DuckDB 1.1 ou superior; testado em 1.1.3 e 2.0.1)
-- Projeto Integrador APONTI · Desafio de Análise de Dados CESIC / GastroCore ERP
-- Versão 3 · 16/12/2026 · base de 6 meses (18/06 a 14/12/2026, 8 CSVs)
--
-- COMO RODAR (a partir da raiz do projeto, com a pasta dados_tratados/ criada)
--     duckdb prato_certo.duckdb < sql/E3_consultas_prato_certo.sql
--   Roda todas as consultas e grava os resultados em dados_tratados/E3_*.csv (bloco 11).
--   Também funciona no DBeaver ou em qualquer cliente DuckDB.
--
-- O QUE ESTE ARQUIVO FAZ (roteiro do E3)
--     Bloco 0  carga dos 8 CSVs, fiel ao arquivo (bronze)
--     Bloco 1  checagem de integração: chaves, duplicados, órfãos, cobertura entre fontes
--     Bloco 2  camada de qualidade (silver): as mesmas correções da planilha tratada
--     Bloco 3  balança no grão dia × filial × turno (kg, R$, g/pax por refeição servida)
--     Bloco 4  CMV teórico × real e desvio (%) no grão dia × filial × turno
--     Bloco 5  JOIN das fontes + CASE WHEN do alvo dia_nao_conforme
--     Bloco 6  análises bivariadas com o alvo
--     Bloco 7  rankings: insumos críticos, pratos e causas de sobra limpa
--     Bloco 8  açougue, compras, estoque e temperatura
--     Bloco 9  conferência: números que E2, E4 e E6 devem repetir
--     Bloco 10 resumo das correções feitas pela camada de qualidade
--     Bloco 11 exportação dos resultados em CSV
--
-- GRÃO E ALVO
--     Grão analítico: DIA × FILIAL × TURNO (o mesmo do cardápio e do CMV): 2.160 turnos.
--     dia_nao_conforme = 1 quando resto-ingesto > 35 g por refeição SERVIDA
--                        OU desvio de CMV do turno > 10%; caso contrário, 0.
--     Desvio do turno = (Σ CMV realizado − Σ CMV orçado) ÷ Σ CMV orçado dos insumos do turno.
--     Limites na tabela param_alvo (bloco 5).
--
-- REGRAS OFICIAIS DA CESIC (gastrocore_schema.json 2.2.0 e respostas de 16/12/2026)
--     * resto g/pax = peso do resto ÷ refeições servidas (não as produzidas);
--     * resto-ingesto não tem custo em R$ (já está no CMV); sobra limpa carrega o custo da perda;
--     * CMV % = custo ÷ faturamento × 100 (≤ 32 saudável; 32,1–36 atenção; > 36 crítico);
--       margem = (faturamento − custo) ÷ faturamento × 100 (> 55 verde; 30–55 âmbar; < 30 vermelho);
--     * FC = peso bruto ÷ peso limpo, sempre ≥ 1; CRITICO_DESCONGELAMENTO é um caso de acima do limite;
--     * galão (GL) = 5 L; ausência de linha = falta de lançamento, não zero;
--     * tipologia = segmento_uan da filial (industrial, hospitalar, escolar).
--     Nenhuma consulta lê app_users nem qualquer senha do schema.sql.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 0. CARGA BRONZE – fiel ao arquivo
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE bronze_filiais     AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_filiais_pe.csv', header = true);
CREATE OR REPLACE TABLE bronze_desperdicio AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_desperdicio_rdc216.csv', header = true);
CREATE OR REPLACE TABLE bronze_cmv         AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_consumo_cmv.csv', header = true);
CREATE OR REPLACE TABLE bronze_cardapio    AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_cardapios_faturamento.csv', header = true,
                                                                          types = {'data_competencia': 'VARCHAR'});
CREATE OR REPLACE TABLE bronze_proteinas   AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_processamento_proteinas.csv', header = true);
CREATE OR REPLACE TABLE bronze_requisicoes AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_requisicoes_compras.csv', header = true);
CREATE OR REPLACE TABLE bronze_estoque     AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_estoque_lotes.csv', header = true);
CREATE OR REPLACE TABLE bronze_termometria AS SELECT * FROM read_csv_auto('dados_brutos/gastrocore_termometria_rdc216.csv', header = true);


-- -----------------------------------------------------------------------------
-- 1. CHECAGEM DE INTEGRAÇÃO – antes de cruzar, provar que as chaves batem
--    "resultado" é a contagem encontrada; "esperado" indica integração correta.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE tmp_integracao AS
SELECT 'linhas desperdicio (com duplicadas)'  AS teste, count(*) AS resultado, 4864 AS esperado FROM bronze_desperdicio
UNION ALL SELECT 'linhas cmv (com duplicadas)',        count(*), 8644 FROM bronze_cmv
UNION ALL SELECT 'linhas cardapio (com duplicadas)',   count(*), 2162 FROM bronze_cardapio
UNION ALL SELECT 'linhas termometria (com duplicadas)', count(*), 4143 FROM bronze_termometria
UNION ALL SELECT 'linhas proteinas (com duplicadas)',  count(*), 438 FROM bronze_proteinas
UNION ALL SELECT 'linhas requisicoes (com duplicadas)', count(*), 438 FROM bronze_requisicoes
UNION ALL SELECT 'linhas estoque',                     count(*), 130 FROM bronze_estoque
UNION ALL SELECT 'linhas filiais',                     count(*), 5 FROM bronze_filiais
-- 1a. Linhas 100% duplicadas (a origem traz algumas; o silver remove)
UNION ALL SELECT 'linhas duplicadas desperdicio', (SELECT count(*) FROM bronze_desperdicio) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_desperdicio)), 0
UNION ALL SELECT 'linhas duplicadas cmv',         (SELECT count(*) FROM bronze_cmv) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_cmv)), 0
UNION ALL SELECT 'linhas duplicadas cardapio',    (SELECT count(*) FROM bronze_cardapio) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_cardapio)), 0
UNION ALL SELECT 'linhas duplicadas termometria', (SELECT count(*) FROM bronze_termometria) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_termometria)), 0
UNION ALL SELECT 'linhas duplicadas proteinas',   (SELECT count(*) FROM bronze_proteinas) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_proteinas)), 0
UNION ALL SELECT 'linhas duplicadas requisicoes', (SELECT count(*) FROM bronze_requisicoes) - (SELECT count(*) FROM (SELECT DISTINCT * FROM bronze_requisicoes)), 0
-- 1b. Ids repetidos fora das duplicadas
UNION ALL SELECT 'id_registro repetido (sem duplicadas)', count(*) - count(DISTINCT id_registro), 0 FROM (SELECT DISTINCT * FROM bronze_desperdicio)
UNION ALL SELECT 'id_consumo repetido (sem duplicadas)',  count(*) - count(DISTINCT id_consumo), 0 FROM (SELECT DISTINCT * FROM bronze_cmv)
UNION ALL SELECT 'id_cardapio repetido (sem duplicadas)', count(*) - count(DISTINCT id_cardapio), 0 FROM (SELECT DISTINCT * FROM bronze_cardapio)
-- 1c. Órfãos: id_filial que não existe no cadastro, e código ERP diferente do mapeamento
UNION ALL SELECT 'id_filial órfão (todas as fontes)', count(*), 0 FROM (
          SELECT id_filial FROM bronze_desperdicio UNION ALL SELECT id_filial FROM bronze_cmv UNION ALL SELECT id_filial FROM bronze_cardapio
          UNION ALL SELECT id_filial FROM bronze_termometria UNION ALL SELECT id_filial FROM bronze_proteinas
          UNION ALL SELECT id_filial FROM bronze_requisicoes UNION ALL SELECT id_filial FROM bronze_estoque) x
          WHERE id_filial NOT IN (SELECT id_filial FROM bronze_filiais)
UNION ALL SELECT 'código ERP diferente do mapeamento da filial', count(*), 0 FROM (
          SELECT id_filial, codigo_erp_unidade AS erp FROM bronze_desperdicio UNION ALL SELECT id_filial, codigo_erp_unidade FROM bronze_cmv
          UNION ALL SELECT id_filial, codigo_erp_unidade FROM bronze_cardapio UNION ALL SELECT id_filial, codigo_erp_unidade FROM bronze_termometria
          UNION ALL SELECT id_filial, unidade_codigo FROM bronze_proteinas UNION ALL SELECT id_filial, unidade_codigo FROM bronze_requisicoes
          UNION ALL SELECT id_filial, codigo_erp_unidade FROM bronze_estoque) x
          JOIN bronze_filiais f USING (id_filial) WHERE x.erp <> f.codigo_erp_unidade
UNION ALL SELECT 'nome_filial diferente do cadastro (com espaços)', count(*), 0
          FROM bronze_desperdicio d JOIN bronze_filiais f USING (id_filial) WHERE d.nome_filial <> f.nome_unidade
-- 1d. Cobertura: cada turno do cardápio tem pesagem e CMV, e vice-versa (turno padronizado)
UNION ALL SELECT 'turnos do cardápio sem pesagem', count(*), 0 FROM (
          SELECT DISTINCT data_competencia, id_filial, lower(trim(turno)) FROM bronze_cardapio
          EXCEPT SELECT DISTINCT CAST(data_registro AS VARCHAR), id_filial, lower(trim(turno)) FROM bronze_desperdicio)
UNION ALL SELECT 'turnos do cardápio sem CMV', count(*), 0 FROM (
          SELECT DISTINCT data_competencia, id_filial, lower(trim(turno)) FROM bronze_cardapio
          EXCEPT SELECT DISTINCT CAST(data_competencia AS VARCHAR), id_filial, lower(trim(turno)) FROM bronze_cmv)
UNION ALL SELECT 'datas do cardápio fora do formato aaaa-mm-dd', count(*), 0 FROM bronze_cardapio WHERE NOT regexp_matches(data_competencia, '^\d{4}-\d{2}-\d{2}$');

CREATE OR REPLACE TABLE q_integracao AS
SELECT row_number() OVER () AS n, teste, resultado, esperado,
       CASE WHEN resultado = esperado THEN 'ok' ELSE 'atencao' END AS status
FROM tmp_integracao;
DROP TABLE tmp_integracao;
-- Leitura esperada: os alertas (duplicadas, nomes com espaço, datas dd/mm e os turnos "sem pesagem/CMV",
-- que são os mesmos 3 turnos com data dd/mm no cardápio) são resolvidos pela camada de qualidade (bloco 2).


-- -----------------------------------------------------------------------------
-- 2. CAMADA DE QUALIDADE (SILVER) – as mesmas correções de gastrocore_consolidado_tratado.xlsx
--    Os números entre colchetes [#n] são os problemas da aba legenda da planilha tratada.
-- -----------------------------------------------------------------------------
-- 2a. Filiais: tipologia = segmento_uan
CREATE OR REPLACE TABLE silver_filiais AS
SELECT id_filial, codigo_unidade, nome_unidade AS nome_filial, cidade, tipo_operacao,
       segmento_uan AS tipologia, codigo_erp_unidade, capacidade_refeicoes_dia, meta_cmv_percentual,
       preco_contrato_pax_reais, recebe_transporte_hotbox
       -- responsavel_tecnica fica de fora: dado pessoal sem uso analítico
FROM bronze_filiais;

-- 2b. Cardápio (base): sem duplicadas [#1], data dd/mm convertida [#7], turno padronizado [#2]
CREATE OR REPLACE TABLE stg_cardapio AS
SELECT DISTINCT
    id_cardapio,
    coalesce(try_strptime(data_competencia, '%Y-%m-%d'), try_strptime(data_competencia, '%d/%m/%Y'))::DATE AS data,
    id_filial, lower(trim(turno)) AS turno, prato_principal, pax_previsto, pax_servido, preco_contrato_pax_reais,
    faturamento_previsto_reais, faturamento_real_reais, custo_total_realizado_reais
FROM bronze_cardapio;

-- 2c. Pesagens: sem duplicadas [#1]; turno padronizado [#2] e corrigido pelo pax previsto do cardápio [#3];
--     sinal [#8]; custo vazio da sobra = peso × R$ 14,00 [#9]; vírgula perdida na temperatura [#10];
--     refeições servidas 0 ou vazias = as das outras pesagens do turno [#9]
CREATE OR REPLACE TABLE silver_desperdicio AS
WITH d AS (
    SELECT DISTINCT * FROM bronze_desperdicio
), t AS (
    SELECT d.*,
           coalesce((SELECT CASE WHEN count(*) = 1 THEN any_value(k.turno) END FROM stg_cardapio k
                     WHERE k.data = d.data_registro AND k.id_filial = d.id_filial AND k.pax_previsto = d.refeicoes_produzidas_pax),
                    lower(trim(d.turno))) AS turno_ok
    FROM d
)
SELECT
    id_registro,
    data_registro                                           AS data,
    id_filial,
    turno_ok                                                AS turno,
    CASE WHEN tipo_descarte ILIKE 'Sobra Limpa%'  THEN 'sobra_limpa'
         WHEN tipo_descarte ILIKE 'Resto Inges%'  THEN 'resto_ingesto'
         WHEN tipo_descarte ILIKE 'Perda em Pre%' THEN 'pre_preparo' END AS tipo_descarte,
    abs(peso_kg)                                            AS peso_kg,
    coalesce(custo_estimado_reais, round(abs(peso_kg) * 14, 2)) AS custo_estimado_reais,
    refeicoes_produzidas_pax                                AS pax_produzido,
    coalesce(nullif(refeicoes_servidas_pax, 0),
             max(nullif(refeicoes_servidas_pax, 0)) OVER (PARTITION BY data_registro, id_filial, turno_ok)) AS pax_servido,
    CASE WHEN temp_afericao_celsius > 100 AND status_sanitario = 'Conforme RDC 216'
         THEN temp_afericao_celsius / 10 ELSE temp_afericao_celsius END AS temp_c,
    status_sanitario, causa_padronizada, nome_prato, grupo_alimentar, houve_transporte, qtd_cubas_gn
FROM t;

-- 2d. CMV: sem duplicadas [#1]; turno padronizado [#2] e corrigido pelo faturamento do cardápio [#3];
--     custo unitário 0 = preço do insumo [#9]; quantidade negativa ou zero [#8, #9]; FC < 1 recalculado [#12];
--     classe ABC padronizada pela classe do insumo [#4]
CREATE OR REPLACE TABLE silver_cmv AS
WITH c AS (
    SELECT DISTINCT * FROM bronze_cmv
), t AS (
    SELECT c.*,
           coalesce((SELECT CASE WHEN count(*) = 1 THEN any_value(k.turno) END FROM stg_cardapio k
                     WHERE k.data = c.data_competencia AND k.id_filial = c.id_filial
                       AND abs(k.faturamento_real_reais - c.faturamento_turno_reais) < 0.005),
                    lower(trim(c.turno))) AS turno_ok,
           max(custo_unitario_kg) OVER (PARTITION BY nome_insumo) AS preco_insumo
    FROM c
), q AS (
    SELECT t.*,
           CASE WHEN custo_unitario_kg > 0 THEN custo_unitario_kg ELSE preco_insumo END AS custo_ok,
           CASE WHEN qtd_real_kg > 0 THEN qtd_real_kg
                WHEN qtd_real_kg < 0 THEN -qtd_real_kg
                ELSE round(cmv_realizado_reais / (CASE WHEN custo_unitario_kg > 0 THEN custo_unitario_kg ELSE preco_insumo END), 1) END AS qtd_real_ok
    FROM t
)
SELECT
    id_consumo,
    data_competencia                                        AS data,
    id_filial,
    turno_ok                                                AS turno,
    categoria_insumo,
    CASE WHEN categoria_insumo ILIKE 'Proteina%' THEN 'Proteinas' ELSE categoria_insumo END AS grupo_insumo,
    nome_insumo,
    qtd_prevista_kg, qtd_real_ok AS qtd_real_kg, custo_ok AS custo_unitario_kg,
    cmv_orcado_reais,                                       -- CMV teórico
    cmv_realizado_reais,                                    -- CMV real
    cmv_realizado_reais - cmv_orcado_reais                  AS desvio_cmv_reais,
    100.0 * (cmv_realizado_reais - cmv_orcado_reais) / NULLIF(cmv_orcado_reais, 0) AS desvio_cmv_pct,
    fator_correcao_teorico,
    CASE WHEN fator_correcao_real < 1 THEN round(fator_correcao_teorico * qtd_real_ok / qtd_prevista_kg, 2)
         ELSE fator_correcao_real END                       AS fator_correcao_real,
    abc.classificacao_abc,
    faturamento_turno_reais, motivo_desvio
FROM q
JOIN (  -- Curva ABC do CMV realizado (A até 80% acumulado, B até 95%): é a classe que o insumo tem na origem
    SELECT nome_insumo,
           CASE WHEN acum <= 80 THEN 'Curva A' WHEN acum <= 95 THEN 'Curva B' ELSE 'Curva C' END AS classificacao_abc
    FROM (SELECT nome_insumo, 100.0 * sum(sum(cmv_realizado_reais)) OVER (ORDER BY sum(cmv_realizado_reais) DESC)
                              / sum(sum(cmv_realizado_reais)) OVER () AS acum
          FROM (SELECT DISTINCT * FROM bronze_cmv) GROUP BY nome_insumo)
) abc USING (nome_insumo);

-- 2e. Cardápio (final): pax servido 0 ou maior que o previsto = refeições servidas da balança [#9];
--     custo do turno negativo ou vazio = Σ CMV realizado do turno [#9]
CREATE OR REPLACE TABLE silver_cardapio AS
WITH serv AS (
    SELECT data, id_filial, turno, max(pax_servido) AS serv_balanca FROM silver_desperdicio GROUP BY ALL
), cmv AS (
    SELECT data, id_filial, turno, sum(cmv_realizado_reais) AS cmv_turno FROM silver_cmv GROUP BY ALL
)
SELECT k.id_cardapio, k.data, k.id_filial, k.turno, k.prato_principal, k.pax_previsto,
       CASE WHEN k.pax_servido <= 0 OR k.pax_servido > k.pax_previsto THEN s.serv_balanca ELSE k.pax_servido END AS pax_servido,
       k.preco_contrato_pax_reais, k.faturamento_previsto_reais, k.faturamento_real_reais,
       CASE WHEN k.custo_total_realizado_reais IS NULL OR k.custo_total_realizado_reais <= 0
            THEN round(c.cmv_turno, 2) ELSE k.custo_total_realizado_reais END AS custo_total_realizado_reais
FROM stg_cardapio k
LEFT JOIN serv s USING (data, id_filial, turno)
LEFT JOIN cmv c  USING (data, id_filial, turno);


-- -----------------------------------------------------------------------------
-- 3. BALANÇA NO GRÃO DIA × FILIAL × TURNO
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE agg_balanca AS
SELECT
    data, id_filial, turno,
    max(pax_produzido)                                                              AS pax_produzido_balanca,
    max(pax_servido)                                                                AS pax_servido_balanca,
    count(*)                                                                        AS n_pesagens,
    sum(CASE WHEN tipo_descarte = 'sobra_limpa'   THEN peso_kg END)                 AS sobra_limpa_kg,
    sum(CASE WHEN tipo_descarte = 'resto_ingesto' THEN peso_kg END)                 AS resto_ingesto_kg,
    sum(CASE WHEN tipo_descarte = 'pre_preparo'   THEN peso_kg END)                 AS pre_preparo_kg,
    sum(peso_kg)                                                                    AS desperdicio_total_kg,
    sum(custo_estimado_reais)                                                       AS custo_desperdicio_reais,
    min(CASE WHEN tipo_descarte = 'sobra_limpa' AND temp_c BETWEEN -5 AND 100 THEN temp_c END) AS temp_sobra_c,
    max(CASE WHEN status_sanitario ILIKE 'Risco Termico%' THEN 1 ELSE 0 END)        AS flag_risco_termico,
    bool_or(houve_transporte)                                                       AS houve_transporte,
    max(CASE WHEN tipo_descarte = 'sobra_limpa' THEN causa_padronizada END)         AS causa_sobra
FROM silver_desperdicio
GROUP BY data, id_filial, turno;


-- -----------------------------------------------------------------------------
-- 4. CMV TEÓRICO × REAL NO GRÃO DIA × FILIAL × TURNO
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE agg_cmv AS
SELECT
    data, id_filial, turno,
    count(*)                                                     AS n_insumos,
    sum(cmv_orcado_reais)                                        AS cmv_orcado_reais,
    sum(cmv_realizado_reais)                                     AS cmv_realizado_reais,
    sum(desvio_cmv_reais)                                        AS desvio_cmv_reais,
    100.0 * sum(desvio_cmv_reais) / NULLIF(sum(cmv_orcado_reais), 0) AS desvio_cmv_pct,
    max(desvio_cmv_pct)                                          AS maior_desvio_insumo_pct
FROM silver_cmv
GROUP BY data, id_filial, turno;


-- -----------------------------------------------------------------------------
-- 5. VISÃO INTEGRADA DIA × FILIAL × TURNO + CRIAÇÃO DO ALVO
--    O cardápio é a espinha (todos os turnos que existiram); balança e CMV entram por LEFT JOIN.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE param_alvo AS
SELECT 35.0 AS limite_resto_g_pax, 10.0 AS limite_desvio_cmv_pct;

CREATE OR REPLACE TABLE vw_dia_filial_turno AS
SELECT
    -- identificação e calendário
    k.data,
    strftime(k.data, '%Y-%m')                                    AS mes,
    isodow(k.data)                                               AS dia_semana_num,
    ['segunda','terca','quarta','quinta','sexta','sabado','domingo'][isodow(k.data)] AS dia_semana,
    k.id_filial, f.codigo_unidade, f.nome_filial, f.tipologia, f.tipo_operacao, f.codigo_erp_unidade,
    k.turno,
    CASE k.turno WHEN 'almoco' THEN 1 WHEN 'jantar' THEN 2 WHEN 'ceia' THEN 3 END AS ordem_turno,
    k.prato_principal,
    f.recebe_transporte_hotbox,
    -- volume
    k.pax_previsto, k.pax_servido,
    k.pax_previsto - k.pax_servido                               AS erro_pax,
    round(100.0 * (k.pax_previsto - k.pax_servido) / k.pax_previsto, 2) AS erro_pax_pct,
    -- desperdício em kg e g por refeição servida
    b.sobra_limpa_kg, b.resto_ingesto_kg, b.pre_preparo_kg, b.desperdicio_total_kg,
    round(b.sobra_limpa_kg   * 1000.0 / k.pax_servido, 2)        AS sobra_limpa_g_pax,
    round(b.resto_ingesto_kg * 1000.0 / k.pax_servido, 2)        AS resto_ingesto_g_pax,
    round(b.desperdicio_total_kg * 1000.0 / k.pax_servido, 2)    AS desperdicio_total_g_pax,
    -- desperdício em R$ (sobra limpa + pré-preparo; resto-ingesto sem custo, regra da CESIC)
    round(b.custo_desperdicio_reais, 2)                          AS custo_desperdicio_reais,
    round(b.custo_desperdicio_reais / k.pax_servido, 4)          AS custo_desperdicio_por_pax,
    -- sanitário
    b.temp_sobra_c, b.flag_risco_termico, b.causa_sobra,
    -- CMV teórico × real do turno
    round(c.cmv_orcado_reais, 2)                                 AS cmv_orcado_reais,
    round(c.cmv_realizado_reais, 2)                              AS cmv_realizado_reais,
    round(c.desvio_cmv_reais, 2)                                 AS desvio_cmv_reais,
    round(c.desvio_cmv_pct, 2)                                   AS desvio_cmv_pct,
    round(c.cmv_realizado_reais / k.pax_servido, 2)              AS cmv_realizado_por_pax,
    -- resultado: faturamento, CMV % e margem (fórmulas e faixas oficiais)
    k.faturamento_real_reais,
    k.custo_total_realizado_reais,
    round(100.0 * k.custo_total_realizado_reais / k.faturamento_real_reais, 2)       AS cmv_pct_faturamento,
    round(100.0 - 100.0 * k.custo_total_realizado_reais / k.faturamento_real_reais, 2) AS margem_bruta_pct,
    CASE WHEN 100.0 * k.custo_total_realizado_reais / k.faturamento_real_reais <= 32 THEN 'verde'
         WHEN 100.0 * k.custo_total_realizado_reais / k.faturamento_real_reais <= 36 THEN 'ambar' ELSE 'vermelho' END AS semaforo_cmv,
    f.meta_cmv_percentual,
    -- componentes do alvo (NULL = não medido)
    CASE WHEN b.resto_ingesto_kg IS NULL THEN NULL
         WHEN b.resto_ingesto_kg * 1000.0 / k.pax_servido > pa.limite_resto_g_pax THEN 1 ELSE 0 END AS flag_resto_acima_35g,
    CASE WHEN c.desvio_cmv_pct IS NULL THEN NULL
         WHEN c.desvio_cmv_pct > pa.limite_desvio_cmv_pct THEN 1 ELSE 0 END                         AS flag_cmv_acima_10pct,
    -- ALVO: basta uma condição verdadeira; se nenhuma for verdadeira (ou medida), 0
    CASE WHEN b.resto_ingesto_kg * 1000.0 / k.pax_servido > pa.limite_resto_g_pax THEN 1
         WHEN c.desvio_cmv_pct > pa.limite_desvio_cmv_pct                         THEN 1
         ELSE 0 END                                              AS dia_nao_conforme,
    CASE WHEN b.resto_ingesto_kg IS NOT NULL AND c.desvio_cmv_pct IS NOT NULL THEN 'completo'
         WHEN b.resto_ingesto_kg IS NULL AND c.desvio_cmv_pct IS NULL THEN 'sem medicao'
         WHEN b.resto_ingesto_kg IS NULL THEN 'parcial: sem pesagem de resto'
         ELSE 'parcial: sem CMV' END                             AS cobertura_alvo
FROM silver_cardapio k
JOIN silver_filiais f   USING (id_filial)
LEFT JOIN agg_balanca b USING (data, id_filial, turno)
LEFT JOIN agg_cmv c     USING (data, id_filial, turno)
CROSS JOIN param_alvo pa
ORDER BY k.data, k.id_filial, ordem_turno;


-- -----------------------------------------------------------------------------
-- 6. ANÁLISES BIVARIADAS COM O ALVO
-- -----------------------------------------------------------------------------
-- macro de resumo: linhas, não conformes, %, resto e desvio médios
CREATE OR REPLACE MACRO resumo_alvo(n_linhas, n_nc) AS round(100.0 * n_nc / n_linhas, 1);

-- 6a. Tipologia (segmento) × alvo
CREATE OR REPLACE TABLE q_tipologia_alvo AS
SELECT tipologia, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme,
       round(sum(resto_ingesto_kg) * 1000 / sum(CASE WHEN resto_ingesto_kg IS NOT NULL THEN pax_servido END), 1) AS resto_g_pax,
       round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) AS desvio_cmv_pct,
       round(100.0 * sum(custo_total_realizado_reais) / sum(faturamento_real_reais), 1) AS cmv_pct_faturamento
FROM vw_dia_filial_turno GROUP BY 1 ORDER BY pct_nao_conforme DESC;

-- 6b. Filial × alvo
CREATE OR REPLACE TABLE q_filial_alvo AS
SELECT codigo_unidade, nome_filial, tipologia, tipo_operacao, recebe_transporte_hotbox,
       count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme,
       sum(flag_resto_acima_35g) AS por_resto, sum(flag_cmv_acima_10pct) AS por_cmv,
       round(sum(resto_ingesto_kg) * 1000 / sum(CASE WHEN resto_ingesto_kg IS NOT NULL THEN pax_servido END), 1) AS resto_g_pax,
       round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) AS desvio_cmv_pct,
       round(100.0 * sum(custo_total_realizado_reais) / sum(faturamento_real_reais), 1) AS cmv_pct_faturamento,
       meta_cmv_percentual
FROM vw_dia_filial_turno GROUP BY ALL ORDER BY codigo_unidade;

-- 6c. Turno × alvo
CREATE OR REPLACE TABLE q_turno_alvo AS
SELECT turno, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme,
       round(sum(resto_ingesto_kg) * 1000 / sum(pax_servido), 1) AS resto_g_pax
FROM vw_dia_filial_turno GROUP BY turno ORDER BY min(ordem_turno);

-- 6d. Dia da semana × alvo
CREATE OR REPLACE TABLE q_dia_semana_alvo AS
SELECT dia_semana_num, dia_semana, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY 1, 2 ORDER BY 1;

-- 6e. Mês × alvo (tendência nos 6 meses)
CREATE OR REPLACE TABLE q_mes_alvo AS
SELECT mes, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme,
       round(sum(resto_ingesto_kg) * 1000 / sum(pax_servido), 1) AS resto_g_pax,
       round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) AS desvio_cmv_pct
FROM vw_dia_filial_turno GROUP BY mes ORDER BY mes;

-- 6f. Tipologia × turno × alvo
CREATE OR REPLACE TABLE q_tipologia_turno_alvo AS
SELECT tipologia, turno, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY tipologia, turno, ordem_turno ORDER BY tipologia, ordem_turno;

-- 6g. Hot Box × alvo e risco térmico
CREATE OR REPLACE TABLE q_hotbox_alvo AS
SELECT recebe_transporte_hotbox, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme,
       round(avg(sobra_limpa_g_pax), 1) AS sobra_limpa_g_pax_media,
       sum(flag_risco_termico) AS turnos_risco_termico
FROM vw_dia_filial_turno GROUP BY 1 ORDER BY 1;

-- 6h. Motivo do alvo
CREATE OR REPLACE TABLE q_motivo_alvo AS
SELECT CASE WHEN flag_resto_acima_35g = 1 AND flag_cmv_acima_10pct = 1 THEN 'resto e CMV'
            WHEN flag_resto_acima_35g = 1 THEN 'so resto-ingesto'
            WHEN flag_cmv_acima_10pct = 1 THEN 'so desvio de CMV'
            ELSE 'conforme' END AS motivo, count(*) AS linhas
FROM vw_dia_filial_turno GROUP BY 1 ORDER BY linhas DESC;

-- 6i. Erro de previsão de pax × sobra limpa (H5): faixas de erro
CREATE OR REPLACE TABLE q_erro_pax_sobra AS
SELECT CASE WHEN erro_pax_pct < 2 THEN '1. menos de 2%' WHEN erro_pax_pct < 4 THEN '2. 2% a 4%'
            WHEN erro_pax_pct < 6 THEN '3. 4% a 6%' ELSE '4. 6% ou mais' END AS faixa_erro_pax,
       count(*) AS linhas, round(avg(sobra_limpa_g_pax), 1) AS sobra_limpa_g_pax_media,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY 1 ORDER BY 1;

-- 6j. Categoria de insumo × perda em R$ (desvio de CMV)
CREATE OR REPLACE TABLE q_grupo_insumo_desvio AS
SELECT categoria_insumo, count(*) AS registros,
       round(sum(cmv_orcado_reais), 2) AS cmv_teorico_reais, round(sum(cmv_realizado_reais), 2) AS cmv_real_reais,
       round(sum(desvio_cmv_reais), 2) AS perda_reais,
       round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) AS desvio_pct,
       round(100.0 * sum(desvio_cmv_reais) / sum(sum(desvio_cmv_reais)) OVER (), 1) AS participacao_perda_pct
FROM silver_cmv GROUP BY 1 ORDER BY perda_reais DESC;

-- 6k. Desperdício em kg, g/pax e R$/pax por filial
CREATE OR REPLACE TABLE q_desperdicio_por_pax AS
SELECT codigo_unidade, nome_filial, sum(pax_servido) AS pax_servido,
       round(sum(desperdicio_total_kg), 1) AS desperdicio_kg,
       round(1000.0 * sum(desperdicio_total_kg) / sum(pax_servido), 1) AS desperdicio_g_pax,
       round(1000.0 * sum(sobra_limpa_kg) / sum(pax_servido), 1) AS sobra_limpa_g_pax,
       round(sum(custo_desperdicio_reais), 2) AS custo_desperdicio_reais,
       round(sum(custo_desperdicio_reais) / sum(pax_servido), 3) AS custo_desperdicio_por_pax
FROM vw_dia_filial_turno GROUP BY 1, 2 ORDER BY codigo_unidade;


-- -----------------------------------------------------------------------------
-- 7. RANKINGS
-- -----------------------------------------------------------------------------
-- 7a. Insumos críticos: Curva ABC (80/15/5) sobre o desvio de CMV em R$
CREATE OR REPLACE TABLE q_ranking_insumos AS
WITH base AS (
    SELECT nome_insumo, categoria_insumo, any_value(classificacao_abc) AS classe_abc_cmv,
           sum(cmv_realizado_reais) AS cmv_real, sum(desvio_cmv_reais) AS desvio,
           100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais) AS desvio_pct,
           avg(fator_correcao_real - fator_correcao_teorico) AS deriva_fc
    FROM silver_cmv GROUP BY 1, 2
), acum AS (
    SELECT *, 100.0 * sum(desvio) OVER (ORDER BY desvio DESC ROWS UNBOUNDED PRECEDING) / sum(desvio) OVER () AS acumulado_pct,
              100.0 * desvio / sum(desvio) OVER () AS participacao_pct
    FROM base
)
SELECT row_number() OVER (ORDER BY desvio DESC) AS rank, nome_insumo, categoria_insumo,
       round(cmv_real, 2) AS cmv_real_reais, round(desvio, 2) AS desvio_reais, round(desvio_pct, 2) AS desvio_pct,
       round(deriva_fc, 3) AS deriva_fc_media, round(participacao_pct, 1) AS participacao_pct, round(acumulado_pct, 1) AS acumulado_pct,
       CASE WHEN acumulado_pct <= 80 THEN 'A' WHEN acumulado_pct <= 95 THEN 'B' ELSE 'C' END AS classe_abc_desvio,
       classe_abc_cmv
FROM acum ORDER BY rank;

-- 7b. Pratos com mais sobra limpa por refeição servida
CREATE OR REPLACE TABLE q_ranking_pratos_sobra AS
SELECT row_number() OVER (ORDER BY 1000.0 * sum(sobra_limpa_kg) / sum(pax_servido) DESC) AS rank,
       prato_principal, count(*) AS turnos,
       round(sum(sobra_limpa_kg), 1) AS sobra_limpa_kg,
       round(1000.0 * sum(sobra_limpa_kg) / sum(pax_servido), 1) AS sobra_limpa_g_pax,
       round(1000.0 * sum(resto_ingesto_kg) / sum(pax_servido), 1) AS resto_g_pax,
       resumo_alvo(count(*), sum(dia_nao_conforme)) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY prato_principal ORDER BY rank;

-- 7c. Causas padronizadas da sobra limpa
CREATE OR REPLACE TABLE q_causas_sobra AS
SELECT causa_padronizada, count(*) AS pesagens, round(sum(peso_kg), 1) AS sobra_kg,
       round(sum(custo_estimado_reais), 2) AS custo_reais,
       round(100.0 * sum(peso_kg) / sum(sum(peso_kg)) OVER (), 1) AS participacao_pct
FROM silver_desperdicio WHERE tipo_descarte = 'sobra_limpa' GROUP BY 1 ORDER BY sobra_kg DESC;


-- -----------------------------------------------------------------------------
-- 8. AÇOUGUE, COMPRAS, ESTOQUE E TEMPERATURA (todos ligados às filiais por id_filial)
-- -----------------------------------------------------------------------------
-- 8a. Açougue: sem duplicadas; apara negativa corrigida [#8]; lançamento inválido (limpo > bruto) fica fora [#13]
CREATE OR REPLACE TABLE silver_proteinas AS
SELECT DISTINCT
    data_processamento AS data, id_filial, unidade_codigo,
    CASE tipo_proteina WHEN 'BOVINA' THEN 'bovino' WHEN 'SUINA' THEN 'suino' WHEN 'PESCADOS' THEN 'peixe'
                       WHEN 'AVES' THEN 'aves' WHEN 'EMBUTIDOS' THEN 'embutidos' WHEN 'MIUDOS' THEN 'miudos' END AS categoria,
    nome_proteina, fornecedor, lote,
    peso_bruto_kg, peso_bruto_kg - peso_pos_descong_kg AS perda_degelo_kg, abs(apara_kg) AS apara_kg, rejeito_kg,
    peso_limpo_kg, perda_total_kg, perda_pct, fator_correcao_real, limite_perda_pct,
    CASE status_perda WHEN 'DENTRO_DA_META' THEN 'dentro_da_meta' ELSE 'acima_do_limite' END AS status_perda,
    status_perda = 'CRITICO_DESCONGELAMENTO' AS critico_descongelamento,
    peso_limpo_kg > peso_bruto_kg AS lancamento_invalido
FROM bronze_proteinas;

CREATE OR REPLACE TABLE q_proteinas_tipologia AS
SELECT f.tipologia, p.categoria, count(*) AS lotes,
       round(sum(peso_bruto_kg), 1) AS peso_bruto_kg, round(sum(perda_total_kg), 1) AS perda_kg,
       round(100.0 * sum(perda_total_kg) / sum(peso_bruto_kg), 2) AS perda_pct_ponderada,
       round(sum(perda_degelo_kg), 1) AS perda_degelo_kg,
       round(avg(fator_correcao_real), 3) AS fc_medio,
       sum(CASE WHEN status_perda = 'acima_do_limite' THEN 1 ELSE 0 END) AS lotes_acima,
       sum(CASE WHEN critico_descongelamento THEN 1 ELSE 0 END) AS lotes_criticos
FROM silver_proteinas p JOIN silver_filiais f USING (id_filial)
WHERE NOT lancamento_invalido
GROUP BY 1, 2 ORDER BY 1, perda_pct_ponderada DESC;

-- 8b. Requisições: unidade pela embalagem [#5]; azeite em galão convertido para litros (×5) [#5]
CREATE OR REPLACE TABLE silver_requisicoes AS
WITH r AS (SELECT DISTINCT * FROM bronze_requisicoes),
     u AS (SELECT *, CASE WHEN capacidade_embalagem_desc ILIKE 'Galao%' THEN 'gl'
                          WHEN regexp_matches(capacidade_embalagem_desc, 'Frasco|Pote|Sache|Pacote 250g') THEN 'un'
                          ELSE 'kg' END AS un_emb,
                     nome_item = 'Azeite Composto' AND capacidade_embalagem_desc ILIKE 'Galao%' AS galao FROM r)
SELECT tipo_movimento, data_solicitacao AS data, id_filial, turno, categoria_item, nome_item,
       CASE WHEN galao THEN 'l' ELSE un_emb END AS unidade_medida,
       saldo_estoque  * CASE WHEN galao THEN 5 ELSE 1 END AS saldo_estoque,
       qtd_solicitada * CASE WHEN galao THEN 5 ELSE 1 END AS qtd_solicitada,
       qtd_entregue   * CASE WHEN galao THEN 5 ELSE 1 END AS qtd_entregue,
       qtd_pendente   * CASE WHEN galao THEN 5 ELSE 1 END AS qtd_pendente,
       valor_unit_estimado / CASE WHEN galao THEN 5 ELSE 1 END AS valor_unit_estimado,
       valor_total_estimado,
       qtd_entregue * valor_unit_estimado AS valor_entregue,
       qtd_entregue > qtd_solicitada OR qtd_entregue > saldo_estoque AS flag_entrega_incoerente,
       nome_item = 'Azeite Composto' AND capacidade_embalagem_desc ILIKE 'Frasco%' AS flag_item_trocado
FROM u;

CREATE OR REPLACE TABLE q_requisicoes_resumo AS
SELECT r.tipo_movimento, f.codigo_unidade, count(*) AS movimentos,
       round(sum(valor_total_estimado), 2) AS valor_solicitado, round(sum(valor_entregue), 2) AS valor_entregue,
       round(100.0 * sum(valor_entregue) / sum(valor_total_estimado), 1) AS atendimento_valor_pct,
       sum(CASE WHEN flag_entrega_incoerente THEN 1 ELSE 0 END) AS entregas_incoerentes
FROM silver_requisicoes r JOIN silver_filiais f USING (id_filial)
GROUP BY 1, 2 ORDER BY 1, 2;

-- 8c. Estoque: saldo negativo = valor ÷ custo [#9]; status FEFO
CREATE OR REPLACE TABLE q_estoque_status AS
SELECT f.codigo_unidade, e.status_estoque, count(*) AS lotes,
       round(sum(valor_total_lote_reais), 2) AS valor_reais
FROM bronze_estoque e JOIN silver_filiais f USING (id_filial)
GROUP BY 1, 2 ORDER BY 1, 2;

-- 8d. Termometria: vírgula perdida (÷10) só na cadeia quente marcada como conforme [#10];
--     valores impossíveis viram NULL e saem do índice [#11]
CREATE OR REPLACE TABLE silver_termometria AS
WITH t AS (SELECT DISTINCT * FROM bronze_termometria)
SELECT id_afericao, data_registro AS data, id_filial, equipamento, cadeia_termica, houve_transporte, tempo_rota_min,
       CASE WHEN cadeia_termica = 'quente' AND conforme_rdc216 AND temperatura_celsius / 10 BETWEEN 60 AND 100 AND temperatura_celsius > 100
                 THEN temperatura_celsius / 10
            WHEN temperatura_celsius < -30 OR temperatura_celsius > 100 THEN NULL
            ELSE temperatura_celsius END AS temperatura_c,
       limite_referencia, conforme_rdc216
FROM t;

CREATE OR REPLACE TABLE q_termometria_conformidade AS
SELECT equipamento, count(*) AS afericoes_validas,
       sum(CASE WHEN conforme_rdc216 THEN 1 ELSE 0 END) AS conformes,
       round(100.0 * avg(CASE WHEN conforme_rdc216 THEN 1 ELSE 0 END), 1) AS ic_termico_pct,
       round(avg(temperatura_c), 1) AS temperatura_media,
       round(avg(CASE WHEN houve_transporte THEN tempo_rota_min END), 1) AS tempo_rota_medio_min
FROM silver_termometria WHERE temperatura_c IS NOT NULL
GROUP BY 1 ORDER BY ic_termico_pct;


-- -----------------------------------------------------------------------------
-- 9. CONFERÊNCIA – números que E2 (Excel), E4 (Python) e E6 (Power BI) devem repetir
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE q_conferencia AS
SELECT 'linhas_dia_filial_turno' AS indicador, count(*)::DOUBLE AS valor FROM vw_dia_filial_turno
UNION ALL SELECT 'dias_nao_conformes', sum(dia_nao_conforme) FROM vw_dia_filial_turno
UNION ALL SELECT 'pct_nao_conforme', round(100.0 * avg(dia_nao_conforme), 1) FROM vw_dia_filial_turno
UNION ALL SELECT 'linhas_alvo_completo', count(*) FROM vw_dia_filial_turno WHERE cobertura_alvo = 'completo'
UNION ALL SELECT 'turnos_resto_acima_35g', sum(flag_resto_acima_35g) FROM vw_dia_filial_turno
UNION ALL SELECT 'turnos_cmv_acima_10pct', sum(flag_cmv_acima_10pct) FROM vw_dia_filial_turno
UNION ALL SELECT 'resto_ingesto_g_pax_global', round(1000.0 * sum(resto_ingesto_kg) / sum(pax_servido), 2) FROM vw_dia_filial_turno
UNION ALL SELECT 'desperdicio_total_kg', round(sum(peso_kg), 1) FROM silver_desperdicio
UNION ALL SELECT 'custo_desperdicio_reais_total', round(sum(custo_estimado_reais), 2) FROM silver_desperdicio
UNION ALL SELECT 'cmv_teorico_reais_total', round(sum(cmv_orcado_reais), 2) FROM silver_cmv
UNION ALL SELECT 'cmv_real_reais_total', round(sum(cmv_realizado_reais), 2) FROM silver_cmv
UNION ALL SELECT 'desvio_cmv_reais_total', round(sum(desvio_cmv_reais), 2) FROM silver_cmv
UNION ALL SELECT 'desvio_cmv_pct_global', round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) FROM silver_cmv
UNION ALL SELECT 'faturamento_real_total', round(sum(faturamento_real_reais), 2) FROM silver_cardapio
UNION ALL SELECT 'cmv_pct_faturamento_global', round(100.0 * sum(custo_total_realizado_reais) / sum(faturamento_real_reais), 2) FROM silver_cardapio
UNION ALL SELECT 'ic_termico_pct', round(100.0 * avg(CASE WHEN conforme_rdc216 THEN 1 ELSE 0 END), 2) FROM silver_termometria WHERE temperatura_c IS NOT NULL;


-- -----------------------------------------------------------------------------
-- 10. RESUMO DAS CORREÇÕES DA CAMADA DE QUALIDADE (o que o silver mudou em relação ao bronze)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE q_qualidade AS
SELECT 'desperdicio: linhas duplicadas removidas' AS correcao, (SELECT count(*) FROM bronze_desperdicio) - (SELECT count(*) FROM silver_desperdicio) AS linhas
UNION ALL SELECT 'cmv: linhas duplicadas removidas', (SELECT count(*) FROM bronze_cmv) - (SELECT count(*) FROM silver_cmv)
UNION ALL SELECT 'cardapio: linhas duplicadas removidas', (SELECT count(*) FROM bronze_cardapio) - (SELECT count(*) FROM silver_cardapio)
UNION ALL SELECT 'desperdicio: turno lançado errado corrigido', count(*) FROM silver_desperdicio s JOIN (SELECT DISTINCT * FROM bronze_desperdicio) b USING (id_registro) WHERE s.turno <> lower(trim(b.turno))
UNION ALL SELECT 'cmv: turno lançado errado corrigido', count(*) FROM silver_cmv s JOIN (SELECT DISTINCT * FROM bronze_cmv) b USING (id_consumo) WHERE s.turno <> lower(trim(b.turno))
UNION ALL SELECT 'desperdicio: peso com sinal invertido', count(*) FROM bronze_desperdicio WHERE peso_kg < 0
UNION ALL SELECT 'desperdicio: custo vazio preenchido', count(*) FROM bronze_desperdicio WHERE custo_estimado_reais IS NULL
UNION ALL SELECT 'desperdicio: refeições servidas 0 ou vazias', count(*) FROM (SELECT DISTINCT * FROM bronze_desperdicio) WHERE coalesce(refeicoes_servidas_pax, 0) = 0
UNION ALL SELECT 'desperdicio: temperatura sem vírgula (÷10)', count(*) FROM bronze_desperdicio WHERE temp_afericao_celsius > 100
UNION ALL SELECT 'cmv: custo unitário 0', count(*) FROM (SELECT DISTINCT * FROM bronze_cmv) WHERE custo_unitario_kg <= 0
UNION ALL SELECT 'cmv: quantidade real negativa ou zero', count(*) FROM (SELECT DISTINCT * FROM bronze_cmv) WHERE qtd_real_kg <= 0
UNION ALL SELECT 'cmv: FC real < 1 recalculado', count(*) FROM (SELECT DISTINCT * FROM bronze_cmv) WHERE fator_correcao_real < 1
UNION ALL SELECT 'cardapio: pax servido 0 ou maior que o previsto', count(*) FROM stg_cardapio WHERE pax_servido <= 0 OR pax_servido > pax_previsto
UNION ALL SELECT 'cardapio: custo do turno negativo ou vazio', count(*) FROM stg_cardapio WHERE coalesce(custo_total_realizado_reais, 0) <= 0
UNION ALL SELECT 'proteinas: lançamento inválido (limpo > bruto), fora das médias', count(*) FROM silver_proteinas WHERE lancamento_invalido
UNION ALL SELECT 'termometria: temperatura impossível ou vazia, fora do índice', count(*) FROM silver_termometria WHERE temperatura_c IS NULL;

SELECT * FROM q_conferencia;


-- -----------------------------------------------------------------------------
-- 11. EXPORTAÇÃO – resultados em CSV (UTF-8, vírgula, decimal com ponto)
--     vw_dia_filial_turno é a base que entra na E4 (Python) e na E6 (Power BI).
--     Para abrir no Excel com acentos: Dados > Obter Dados > De Texto/CSV.
-- -----------------------------------------------------------------------------
COPY q_integracao              TO 'dados_tratados/E3_q_integracao.csv' (HEADER, DELIMITER ',');
COPY q_qualidade               TO 'dados_tratados/E3_q_qualidade.csv' (HEADER, DELIMITER ',');
COPY vw_dia_filial_turno       TO 'dados_tratados/E3_vw_dia_filial_turno.csv' (HEADER, DELIMITER ',');
COPY q_tipologia_alvo          TO 'dados_tratados/E3_q_tipologia_alvo.csv' (HEADER, DELIMITER ',');
COPY q_filial_alvo             TO 'dados_tratados/E3_q_filial_alvo.csv' (HEADER, DELIMITER ',');
COPY q_turno_alvo              TO 'dados_tratados/E3_q_turno_alvo.csv' (HEADER, DELIMITER ',');
COPY q_dia_semana_alvo         TO 'dados_tratados/E3_q_dia_semana_alvo.csv' (HEADER, DELIMITER ',');
COPY q_mes_alvo                TO 'dados_tratados/E3_q_mes_alvo.csv' (HEADER, DELIMITER ',');
COPY q_tipologia_turno_alvo    TO 'dados_tratados/E3_q_tipologia_turno_alvo.csv' (HEADER, DELIMITER ',');
COPY q_hotbox_alvo             TO 'dados_tratados/E3_q_hotbox_alvo.csv' (HEADER, DELIMITER ',');
COPY q_motivo_alvo             TO 'dados_tratados/E3_q_motivo_alvo.csv' (HEADER, DELIMITER ',');
COPY q_erro_pax_sobra          TO 'dados_tratados/E3_q_erro_pax_sobra.csv' (HEADER, DELIMITER ',');
COPY q_grupo_insumo_desvio     TO 'dados_tratados/E3_q_grupo_insumo_desvio.csv' (HEADER, DELIMITER ',');
COPY q_desperdicio_por_pax     TO 'dados_tratados/E3_q_desperdicio_por_pax.csv' (HEADER, DELIMITER ',');
COPY q_ranking_insumos         TO 'dados_tratados/E3_q_ranking_insumos.csv' (HEADER, DELIMITER ',');
COPY q_ranking_pratos_sobra    TO 'dados_tratados/E3_q_ranking_pratos_sobra.csv' (HEADER, DELIMITER ',');
COPY q_causas_sobra            TO 'dados_tratados/E3_q_causas_sobra.csv' (HEADER, DELIMITER ',');
COPY q_proteinas_tipologia     TO 'dados_tratados/E3_q_proteinas_tipologia.csv' (HEADER, DELIMITER ',');
COPY q_requisicoes_resumo      TO 'dados_tratados/E3_q_requisicoes_resumo.csv' (HEADER, DELIMITER ',');
COPY q_estoque_status          TO 'dados_tratados/E3_q_estoque_status.csv' (HEADER, DELIMITER ',');
COPY q_termometria_conformidade TO 'dados_tratados/E3_q_termometria_conformidade.csv' (HEADER, DELIMITER ',');
COPY q_conferencia             TO 'dados_tratados/E3_q_conferencia.csv' (HEADER, DELIMITER ',');
