-- =============================================================================
-- PRATO CERTO · E3 – Consultas e Integração em SQL (DuckDB 1.1 ou superior; testado em 1.1.3 e 2.0.1)
-- Projeto Integrador APONTI · Desafio de Análise de Dados CESIC / GastroCore ERP
-- Versão 2 · 13/12/2026
--
-- COMO RODAR (a partir da raiz do projeto, com a pasta dados_tratados/ criada)
--     duckdb prato_certo.duckdb < sql/E3_consultas_prato_certo.sql
--   Roda todas as consultas e grava os 15 resultados em dados_tratados/E3_*.csv
--   (bloco 10). Também funciona no DBeaver ou em qualquer cliente DuckDB.
--
-- O QUE ESTE ARQUIVO FAZ (roteiro do E3)
--     Bloco 0  carga dos 5 CSVs, fiel ao arquivo (bronze)
--     Bloco 1  checagem de integração: chaves, órfãos, duplicados, cobertura
--     Bloco 2  padronização leve (silver), aplicando as decisões da E2
--     Bloco 3  balança no grão dia × filial × turno (kg, R$, g/pax)
--     Bloco 4  CMV teórico × real e desvio (%) no grão dia × filial
--     Bloco 5  JOIN das fontes + CASE WHEN do alvo dia_nao_conforme
--     Bloco 6  análises bivariadas com o alvo
--     Bloco 7  rankings: insumos críticos e maiores sobras limpas
--     Bloco 8  universo 2 (açougue e requisições, nov/2026)
--     Bloco 9  conferência: números que E2, E4 e E6 devem repetir
--     Bloco 10 exportação dos resultados em CSV
--
-- GRÃO E ALVO
--     Grão analítico: DIA × FILIAL × TURNO.
--     dia_nao_conforme = 1 quando resto-ingesto > 35 g/pax OU desvio de CMV > 10%;
--     caso contrário, 0. Os limites ficam na tabela param_alvo (bloco 5).
--
-- FONTES (dados_brutos/, nunca editadas)
--     gastrocore_desperdicio_rdc216.csv      pesagens da balança (sobra limpa, resto-ingesto, pré-preparo)
--     gastrocore_consumo_cmv.csv             consumo previsto × real, CMV orçado × realizado, FC
--     gastrocore_filiais_pe.csv              dimensão de filiais (tipologia, capacidade, meta de CMV)
--     gastrocore_processamento_proteinas.csv açougue  (universo IND-01/HOSP-02/ESC-03, nov/2026)
--     gastrocore_requisicoes_compras.csv     compras  (mesmo universo, nov/2026)
--
-- LIMITES DOS DADOS QUE AFETAM AS CONSULTAS
--     * Desperdício, CMV e filiais compartilham id_filial (1..5) e datas de mar/2026.
--       Proteínas e requisições usam outro cadastro (IND-01, HOSP-02, ESC-03) e datas
--       de nov/2026, SEM chave comum com as filiais de PE: ficam no bloco 8 e não
--       entram no alvo.
--     * Não há cardápio, fichas técnicas nem pax previsto nos CSVs. O "pax" usado é o
--       de refeições produzidas registrado na balança; o "CMV teórico" é o CMV orçado
--       (qtd_prevista_kg × custo_unitario_kg).
--     * O CMV não tem turno: o desvio % do dia vale para todos os turnos do dia; os
--       valores em R$ são rateados pela proporção de pax de cada turno.
--     * Nenhuma consulta lê app_users nem qualquer senha do schema.sql.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 0. CARGA BRONZE – fiel ao arquivo, todas as colunas como vieram
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE bronze_desperdicio AS
SELECT * FROM read_csv_auto('dados_brutos/gastrocore_desperdicio_rdc216.csv', header = true);

CREATE OR REPLACE TABLE bronze_cmv AS
SELECT * FROM read_csv_auto('dados_brutos/gastrocore_consumo_cmv.csv', header = true);

CREATE OR REPLACE TABLE bronze_filiais AS
SELECT * FROM read_csv_auto('dados_brutos/gastrocore_filiais_pe.csv', header = true);

CREATE OR REPLACE TABLE bronze_proteinas AS
SELECT * FROM read_csv_auto('dados_brutos/gastrocore_processamento_proteinas.csv', header = true);

CREATE OR REPLACE TABLE bronze_requisicoes AS
SELECT * FROM read_csv_auto('dados_brutos/gastrocore_requisicoes_compras.csv', header = true);


-- -----------------------------------------------------------------------------
-- 1. CHECAGEM DE INTEGRAÇÃO – antes de cruzar, provar que as chaves batem.
--    Cada linha é um teste; "resultado" é a contagem encontrada e "esperado" o
--    valor que indica integração correta.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE tmp_integracao AS
-- 1a. Volume por fonte
SELECT 'linhas desperdicio'                     AS teste, count(*) AS resultado, 30 AS esperado FROM bronze_desperdicio
UNION ALL SELECT 'linhas cmv',                 count(*), 20 FROM bronze_cmv
UNION ALL SELECT 'linhas filiais',             count(*), 5  FROM bronze_filiais
UNION ALL SELECT 'linhas proteinas',           count(*), 18 FROM bronze_proteinas
UNION ALL SELECT 'linhas requisicoes',         count(*), 18 FROM bronze_requisicoes
-- 1b. Chaves primárias sem duplicidade
UNION ALL SELECT 'id_registro duplicado (desperdicio)', count(*) - count(DISTINCT id_registro), 0 FROM bronze_desperdicio
UNION ALL SELECT 'id_consumo duplicado (cmv)',          count(*) - count(DISTINCT id_consumo),  0 FROM bronze_cmv
UNION ALL SELECT 'id_filial duplicado (filiais)',       count(*) - count(DISTINCT id_filial),   0 FROM bronze_filiais
-- 1c. Órfãos: id_filial dos fatos que não existe na dimensão
UNION ALL SELECT 'desperdicio sem filial no cadastro', count(*), 0
          FROM bronze_desperdicio d ANTI JOIN bronze_filiais f USING (id_filial)
UNION ALL SELECT 'cmv sem filial no cadastro', count(*), 0
          FROM bronze_cmv c ANTI JOIN bronze_filiais f USING (id_filial)
-- 1d. Nome da filial no fato diferente do cadastro (o JOIN é por id, não por nome)
--     Comparação exata, com acento: 'Satelite' (fato) <> 'Satélite' (cadastro) conta.
UNION ALL SELECT 'nome_filial diferente do cadastro (desperdicio)', count(*), 0
          FROM bronze_desperdicio d JOIN bronze_filiais f USING (id_filial)
          WHERE d.nome_filial <> f.nome_unidade
UNION ALL SELECT 'nome_filial diferente do cadastro (cmv)', count(*), 0
          FROM bronze_cmv c JOIN bronze_filiais f USING (id_filial)
          WHERE c.nome_filial <> f.nome_unidade
-- 1e. pax constante dentro do grão (pré-condição para usar 1 pax por dia × filial × turno)
UNION ALL SELECT 'grao com mais de um pax', count(*), 0 FROM (
          SELECT data_registro, id_filial, turno FROM bronze_desperdicio
          GROUP BY ALL HAVING count(DISTINCT refeicoes_produzidas_pax) > 1)
-- 1f. Cobertura cruzada balança × CMV no grão dia × filial
UNION ALL SELECT 'dia x filial com balanca e sem CMV', count(*), 0 FROM (
          SELECT DISTINCT data_registro AS d, id_filial FROM bronze_desperdicio
          EXCEPT SELECT DISTINCT data_competencia, id_filial FROM bronze_cmv)
UNION ALL SELECT 'dia x filial com CMV e sem balanca', count(*), 0 FROM (
          SELECT DISTINCT data_competencia AS d, id_filial FROM bronze_cmv
          EXCEPT SELECT DISTINCT data_registro, id_filial FROM bronze_desperdicio)
UNION ALL SELECT 'filiais sem nenhum fato', count(*), 0
          FROM bronze_filiais f
          WHERE id_filial NOT IN (SELECT id_filial FROM bronze_desperdicio)
            AND id_filial NOT IN (SELECT id_filial FROM bronze_cmv)
-- 1g. Universo 2 não cruza com o universo 1
UNION ALL SELECT 'codigos IND/HOSP/ESC presentes em filiais', count(*), 0
          FROM bronze_filiais WHERE codigo_unidade IN ('IND-01', 'HOSP-02', 'ESC-03');

CREATE OR REPLACE TABLE q_integracao AS
SELECT row_number() OVER () AS n, teste, resultado, esperado,
       CASE WHEN resultado = esperado THEN 'ok' ELSE 'atencao' END AS status
FROM tmp_integracao;
DROP TABLE tmp_integracao;

-- Leitura esperada: as divergências apontadas aqui (nome de Suape sem acento em 9
-- pesagens e 4 registros de CMV, 3 dias × filial sem CMV, Vitória sem fatos) são as
-- mesmas da E2 e da planilha tratada. Nenhuma quebra os JOINs, porque eles usam
-- id_filial + data; e o nome exibido nos resultados é sempre o oficial do cadastro.


-- -----------------------------------------------------------------------------
-- 2. PADRONIZAÇÃO LEVE (SILVER) – mesmas decisões da E2 / planilha tratada
-- -----------------------------------------------------------------------------
-- 2a. Filiais. Dimensão de referência: o nome oficial (com acento) vem daqui e
--     substitui o nome escrito nos fatos (Suape vinha como 'Satelite').
--     A tipologia vem de tipo_operacao (5 tipos, sem reagrupar).
CREATE OR REPLACE TABLE silver_filiais AS
SELECT
    id_filial,
    codigo_unidade,
    nome_unidade                                              AS nome_filial,  -- nome oficial, com acento
    regiao, cidade, uf,
    tipo_operacao,
    CASE
        WHEN tipo_operacao ILIKE 'Cozinha Central%'          THEN 'Central'
        WHEN tipo_operacao ILIKE 'Cozinha Sat%'              THEN 'Satelite'
        WHEN tipo_operacao ILIKE '%Local Mista%'             THEN 'Producao local mista'
        WHEN tipo_operacao ILIKE '%Hospitalar/Corporativa%'  THEN 'Hospitalar/corporativa'
        WHEN tipo_operacao ILIKE 'Refeit%'                   THEN 'Refeitorio regeneracao'
        ELSE 'Outro'
    END                                                        AS tipologia_cozinha,
    capacidade_refeicoes_dia,
    meta_cmv_percentual,
    status_operacional
    -- responsavel_tecnica fica de fora: dado pessoal sem uso analítico
FROM bronze_filiais;

-- 2b. Pesagens.
--     * turno em minúsculas e sem acento (Almoco -> almoco)
--     * tipo de descarte em código curto
--     * temperatura 0,0 °C = "sem aferição" -> NULL
--     * resto_ingesta_por_pax_gramas 0,0 nas linhas que não são resto -> NULL
--       e recalculado a partir de peso e pax (a origem trunca a 2ª casa)
--     * preço por kg implícito, para sinalizar o registro 1 (R$ 13,50 vs R$ 14,00)
CREATE OR REPLACE TABLE silver_desperdicio AS
SELECT
    id_registro,
    CAST(data_registro AS DATE)                                AS data,
    id_filial,
    lower(strip_accents(turno))                                AS turno,
    CASE
        WHEN tipo_descarte ILIKE 'Sobra Limpa%'  THEN 'sobra_limpa'
        WHEN tipo_descarte ILIKE 'Resto Inges%'  THEN 'resto_ingesto'
        WHEN tipo_descarte ILIKE 'Perda em Pre%' THEN 'pre_preparo'
    END                                                        AS tipo_descarte,
    peso_kg,
    custo_estimado_reais,
    round(custo_estimado_reais / NULLIF(peso_kg, 0), 2)        AS preco_implicito_kg,
    CASE WHEN tipo_descarte ILIKE 'Sobra Limpa%'
          AND round(custo_estimado_reais / peso_kg, 2) <> 14.00
         THEN 1 ELSE 0 END                                     AS flag_preco_fora_padrao,
    refeicoes_produzidas_pax                                   AS pax,
    CASE WHEN tipo_descarte ILIKE 'Resto Inges%'
         THEN peso_kg * 1000.0 / NULLIF(refeicoes_produzidas_pax, 0) END AS resto_g_pax_calc,
    CASE WHEN temp_afericao_celsius = 0 THEN NULL ELSE temp_afericao_celsius END AS temp_c,
    status_sanitario,
    motivo_declarado
FROM bronze_desperdicio;

-- 2c. CMV.
--     * categorias fragmentadas agrupadas em grupo_insumo
--     * desvio R$ e % recalculados a partir dos valores (a origem trunca)
--     * FC real recalculado não é possível (não há peso limpo no CSV): mantido
CREATE OR REPLACE TABLE silver_cmv AS
SELECT
    id_consumo,
    CAST(data_competencia AS DATE)                             AS data,
    id_filial,
    CASE
        WHEN categoria_insumo ILIKE 'Proteina%'  THEN 'Proteinas'
        WHEN categoria_insumo ILIKE 'Hortifruti' THEN 'Hortifruti'
        WHEN categoria_insumo ILIKE 'Graos%'     THEN 'Graos e cereais'
        WHEN categoria_insumo ILIKE 'Laticinios' THEN 'Laticinios'
        ELSE categoria_insumo
    END                                                        AS grupo_insumo,
    categoria_insumo,
    nome_insumo,
    qtd_prevista_kg, qtd_real_kg, custo_unitario_kg,
    cmv_orcado_reais,                                          -- CMV teórico
    cmv_realizado_reais,                                       -- CMV real
    cmv_realizado_reais - cmv_orcado_reais                     AS desvio_cmv_reais,
    100.0 * (cmv_realizado_reais - cmv_orcado_reais)
          / NULLIF(cmv_orcado_reais, 0)                        AS desvio_cmv_pct,
    desvio_cmv_percentual                                      AS desvio_cmv_pct_origem,
    replace(classificacao_abc, 'Curva ', '')                   AS classe_abc_origem,
    fator_correcao_teorico, fator_correcao_real,
    fator_correcao_real - fator_correcao_teorico               AS deriva_fc,
    strip_accents(motivo_desvio)                               AS motivo_desvio
FROM bronze_cmv;


-- -----------------------------------------------------------------------------
-- 3. BALANÇA NO GRÃO DIA × FILIAL × TURNO
--    Pivot das pesagens: uma linha por dia × filial × turno.
--    pax é único no grão (teste 1e), então max(pax) = o pax do turno.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE agg_balanca AS
SELECT
    data, id_filial, turno,
    max(pax)                                                                     AS pax,
    count(*)                                                                     AS n_pesagens,
    sum(CASE WHEN tipo_descarte = 'sobra_limpa'   THEN peso_kg END)              AS sobra_limpa_kg,
    sum(CASE WHEN tipo_descarte = 'resto_ingesto' THEN peso_kg END)              AS resto_ingesto_kg,
    sum(CASE WHEN tipo_descarte = 'pre_preparo'   THEN peso_kg END)              AS pre_preparo_kg,
    sum(peso_kg)                                                                 AS desperdicio_total_kg,
    sum(CASE WHEN tipo_descarte = 'sobra_limpa'   THEN custo_estimado_reais END) AS sobra_limpa_reais,
    sum(CASE WHEN tipo_descarte = 'pre_preparo'   THEN custo_estimado_reais END) AS pre_preparo_reais,
    -- temperatura da sobra limpa (a do pré-preparo não entra)
    min(CASE WHEN tipo_descarte = 'sobra_limpa'   THEN temp_c END)               AS temp_sobra_c,
    max(CASE WHEN status_sanitario ILIKE 'Risco Termico%' THEN 1 ELSE 0 END)     AS flag_risco_termico,
    max(flag_preco_fora_padrao)                                                  AS flag_preco_fora_padrao
FROM silver_desperdicio
GROUP BY data, id_filial, turno;


-- -----------------------------------------------------------------------------
-- 4. CMV TEÓRICO × REAL NO GRÃO DIA × FILIAL
--    desvio_cmv_pct = (CMV real − CMV teórico) ÷ CMV teórico × 100
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE agg_cmv_dia AS
SELECT
    data, id_filial,
    count(*)                                                    AS n_insumos_cmv,
    sum(cmv_orcado_reais)                                       AS cmv_orcado_reais,
    sum(cmv_realizado_reais)                                    AS cmv_realizado_reais,
    sum(desvio_cmv_reais)                                       AS desvio_cmv_reais,
    100.0 * sum(desvio_cmv_reais) / NULLIF(sum(cmv_orcado_reais), 0) AS desvio_cmv_pct,
    sum(qtd_real_kg - qtd_prevista_kg)                          AS excesso_consumo_kg
FROM silver_cmv
GROUP BY data, id_filial;


-- -----------------------------------------------------------------------------
-- 5. VISÃO INTEGRADA DIA × FILIAL × TURNO + CRIAÇÃO DO ALVO
--    Exportada como dados_tratados/E3_vw_dia_filial_turno.csv (entra na E4 e na E6).
-- -----------------------------------------------------------------------------
-- Limites do alvo num só lugar (mudar aqui recalcula tudo)
CREATE OR REPLACE TABLE param_alvo AS
SELECT 35.0 AS limite_resto_g_pax, 10.0 AS limite_desvio_cmv_pct;

CREATE OR REPLACE TABLE vw_dia_filial_turno AS
WITH pax_dia AS (
    SELECT data, id_filial, sum(pax) AS pax_dia
    FROM agg_balanca GROUP BY data, id_filial
), base AS (
    SELECT
        b.*,
        p.pax_dia,
        f.codigo_unidade, f.nome_filial, f.tipo_operacao, f.tipologia_cozinha,
        f.capacidade_refeicoes_dia, f.meta_cmv_percentual,
        c.n_insumos_cmv, c.cmv_orcado_reais AS cmv_orcado_dia_reais,
        c.cmv_realizado_reais AS cmv_realizado_dia_reais,
        c.desvio_cmv_reais AS desvio_cmv_dia_reais, c.desvio_cmv_pct
    FROM agg_balanca b
    JOIN pax_dia p          USING (data, id_filial)
    JOIN silver_filiais f   USING (id_filial)
    LEFT JOIN agg_cmv_dia c USING (data, id_filial)    -- LEFT: dia sem CMV continua na visão
)
SELECT
    -- identificação e calendário
    b.data,
    isodow(b.data)                                              AS dia_semana_num,
    ['segunda','terca','quarta','quinta','sexta','sabado','domingo'][isodow(b.data)] AS dia_semana,
    b.id_filial, b.codigo_unidade, b.nome_filial, b.tipo_operacao, b.tipologia_cozinha,
    b.turno,
    CASE b.turno WHEN 'almoco' THEN 1 WHEN 'jantar' THEN 2 WHEN 'ceia' THEN 3 END AS ordem_turno,
    -- volume
    b.pax, b.pax_dia,
    round(100.0 * b.pax_dia / b.capacidade_refeicoes_dia, 1)    AS ocupacao_capacidade_pct,
    b.n_pesagens,
    -- desperdício em kg e g/pax
    b.sobra_limpa_kg, b.resto_ingesto_kg, b.pre_preparo_kg, b.desperdicio_total_kg,
    round(b.sobra_limpa_kg        * 1000.0 / b.pax, 2)          AS sobra_limpa_g_pax,
    round(b.resto_ingesto_kg      * 1000.0 / b.pax, 2)          AS resto_ingesto_g_pax,
    round(b.desperdicio_total_kg  * 1000.0 / b.pax, 2)          AS desperdicio_total_g_pax,
    -- desperdício em R$ (resto-ingesto não tem custo na origem: só sobra + pré-preparo)
    coalesce(b.sobra_limpa_reais, 0) + coalesce(b.pre_preparo_reais, 0) AS custo_desperdicio_reais,
    round((coalesce(b.sobra_limpa_reais, 0) + coalesce(b.pre_preparo_reais, 0)) / b.pax, 4) AS custo_desperdicio_por_pax,
    -- sanitário
    b.temp_sobra_c, b.flag_risco_termico, b.flag_preco_fora_padrao,
    -- CMV teórico × real (R$ rateado por pax do turno; % é do dia)
    round(b.cmv_orcado_dia_reais    * b.pax / b.pax_dia, 2)     AS cmv_orcado_turno_reais,
    round(b.cmv_realizado_dia_reais * b.pax / b.pax_dia, 2)     AS cmv_realizado_turno_reais,
    round(b.desvio_cmv_dia_reais    * b.pax / b.pax_dia, 2)     AS desvio_cmv_turno_reais,
    round(b.cmv_realizado_dia_reais / b.pax_dia, 2)             AS cmv_realizado_por_pax,
    round(b.desvio_cmv_pct, 2)                                  AS desvio_cmv_pct,
    b.meta_cmv_percentual,
    -- componentes do alvo (NULL = não medido)
    CASE WHEN b.resto_ingesto_kg IS NULL THEN NULL
         WHEN b.resto_ingesto_kg * 1000.0 / b.pax > pa.limite_resto_g_pax THEN 1 ELSE 0 END AS flag_resto_acima_35g,
    CASE WHEN b.desvio_cmv_pct IS NULL THEN NULL
         WHEN b.desvio_cmv_pct > pa.limite_desvio_cmv_pct THEN 1 ELSE 0 END             AS flag_cmv_acima_10pct,
    -- ALVO: basta uma condição verdadeira; se nenhuma for verdadeira (ou medida), 0.
    CASE
        WHEN b.resto_ingesto_kg * 1000.0 / b.pax > pa.limite_resto_g_pax THEN 1
        WHEN b.desvio_cmv_pct > pa.limite_desvio_cmv_pct                 THEN 1
        ELSE 0
    END                                                         AS dia_nao_conforme,
    -- transparência: o alvo foi avaliado com as duas condições?
    CASE
        WHEN b.resto_ingesto_kg IS NOT NULL AND b.desvio_cmv_pct IS NOT NULL THEN 'completo'
        WHEN b.resto_ingesto_kg IS NULL     AND b.desvio_cmv_pct IS NULL     THEN 'sem medicao'
        WHEN b.resto_ingesto_kg IS NULL THEN 'parcial: sem pesagem de resto'
        ELSE 'parcial: sem CMV'
    END                                                         AS cobertura_alvo
FROM base b CROSS JOIN param_alvo pa
ORDER BY b.data, b.id_filial, ordem_turno;


-- -----------------------------------------------------------------------------
-- 6. ANÁLISES BIVARIADAS COM O ALVO
-- -----------------------------------------------------------------------------
-- 6a. Tipologia × alvo. Parte da dimensão (LEFT JOIN) para mostrar também a
--     tipologia sem nenhuma linha (Refeitório de Vitória).
CREATE OR REPLACE TABLE q_tipologia_alvo AS
SELECT f.tipologia_cozinha,
       count(v.data)                                       AS linhas,
       coalesce(sum(v.dia_nao_conforme), 0)                AS nao_conformes,
       round(100.0 * avg(v.dia_nao_conforme), 1)           AS pct_nao_conforme,
       round(avg(v.resto_ingesto_g_pax), 1)                AS resto_medio_g_pax,
       round(sum(v.custo_desperdicio_reais), 2)            AS custo_desperdicio_reais
FROM silver_filiais f
LEFT JOIN vw_dia_filial_turno v USING (id_filial)
GROUP BY 1 ORDER BY pct_nao_conforme DESC NULLS LAST;

-- 6b. Filial × alvo
CREATE OR REPLACE TABLE q_filial_alvo AS
SELECT f.codigo_unidade, f.nome_filial, f.tipologia_cozinha,
       count(v.data)                                AS linhas,
       coalesce(sum(v.dia_nao_conforme), 0)         AS nao_conformes,
       round(100.0 * avg(v.dia_nao_conforme), 1)    AS pct_nao_conforme,
       round(avg(v.resto_ingesto_g_pax), 1)         AS resto_medio_g_pax,
       round(avg(v.desvio_cmv_pct), 1)              AS desvio_cmv_medio_pct,
       f.meta_cmv_percentual
FROM silver_filiais f
LEFT JOIN vw_dia_filial_turno v USING (id_filial)
GROUP BY ALL ORDER BY pct_nao_conforme DESC NULLS LAST;

-- 6c. Turno × alvo
CREATE OR REPLACE TABLE q_turno_alvo AS
SELECT turno, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       round(100.0 * avg(dia_nao_conforme), 1) AS pct_nao_conforme,
       round(avg(resto_ingesto_g_pax), 1)      AS resto_medio_g_pax
FROM vw_dia_filial_turno GROUP BY turno ORDER BY min(ordem_turno);

-- 6d. Dia da semana × alvo (só 4 dias na amostra: domingo a quarta)
CREATE OR REPLACE TABLE q_dia_semana_alvo AS
SELECT dia_semana_num, dia_semana, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       round(100.0 * avg(dia_nao_conforme), 1) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY 1, 2 ORDER BY 1;

-- 6e. Tipologia × turno × alvo (onde a não conformidade se concentra)
CREATE OR REPLACE TABLE q_tipologia_turno_alvo AS
SELECT tipologia_cozinha, turno, count(*) AS linhas, sum(dia_nao_conforme) AS nao_conformes,
       round(100.0 * avg(dia_nao_conforme), 1) AS pct_nao_conforme
FROM vw_dia_filial_turno GROUP BY 1, 2, ordem_turno ORDER BY 1, ordem_turno;

-- 6f. Motivo do alvo: qual condição disparou
CREATE OR REPLACE TABLE q_motivo_alvo AS
SELECT CASE
         WHEN flag_resto_acima_35g = 1 AND flag_cmv_acima_10pct = 1 THEN 'resto e CMV'
         WHEN flag_resto_acima_35g = 1 THEN 'so resto-ingesto'
         WHEN flag_cmv_acima_10pct = 1 THEN 'so desvio de CMV'
         ELSE 'conforme'
       END AS motivo,
       count(*) AS linhas
FROM vw_dia_filial_turno GROUP BY 1 ORDER BY linhas DESC;

-- 6g. Categoria de insumo × perda em R$ (desvio de CMV)
CREATE OR REPLACE TABLE q_grupo_insumo_desvio AS
SELECT grupo_insumo,
       count(*)                           AS registros,
       round(sum(cmv_orcado_reais), 2)    AS cmv_teorico_reais,
       round(sum(cmv_realizado_reais), 2) AS cmv_real_reais,
       round(sum(desvio_cmv_reais), 2)    AS perda_reais,
       round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) AS desvio_pct,
       round(100.0 * sum(desvio_cmv_reais) / sum(sum(desvio_cmv_reais)) OVER (), 1) AS participacao_perda_pct
FROM silver_cmv GROUP BY 1 ORDER BY perda_reais DESC;

-- 6h. Desperdício em kg e R$ por pax, por filial (período inteiro)
CREATE OR REPLACE TABLE q_desperdicio_por_pax AS
SELECT codigo_unidade, nome_filial,
       sum(pax)                                                  AS pax_total,
       round(sum(desperdicio_total_kg), 1)                       AS desperdicio_kg,
       round(1000.0 * sum(desperdicio_total_kg) / sum(pax), 1)   AS desperdicio_g_pax,
       round(sum(custo_desperdicio_reais), 2)                    AS custo_desperdicio_reais,
       round(sum(custo_desperdicio_reais) / sum(pax), 3)         AS custo_desperdicio_por_pax
FROM vw_dia_filial_turno GROUP BY 1, 2 ORDER BY desperdicio_g_pax DESC;


-- -----------------------------------------------------------------------------
-- 7. RANKINGS
-- -----------------------------------------------------------------------------
-- 7a. Insumos críticos: desvio em R$ com Curva ABC (80/15/5) sobre o desvio positivo.
--     A classe da origem (Curva A/B/C sobre o valor) fica ao lado para comparação.
CREATE OR REPLACE TABLE q_ranking_insumos AS
WITH base AS (
    SELECT nome_insumo, grupo_insumo,
           sum(cmv_realizado_reais)                                AS cmv_real_reais,
           sum(desvio_cmv_reais)                                   AS desvio_reais,
           100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais)   AS desvio_pct,
           avg(deriva_fc)                                          AS deriva_fc_media,
           string_agg(DISTINCT classe_abc_origem, '/')             AS classe_abc_origem
    FROM silver_cmv GROUP BY 1, 2
), acum AS (
    SELECT *,
           100.0 * sum(desvio_reais) OVER (ORDER BY desvio_reais DESC ROWS UNBOUNDED PRECEDING)
                 / sum(desvio_reais) OVER ()                       AS acumulado_pct,
           100.0 * desvio_reais / sum(desvio_reais) OVER ()        AS participacao_pct
    FROM base
)
SELECT row_number() OVER (ORDER BY desvio_reais DESC) AS rank,
       nome_insumo, grupo_insumo,
       round(cmv_real_reais, 2)  AS cmv_real_reais,
       round(desvio_reais, 2)    AS desvio_reais,
       round(desvio_pct, 2)      AS desvio_pct,
       round(deriva_fc_media, 3) AS deriva_fc_media,
       round(participacao_pct, 1) AS participacao_pct,
       round(acumulado_pct, 1)   AS acumulado_pct,
       CASE WHEN acumulado_pct - participacao_pct < 80 THEN 'A'
            WHEN acumulado_pct - participacao_pct < 95 THEN 'B'
            ELSE 'C' END         AS classe_abc_desvio,
       classe_abc_origem
FROM acum ORDER BY rank;

-- 7b. Preparações com maior sobra limpa (o motivo declarado descreve a preparação)
CREATE OR REPLACE TABLE q_ranking_sobra_limpa AS
SELECT row_number() OVER (ORDER BY d.peso_kg DESC) AS rank,
       d.data, f.nome_filial, d.turno,
       d.peso_kg AS sobra_limpa_kg,
       round(d.peso_kg * 1000.0 / d.pax, 1) AS sobra_limpa_g_pax,
       d.custo_estimado_reais, d.temp_c, d.status_sanitario,
       d.motivo_declarado AS preparacao_motivo
FROM silver_desperdicio d JOIN silver_filiais f USING (id_filial)
WHERE d.tipo_descarte = 'sobra_limpa'
ORDER BY rank
LIMIT 10;


-- -----------------------------------------------------------------------------
-- 8. UNIVERSO 2 – AÇOUGUE E COMPRAS (nov/2026, unidades IND-01 / HOSP-02 / ESC-03)
--    Tipologia vem do seed de kitchen_units do schema.sql v0.4.0.
--    Não cruza com as filiais de PE nem com o alvo.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE silver_proteinas AS
SELECT
    CAST(data_processamento AS DATE) AS data,
    unidade_codigo,
    CASE unidade_codigo WHEN 'IND-01'  THEN 'industrial'
                        WHEN 'HOSP-02' THEN 'hospitalar'
                        WHEN 'ESC-03'  THEN 'escolar' END AS tipologia_cliente,
    lower(turno) AS turno,
    CASE tipo_proteina WHEN 'BOVINA' THEN 'bovino' WHEN 'SUINA' THEN 'suino'
                       WHEN 'PESCADOS' THEN 'peixe' WHEN 'AVES' THEN 'aves'
                       WHEN 'EMBUTIDOS' THEN 'embutidos' WHEN 'MIUDOS' THEN 'miudos'
                       ELSE lower(tipo_proteina) END AS categoria,
    nome_proteina,
    peso_bruto_kg,
    peso_bruto_kg - peso_pos_descong_kg AS perda_degelo_kg,
    apara_kg, rejeito_kg, peso_limpo_kg, perda_total_kg, perda_pct,
    fator_correcao_real, limite_perda_pct,
    perda_pct - limite_perda_pct AS excesso_perda_pp,
    -- CRITICO_DESCONGELAMENTO (perda 35% > limite 25%) tratado como acima do limite:
    -- mapeamento PROVISÓRIO, aguardando confirmação do CESIC (mesmo da planilha tratada).
    CASE status_perda WHEN 'DENTRO_DA_META'          THEN 'dentro_da_meta'
                      WHEN 'ACIMA_DO_LIMITE'         THEN 'acima_do_limite'
                      WHEN 'CRITICO_DESCONGELAMENTO' THEN 'acima_do_limite'
                      END AS status_perda,
    status_perda AS status_perda_origem
FROM bronze_proteinas;

CREATE OR REPLACE TABLE q_proteinas_tipologia AS
SELECT tipologia_cliente, categoria,
       count(*) AS lotes,
       round(sum(peso_bruto_kg), 2) AS peso_bruto_kg,
       round(sum(perda_total_kg), 2) AS perda_kg,
       round(100.0 * sum(perda_total_kg) / sum(peso_bruto_kg), 2) AS perda_pct_ponderada,
       round(sum(perda_degelo_kg), 2) AS perda_degelo_kg,
       sum(CASE WHEN status_perda = 'acima_do_limite' THEN 1 ELSE 0 END) AS lotes_acima
FROM silver_proteinas GROUP BY 1, 2 ORDER BY 1, perda_pct_ponderada DESC;

-- Unidades padronizadas como na planilha tratada: KG -> kg, UNI/UND -> un, GL -> gl.
-- Galão (gl) não é convertido em litros: o volume do galão não foi informado.
CREATE OR REPLACE TABLE silver_requisicoes AS
SELECT
    tipo_movimento,
    CAST(data_solicitacao AS DATE) AS data,
    unidade_codigo,
    lower(turno) AS turno,
    categoria_item, nome_item,
    CASE upper(unidade_medida) WHEN 'KG' THEN 'kg' WHEN 'UND' THEN 'un'
                               WHEN 'UNI' THEN 'un' WHEN 'GL' THEN 'gl'
                               ELSE lower(unidade_medida) END AS unidade_medida,
    saldo_estoque, qtd_solicitada, qtd_entregue, qtd_pendente,
    valor_unit_estimado, valor_total_estimado,
    qtd_entregue * valor_unit_estimado AS valor_entregue,
    CASE WHEN qtd_entregue > saldo_estoque THEN 1 ELSE 0 END AS flag_entrega_maior_saldo
FROM bronze_requisicoes;

CREATE OR REPLACE TABLE q_requisicoes_resumo AS
SELECT tipo_movimento, unidade_codigo, count(*) AS movimentos,
       round(sum(valor_total_estimado), 2) AS valor_solicitado,
       round(sum(valor_entregue), 2) AS valor_entregue,
       round(100.0 * sum(qtd_entregue) / sum(qtd_solicitada), 1) AS atendimento_qtd_pct,
       sum(flag_entrega_maior_saldo) AS entregas_maior_que_saldo
FROM silver_requisicoes GROUP BY 1, 2 ORDER BY 1, 2;


-- -----------------------------------------------------------------------------
-- 9. CONFERÊNCIA – números que E2 (Excel), E4 (Python) e E6 (Power BI) devem repetir
-- -----------------------------------------------------------------------------
CREATE OR REPLACE TABLE q_conferencia AS
SELECT 'linhas_dia_filial_turno'  AS indicador, count(*)::DOUBLE AS valor FROM vw_dia_filial_turno
UNION ALL SELECT 'dias_nao_conformes',  sum(dia_nao_conforme) FROM vw_dia_filial_turno
UNION ALL SELECT 'pct_nao_conforme', round(100.0 * avg(dia_nao_conforme), 1) FROM vw_dia_filial_turno
UNION ALL SELECT 'linhas_alvo_completo', count(*) FROM vw_dia_filial_turno WHERE cobertura_alvo = 'completo'
UNION ALL SELECT 'resto_ingesto_g_pax_global',
          round(1000.0 * sum(resto_ingesto_kg) / sum(CASE WHEN resto_ingesto_kg IS NOT NULL THEN pax END), 2)
          FROM vw_dia_filial_turno
UNION ALL SELECT 'desperdicio_total_kg', round(sum(peso_kg), 1) FROM silver_desperdicio
UNION ALL SELECT 'custo_desperdicio_reais_total', round(sum(custo_estimado_reais), 2) FROM silver_desperdicio
UNION ALL SELECT 'cmv_teorico_reais_total', round(sum(cmv_orcado_reais), 2) FROM silver_cmv
UNION ALL SELECT 'cmv_real_reais_total', round(sum(cmv_realizado_reais), 2) FROM silver_cmv
UNION ALL SELECT 'desvio_cmv_reais_total', round(sum(desvio_cmv_reais), 2) FROM silver_cmv
UNION ALL SELECT 'desvio_cmv_pct_global',
          round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2) FROM silver_cmv;

SELECT * FROM q_conferencia;


-- -----------------------------------------------------------------------------
-- 10. EXPORTAÇÃO – os 15 resultados em CSV (UTF-8, vírgula, decimal com ponto)
--     A visão vw_dia_filial_turno é a que entra na E4 (Python) e na E6 (Power BI).
--     Para abrir no Excel com acentos: Dados > Obter Dados > De Texto/CSV.
-- -----------------------------------------------------------------------------
COPY q_integracao             TO 'dados_tratados/E3_q_integracao.csv' (HEADER, DELIMITER ',');
COPY vw_dia_filial_turno      TO 'dados_tratados/E3_vw_dia_filial_turno.csv' (HEADER, DELIMITER ',');
COPY q_tipologia_alvo         TO 'dados_tratados/E3_q_tipologia_alvo.csv' (HEADER, DELIMITER ',');
COPY q_filial_alvo            TO 'dados_tratados/E3_q_filial_alvo.csv' (HEADER, DELIMITER ',');
COPY q_turno_alvo             TO 'dados_tratados/E3_q_turno_alvo.csv' (HEADER, DELIMITER ',');
COPY q_dia_semana_alvo        TO 'dados_tratados/E3_q_dia_semana_alvo.csv' (HEADER, DELIMITER ',');
COPY q_tipologia_turno_alvo   TO 'dados_tratados/E3_q_tipologia_turno_alvo.csv' (HEADER, DELIMITER ',');
COPY q_motivo_alvo            TO 'dados_tratados/E3_q_motivo_alvo.csv' (HEADER, DELIMITER ',');
COPY q_grupo_insumo_desvio    TO 'dados_tratados/E3_q_grupo_insumo_desvio.csv' (HEADER, DELIMITER ',');
COPY q_desperdicio_por_pax    TO 'dados_tratados/E3_q_desperdicio_por_pax.csv' (HEADER, DELIMITER ',');
COPY q_ranking_insumos        TO 'dados_tratados/E3_q_ranking_insumos.csv' (HEADER, DELIMITER ',');
COPY q_ranking_sobra_limpa    TO 'dados_tratados/E3_q_ranking_sobra_limpa.csv' (HEADER, DELIMITER ',');
COPY q_proteinas_tipologia    TO 'dados_tratados/E3_q_proteinas_tipologia.csv' (HEADER, DELIMITER ',');
COPY q_requisicoes_resumo     TO 'dados_tratados/E3_q_requisicoes_resumo.csv' (HEADER, DELIMITER ',');
COPY q_conferencia            TO 'dados_tratados/E3_q_conferencia.csv' (HEADER, DELIMITER ',');
