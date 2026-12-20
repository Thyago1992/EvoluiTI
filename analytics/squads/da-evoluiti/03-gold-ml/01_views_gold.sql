-- ==============================================================================
-- Sprint 3 · Camada Gold: views e algoritmos analíticos · Prato Certo · Equipe EvoluiTI
-- Lê só o schema analytics (Sprint 2). Idempotente: CREATE OR REPLACE VIEW.
--
-- Uso (depois da Sprint 2, na raiz do repositório):
--     psql -d prato_certo -f analytics/squads/da-evoluiti/03-gold-ml/01_views_gold.sql
--     psql -d prato_certo -f analytics/squads/da-evoluiti/03-gold-ml/02_conferencia.sql
--
-- Views:
--   analytics.vw_cmv_planejado_vs_real           CMV orçado × realizado por dia × unidade × turno
--   analytics.vw_cmv_planejado_vs_real_insumo    o mesmo, aberto por insumo
--   analytics.vw_desperdicio_conformidade_termica desperdício e conformidade térmica RDC 216 por dia × unidade
--   analytics.vw_curva_abc_insumos               Curva ABC 80/15/5 do gasto com insumos
--   analytics.vw_anomalias_desperdicio           Z-Score de desperdicio_kg / pax por dia × unidade
--
-- Fora desta versão: a Previsão de Compras Sazonal (depende de definir o per capita e o estoque
-- válido com a CESIC) e o Kardex (não há dados de stock_movements). Veja o README da pasta.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. CMV planejado × real
--    Grão do alvo: dia × unidade × turno. Desvio % = (realizado − orçado) ÷ orçado; gatilho de 10%.
--    CMV % = custo realizado ÷ faturamento; faixas oficiais ≤ 32 saudável, ≤ 36 atenção, > 36 crítico.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_cmv_planejado_vs_real AS
SELECT c.data,
       c.id_filial,
       u.nome_curto                                                    AS unidade,
       u.unidade_erp,
       u.segmento,
       c.turno,
       c.pax_previsto,
       c.pax_servido,
       c.cmv_orcado_reais                                              AS cmv_planejado_reais,
       c.cmv_realizado_reais                                           AS cmv_real_reais,
       c.desvio_cmv_reais,
       round(100 * c.desvio_cmv_reais / nullif(c.cmv_orcado_reais, 0), 2)      AS desvio_cmv_pct,
       (c.desvio_cmv_reais > 0.10 * c.cmv_orcado_reais)                        AS desvio_acima_10pct,
       c.faturamento_real_reais,
       round(100 * c.custo_total_realizado_reais / nullif(c.faturamento_real_reais, 0), 2) AS cmv_pct_faturamento,
       u.meta_cmv_pct,
       CASE WHEN c.custo_total_realizado_reais <= 0.32 * c.faturamento_real_reais THEN 'Saudável'
            WHEN c.custo_total_realizado_reais <= 0.36 * c.faturamento_real_reais THEN 'Atenção'
            ELSE 'Crítico' END                                                  AS faixa_cmv,
       c.dia_nao_conforme
FROM analytics.fato_cardapio c
JOIN analytics.dim_unidade u USING (id_filial);

CREATE OR REPLACE VIEW analytics.vw_cmv_planejado_vs_real_insumo AS
SELECT f.data,
       f.id_filial,
       u.nome_curto                                                    AS unidade,
       u.unidade_erp,
       f.turno,
       i.nome_insumo,
       i.grupo,
       f.qtd_prevista_kg,
       f.qtd_real_kg,
       f.cmv_orcado_reais                                              AS cmv_planejado_reais,
       f.cmv_realizado_reais                                           AS cmv_real_reais,
       f.desvio_cmv_reais,
       round(100 * f.desvio_cmv_reais / nullif(f.cmv_orcado_reais, 0), 2) AS desvio_cmv_pct,
       f.fc_ficha,
       f.fc_real,
       round(f.fc_real - f.fc_ficha, 4)                                AS deriva_fc
FROM analytics.fato_consumo f
JOIN analytics.dim_unidade u USING (id_filial)
JOIN analytics.dim_insumo  i USING (id_insumo);

-- ------------------------------------------------------------------------------
-- 2. Desperdício e conformidade térmica (RDC 216 e CESIC)
--    Quente ≥ 60 °C; Hot Box ≥ 65 °C; frio ≤ 4 °C (proteínas) e ≤ 5 °C (hortifrúti e lácteos).
--    A regra é recalculada aqui a partir da temperatura e conferida com a coluna conforme da Gold.
--    Resto-ingesto e desperdício por pax usam refeições SERVIDAS (regra da CESIC).
-- ------------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_desperdicio_conformidade_termica AS
WITH desperdicio AS (
    SELECT data, id_filial,
           sum(peso_kg)                                                   AS desperdicio_kg,
           sum(peso_kg) FILTER (WHERE tipo_descarte = 'Sobra limpa')      AS sobra_limpa_kg,
           sum(peso_kg) FILTER (WHERE tipo_descarte = 'Resto-ingesto')    AS resto_ingesto_kg,
           sum(peso_kg) FILTER (WHERE tipo_descarte = 'Pré-preparo')      AS pre_preparo_kg,
           sum(custo_reais)                                               AS custo_desperdicio_reais
    FROM analytics.fato_desperdicio
    GROUP BY data, id_filial
), pax AS (
    SELECT data, id_filial, sum(pax_servido) AS pax_servido, sum(flag_risco_termico) AS turnos_risco_termico
    FROM analytics.fato_cardapio
    GROUP BY data, id_filial
), termo AS (
    SELECT data, id_filial,
           count(*) FILTER (WHERE afericao_valida = 1)                                         AS afericoes_validas,
           count(*) FILTER (WHERE afericao_valida = 1 AND (
                  (cadeia_termica = 'Quente' AND equipamento ILIKE '%Hot Box%' AND temperatura_c >= 65)
               OR (cadeia_termica = 'Quente' AND equipamento NOT ILIKE '%Hot Box%' AND temperatura_c >= 60)
               OR (cadeia_termica = 'Frio' AND equipamento ILIKE '%Prote%' AND temperatura_c <= 4)
               OR (cadeia_termica = 'Frio' AND equipamento NOT ILIKE '%Prote%' AND temperatura_c <= 5)))  AS afericoes_conformes,
           count(*) FILTER (WHERE afericao_valida = 1 AND equipamento ILIKE '%Hot Box%' AND temperatura_c < 65) AS hotbox_abaixo_65,
           count(*) FILTER (WHERE afericao_valida = 1 AND cadeia_termica = 'Quente'
                            AND equipamento NOT ILIKE '%Hot Box%' AND temperatura_c < 60)       AS quente_abaixo_60,
           count(*) FILTER (WHERE afericao_valida = 1 AND cadeia_termica = 'Frio' AND (
                  (equipamento ILIKE '%Prote%' AND temperatura_c > 4)
               OR (equipamento NOT ILIKE '%Prote%' AND temperatura_c > 5)))                     AS frio_acima_limite
    FROM analytics.fato_termometria
    GROUP BY data, id_filial
)
SELECT p.data,
       p.id_filial,
       u.nome_curto                                                   AS unidade,
       u.unidade_erp,
       u.recebe_hotbox,
       p.pax_servido,
       d.desperdicio_kg,
       d.sobra_limpa_kg,
       d.resto_ingesto_kg,
       d.pre_preparo_kg,
       d.custo_desperdicio_reais,
       round(1000 * d.desperdicio_kg   / nullif(p.pax_servido, 0), 2) AS desperdicio_g_pax,
       round(1000 * d.resto_ingesto_kg / nullif(p.pax_servido, 0), 2) AS resto_ingesto_g_pax,
       p.turnos_risco_termico,
       t.afericoes_validas,
       t.afericoes_conformes,
       round(100.0 * t.afericoes_conformes / nullif(t.afericoes_validas, 0), 2) AS conformidade_termica_pct,
       t.hotbox_abaixo_65,
       t.quente_abaixo_60,
       t.frio_acima_limite
FROM pax p
JOIN analytics.dim_unidade u USING (id_filial)
LEFT JOIN desperdicio d USING (data, id_filial)
LEFT JOIN termo t       USING (data, id_filial);

-- ------------------------------------------------------------------------------
-- 3. Curva ABC 80/15/5 do gasto com insumos
--    Gasto = CMV realizado no período. Classe A até 80% do gasto acumulado, B até 95%, C o resto.
--    Mesma regra do painel E6: o acumulado do insumo (do maior para o menor) define a classe.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_curva_abc_insumos AS
WITH gasto AS (
    SELECT i.id_insumo, i.nome_insumo, i.grupo,
           sum(f.cmv_realizado_reais) AS gasto_reais,
           sum(f.desvio_cmv_reais)    AS desvio_reais
    FROM analytics.fato_consumo f
    JOIN analytics.dim_insumo i USING (id_insumo)
    GROUP BY i.id_insumo, i.nome_insumo, i.grupo
), acumulado AS (
    SELECT *,
           gasto_reais / sum(gasto_reais) OVER ()                                              AS participacao,
           sum(gasto_reais) OVER (ORDER BY gasto_reais DESC, id_insumo) / sum(gasto_reais) OVER () AS acumulado
    FROM gasto
)
SELECT row_number() OVER (ORDER BY gasto_reais DESC, id_insumo) AS ranking,
       id_insumo, nome_insumo, grupo,
       round(gasto_reais, 2)          AS gasto_reais,
       round(100 * participacao, 2)   AS participacao_pct,
       round(100 * acumulado, 2)      AS acumulado_pct,
       CASE WHEN acumulado <= 0.80 THEN 'A'
            WHEN acumulado <= 0.95 THEN 'B'
            ELSE 'C' END              AS classe_abc,
       round(desvio_reais, 2)         AS desvio_cmv_reais
FROM acumulado;

-- ------------------------------------------------------------------------------
-- 4. Detector de anomalias (Z-Score)
--    Métrica da sprint: desperdicio_kg / pax servido, por dia × unidade.
--    Sinaliza quando o valor passa de média + 2 × desvio-padrão da PRÓPRIA unidade nos 180 dias.
--    Desvio-padrão populacional (stddev_pop), o mesmo das medidas Z do painel E6.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_anomalias_desperdicio AS
WITH base AS (
    SELECT data, id_filial, unidade, unidade_erp, pax_servido, desperdicio_kg,
           desperdicio_kg / nullif(pax_servido, 0) AS desperdicio_kg_pax
    FROM analytics.vw_desperdicio_conformidade_termica
), estat AS (
    SELECT *,
           avg(desperdicio_kg_pax)        OVER (PARTITION BY id_filial) AS media_unidade,
           stddev_pop(desperdicio_kg_pax) OVER (PARTITION BY id_filial) AS dp_unidade
    FROM base
)
SELECT data, id_filial, unidade, unidade_erp, pax_servido,
       round(desperdicio_kg, 2)                                         AS desperdicio_kg,
       round(1000 * desperdicio_kg_pax, 2)                              AS desperdicio_g_pax,
       round(1000 * media_unidade, 2)                                   AS media_g_pax_unidade,
       round(1000 * dp_unidade, 2)                                      AS dp_g_pax_unidade,
       round(1000 * (media_unidade + 2 * dp_unidade), 2)                AS limite_g_pax,
       round((desperdicio_kg_pax - media_unidade) / nullif(dp_unidade, 0), 2) AS z_score,
       (desperdicio_kg_pax > media_unidade + 2 * dp_unidade)            AS anomalia
FROM estat;
