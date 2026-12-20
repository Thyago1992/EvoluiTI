-- ==============================================================================
-- Sprint 3 · Conferência das views com os números de controle da E3 e do painel E6
-- Para com erro se algum número não bater.
--     psql -d prato_certo -v ON_ERROR_STOP=1 -f analytics/squads/da-evoluiti/03-gold-ml/02_conferencia.sql
-- ==============================================================================

CREATE TEMP TABLE conferencia AS
SELECT * FROM (VALUES
    ('Desvio de CMV (R$)',                (SELECT round(sum(desvio_cmv_reais), 2) FROM analytics.vw_cmv_planejado_vs_real), 542417.39),
    ('Desvio de CMV (%)',                 (SELECT round(100 * sum(desvio_cmv_reais) / sum(cmv_planejado_reais), 2) FROM analytics.vw_cmv_planejado_vs_real), 7.70),
    ('Turnos com desvio > 10%',           (SELECT count(*) FILTER (WHERE desvio_acima_10pct) FROM analytics.vw_cmv_planejado_vs_real), 263),
    ('CMV % do faturamento',              (SELECT round(100 * sum(c.custo_total_realizado_reais) / sum(c.faturamento_real_reais), 2) FROM analytics.fato_cardapio c), 37.02),
    ('Desvio por insumo = desvio do turno', (SELECT round(sum(desvio_cmv_reais), 2) FROM analytics.vw_cmv_planejado_vs_real_insumo), 542417.39),
    ('Desperdício total (kg)',            (SELECT round(sum(desperdicio_kg), 1) FROM analytics.vw_desperdicio_conformidade_termica), 77649.1),
    ('Resto-ingesto (g/pax servido)',     (SELECT round(1000 * sum(resto_ingesto_kg) / sum(pax_servido), 2) FROM analytics.vw_desperdicio_conformidade_termica), 33.99),
    ('Conformidade térmica (%)',          (SELECT round(100.0 * sum(afericoes_conformes) / sum(afericoes_validas), 2) FROM analytics.vw_desperdicio_conformidade_termica), 96.69),
    ('Aferições fora da faixa',           (SELECT sum(afericoes_validas) - sum(afericoes_conformes) FROM analytics.vw_desperdicio_conformidade_termica), 137),
    ('Regra térmica = coluna conforme da Gold', (SELECT sum(afericoes_conformes) FROM analytics.vw_desperdicio_conformidade_termica), (SELECT sum(conforme) FROM analytics.fato_termometria)),
    ('Turnos em risco térmico',           (SELECT sum(turnos_risco_termico) FROM analytics.vw_desperdicio_conformidade_termica), 275),
    ('Insumos classe A (ABC do gasto)',   (SELECT count(*) FROM analytics.vw_curva_abc_insumos WHERE classe_abc = 'A'), 6),
    ('Curva ABC soma 100%',               (SELECT round(sum(participacao_pct), 0) FROM analytics.vw_curva_abc_insumos), 100),
    ('Anomalias de desperdício (Z > 2)',  (SELECT count(*) FILTER (WHERE anomalia) FROM analytics.vw_anomalias_desperdicio), 51),
    ('Dias com anomalia',                 (SELECT count(DISTINCT data) FILTER (WHERE anomalia) FROM analytics.vw_anomalias_desperdicio), 12)
) AS t(indicador, calculado, esperado);

SELECT indicador, calculado, esperado, CASE WHEN calculado = esperado THEN 'ok' ELSE 'DIVERGE' END AS situacao
FROM conferencia;

DO $$
DECLARE n integer;
BEGIN
    SELECT count(*) INTO n FROM conferencia WHERE calculado IS DISTINCT FROM esperado;
    IF n > 0 THEN
        RAISE EXCEPTION '% número(s) não bateram com a E3 / E6', n;
    END IF;
    RAISE NOTICE 'Conferência ok: % números batem', (SELECT count(*) FROM conferencia);
END $$;
