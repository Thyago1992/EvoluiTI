-- ==============================================================================
-- Sprint 2 · Carga do schema analytics a partir dos CSVs da camada Gold (E6/dados_gold/)
-- Idempotente: cada tabela é lida numa área temporária e gravada com INSERT ... ON CONFLICT DO UPDATE.
-- Rodar depois do 01_analytics_schema.sql, na raiz do repositório (os caminhos do \copy são relativos a ela):
--     psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/02_carga_gold.sql
-- Para regerar os CSVs: E3/E3_consultas_prato_certo.sql e depois E6/E6_gold.sql (veja o README da E6).
-- ==============================================================================

\set ON_ERROR_STOP on
BEGIN;

-- dim_tempo
CREATE TEMP TABLE stg_dim_tempo (LIKE analytics.dim_tempo INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_dim_tempo (data, ano, mes_num, ano_mes, mes_abrev, mes_nome, mes_rotulo, trimestre, semana_iso, dia_mes, ordem_dia_semana, dia_semana, dia_semana_abrev, tipo_dia) FROM 'E6/dados_gold/dim_tempo.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.dim_tempo (data, ano, mes_num, ano_mes, mes_abrev, mes_nome, mes_rotulo, trimestre, semana_iso, dia_mes, ordem_dia_semana, dia_semana, dia_semana_abrev, tipo_dia)
SELECT data, ano, mes_num, ano_mes, mes_abrev, mes_nome, mes_rotulo, trimestre, semana_iso, dia_mes, ordem_dia_semana, dia_semana, dia_semana_abrev, tipo_dia FROM stg_dim_tempo
ON CONFLICT (data) DO UPDATE SET
    ano = EXCLUDED.ano,
    mes_num = EXCLUDED.mes_num,
    ano_mes = EXCLUDED.ano_mes,
    mes_abrev = EXCLUDED.mes_abrev,
    mes_nome = EXCLUDED.mes_nome,
    mes_rotulo = EXCLUDED.mes_rotulo,
    trimestre = EXCLUDED.trimestre,
    semana_iso = EXCLUDED.semana_iso,
    dia_mes = EXCLUDED.dia_mes,
    ordem_dia_semana = EXCLUDED.ordem_dia_semana,
    dia_semana = EXCLUDED.dia_semana,
    dia_semana_abrev = EXCLUDED.dia_semana_abrev,
    tipo_dia = EXCLUDED.tipo_dia;

-- dim_unidade
CREATE TEMP TABLE stg_dim_unidade (LIKE analytics.dim_unidade INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_dim_unidade (id_filial, codigo_unidade, nome_unidade, nome_curto, cidade, regiao, segmento, tipo_operacao, unidade_erp, recebe_hotbox, capacidade_refeicoes_dia, meta_cmv_pct, preco_contrato_pax) FROM 'E6/dados_gold/dim_unidade.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.dim_unidade (id_filial, codigo_unidade, nome_unidade, nome_curto, cidade, regiao, segmento, tipo_operacao, unidade_erp, recebe_hotbox, capacidade_refeicoes_dia, meta_cmv_pct, preco_contrato_pax)
SELECT id_filial, codigo_unidade, nome_unidade, nome_curto, cidade, regiao, segmento, tipo_operacao, unidade_erp, recebe_hotbox, capacidade_refeicoes_dia, meta_cmv_pct, preco_contrato_pax FROM stg_dim_unidade
ON CONFLICT (id_filial) DO UPDATE SET
    codigo_unidade = EXCLUDED.codigo_unidade,
    nome_unidade = EXCLUDED.nome_unidade,
    nome_curto = EXCLUDED.nome_curto,
    cidade = EXCLUDED.cidade,
    regiao = EXCLUDED.regiao,
    segmento = EXCLUDED.segmento,
    tipo_operacao = EXCLUDED.tipo_operacao,
    unidade_erp = EXCLUDED.unidade_erp,
    recebe_hotbox = EXCLUDED.recebe_hotbox,
    capacidade_refeicoes_dia = EXCLUDED.capacidade_refeicoes_dia,
    meta_cmv_pct = EXCLUDED.meta_cmv_pct,
    preco_contrato_pax = EXCLUDED.preco_contrato_pax;

-- dim_turno
CREATE TEMP TABLE stg_dim_turno (LIKE analytics.dim_turno INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_dim_turno (turno, turno_nome, ordem_turno) FROM 'E6/dados_gold/dim_turno.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.dim_turno (turno, turno_nome, ordem_turno)
SELECT turno, turno_nome, ordem_turno FROM stg_dim_turno
ON CONFLICT (turno) DO UPDATE SET
    turno_nome = EXCLUDED.turno_nome,
    ordem_turno = EXCLUDED.ordem_turno;

-- dim_receita
CREATE TEMP TABLE stg_dim_receita (LIKE analytics.dim_receita INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_dim_receita (id_receita, prato_origem, nome_receita, categoria, proteina_principal, turno_mais_comum, turnos_no_cardapio) FROM 'E6/dados_gold/dim_receita.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.dim_receita (id_receita, prato_origem, nome_receita, categoria, proteina_principal, turno_mais_comum, turnos_no_cardapio)
SELECT id_receita, prato_origem, nome_receita, categoria, proteina_principal, turno_mais_comum, turnos_no_cardapio FROM stg_dim_receita
ON CONFLICT (id_receita) DO UPDATE SET
    prato_origem = EXCLUDED.prato_origem,
    nome_receita = EXCLUDED.nome_receita,
    categoria = EXCLUDED.categoria,
    proteina_principal = EXCLUDED.proteina_principal,
    turno_mais_comum = EXCLUDED.turno_mais_comum,
    turnos_no_cardapio = EXCLUDED.turnos_no_cardapio;

-- dim_insumo
CREATE TEMP TABLE stg_dim_insumo (LIKE analytics.dim_insumo INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_dim_insumo (id_insumo, nome_origem, nome_insumo, categoria, grupo, classe_abc_cmv, classe_abc_desvio, ranking_desvio) FROM 'E6/dados_gold/dim_insumo.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.dim_insumo (id_insumo, nome_origem, nome_insumo, categoria, grupo, classe_abc_cmv, classe_abc_desvio, ranking_desvio)
SELECT id_insumo, nome_origem, nome_insumo, categoria, grupo, classe_abc_cmv, classe_abc_desvio, ranking_desvio FROM stg_dim_insumo
ON CONFLICT (id_insumo) DO UPDATE SET
    nome_origem = EXCLUDED.nome_origem,
    nome_insumo = EXCLUDED.nome_insumo,
    categoria = EXCLUDED.categoria,
    grupo = EXCLUDED.grupo,
    classe_abc_cmv = EXCLUDED.classe_abc_cmv,
    classe_abc_desvio = EXCLUDED.classe_abc_desvio,
    ranking_desvio = EXCLUDED.ranking_desvio;

-- fato_cardapio
CREATE TEMP TABLE stg_fato_cardapio (LIKE analytics.fato_cardapio INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_cardapio (id_cardapio, data, id_filial, turno, id_receita, guarnicao, salada, sobremesa, pax_previsto, pax_servido, erro_pax, faixa_erro_pax, ordem_faixa_erro_pax, faturamento_previsto_reais, faturamento_real_reais, custo_total_realizado_reais, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, sobra_limpa_kg, resto_ingesto_kg, flag_resto_acima_35g, flag_cmv_acima_10pct, dia_nao_conforme, motivo_alvo, flag_risco_termico) FROM 'E6/dados_gold/fato_cardapio.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_cardapio (id_cardapio, data, id_filial, turno, id_receita, guarnicao, salada, sobremesa, pax_previsto, pax_servido, erro_pax, faixa_erro_pax, ordem_faixa_erro_pax, faturamento_previsto_reais, faturamento_real_reais, custo_total_realizado_reais, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, sobra_limpa_kg, resto_ingesto_kg, flag_resto_acima_35g, flag_cmv_acima_10pct, dia_nao_conforme, motivo_alvo, flag_risco_termico)
SELECT id_cardapio, data, id_filial, turno, id_receita, guarnicao, salada, sobremesa, pax_previsto, pax_servido, erro_pax, faixa_erro_pax, ordem_faixa_erro_pax, faturamento_previsto_reais, faturamento_real_reais, custo_total_realizado_reais, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, sobra_limpa_kg, resto_ingesto_kg, flag_resto_acima_35g, flag_cmv_acima_10pct, dia_nao_conforme, motivo_alvo, flag_risco_termico FROM stg_fato_cardapio
ON CONFLICT (id_cardapio) DO UPDATE SET
    data = EXCLUDED.data,
    id_filial = EXCLUDED.id_filial,
    turno = EXCLUDED.turno,
    id_receita = EXCLUDED.id_receita,
    guarnicao = EXCLUDED.guarnicao,
    salada = EXCLUDED.salada,
    sobremesa = EXCLUDED.sobremesa,
    pax_previsto = EXCLUDED.pax_previsto,
    pax_servido = EXCLUDED.pax_servido,
    erro_pax = EXCLUDED.erro_pax,
    faixa_erro_pax = EXCLUDED.faixa_erro_pax,
    ordem_faixa_erro_pax = EXCLUDED.ordem_faixa_erro_pax,
    faturamento_previsto_reais = EXCLUDED.faturamento_previsto_reais,
    faturamento_real_reais = EXCLUDED.faturamento_real_reais,
    custo_total_realizado_reais = EXCLUDED.custo_total_realizado_reais,
    cmv_orcado_reais = EXCLUDED.cmv_orcado_reais,
    cmv_realizado_reais = EXCLUDED.cmv_realizado_reais,
    desvio_cmv_reais = EXCLUDED.desvio_cmv_reais,
    sobra_limpa_kg = EXCLUDED.sobra_limpa_kg,
    resto_ingesto_kg = EXCLUDED.resto_ingesto_kg,
    flag_resto_acima_35g = EXCLUDED.flag_resto_acima_35g,
    flag_cmv_acima_10pct = EXCLUDED.flag_cmv_acima_10pct,
    dia_nao_conforme = EXCLUDED.dia_nao_conforme,
    motivo_alvo = EXCLUDED.motivo_alvo,
    flag_risco_termico = EXCLUDED.flag_risco_termico;

-- fato_desperdicio
CREATE TEMP TABLE stg_fato_desperdicio (LIKE analytics.fato_desperdicio INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_desperdicio (id_registro, data, id_filial, turno, id_receita, tipo_descarte, peso_kg, custo_reais, temperatura_c, status_sanitario, causa, grupo_alimentar, houve_transporte, qtd_cubas_gn) FROM 'E6/dados_gold/fato_desperdicio.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_desperdicio (id_registro, data, id_filial, turno, id_receita, tipo_descarte, peso_kg, custo_reais, temperatura_c, status_sanitario, causa, grupo_alimentar, houve_transporte, qtd_cubas_gn)
SELECT id_registro, data, id_filial, turno, id_receita, tipo_descarte, peso_kg, custo_reais, temperatura_c, status_sanitario, causa, grupo_alimentar, houve_transporte, qtd_cubas_gn FROM stg_fato_desperdicio
ON CONFLICT (id_registro) DO UPDATE SET
    data = EXCLUDED.data,
    id_filial = EXCLUDED.id_filial,
    turno = EXCLUDED.turno,
    id_receita = EXCLUDED.id_receita,
    tipo_descarte = EXCLUDED.tipo_descarte,
    peso_kg = EXCLUDED.peso_kg,
    custo_reais = EXCLUDED.custo_reais,
    temperatura_c = EXCLUDED.temperatura_c,
    status_sanitario = EXCLUDED.status_sanitario,
    causa = EXCLUDED.causa,
    grupo_alimentar = EXCLUDED.grupo_alimentar,
    houve_transporte = EXCLUDED.houve_transporte,
    qtd_cubas_gn = EXCLUDED.qtd_cubas_gn;

-- fato_termometria
CREATE TEMP TABLE stg_fato_termometria (LIKE analytics.fato_termometria INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_termometria (id_afericao, data, hora_afericao, id_filial, equipamento, cadeia_termica, houve_transporte, tempo_rota_min, temperatura_c, limite_referencia, afericao_valida, conforme) FROM 'E6/dados_gold/fato_termometria.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_termometria (id_afericao, data, hora_afericao, id_filial, equipamento, cadeia_termica, houve_transporte, tempo_rota_min, temperatura_c, limite_referencia, afericao_valida, conforme)
SELECT id_afericao, data, hora_afericao, id_filial, equipamento, cadeia_termica, houve_transporte, tempo_rota_min, temperatura_c, limite_referencia, afericao_valida, conforme FROM stg_fato_termometria
ON CONFLICT (id_afericao) DO UPDATE SET
    data = EXCLUDED.data,
    hora_afericao = EXCLUDED.hora_afericao,
    id_filial = EXCLUDED.id_filial,
    equipamento = EXCLUDED.equipamento,
    cadeia_termica = EXCLUDED.cadeia_termica,
    houve_transporte = EXCLUDED.houve_transporte,
    tempo_rota_min = EXCLUDED.tempo_rota_min,
    temperatura_c = EXCLUDED.temperatura_c,
    limite_referencia = EXCLUDED.limite_referencia,
    afericao_valida = EXCLUDED.afericao_valida,
    conforme = EXCLUDED.conforme;

-- fato_consumo
CREATE TEMP TABLE stg_fato_consumo (LIKE analytics.fato_consumo INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_consumo (id_consumo, data, id_filial, turno, id_receita, id_insumo, qtd_prevista_kg, qtd_real_kg, custo_unitario_kg, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, fc_ficha, fc_real, motivo_desvio) FROM 'E6/dados_gold/fato_consumo.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_consumo (id_consumo, data, id_filial, turno, id_receita, id_insumo, qtd_prevista_kg, qtd_real_kg, custo_unitario_kg, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, fc_ficha, fc_real, motivo_desvio)
SELECT id_consumo, data, id_filial, turno, id_receita, id_insumo, qtd_prevista_kg, qtd_real_kg, custo_unitario_kg, cmv_orcado_reais, cmv_realizado_reais, desvio_cmv_reais, fc_ficha, fc_real, motivo_desvio FROM stg_fato_consumo
ON CONFLICT (id_consumo) DO UPDATE SET
    data = EXCLUDED.data,
    id_filial = EXCLUDED.id_filial,
    turno = EXCLUDED.turno,
    id_receita = EXCLUDED.id_receita,
    id_insumo = EXCLUDED.id_insumo,
    qtd_prevista_kg = EXCLUDED.qtd_prevista_kg,
    qtd_real_kg = EXCLUDED.qtd_real_kg,
    custo_unitario_kg = EXCLUDED.custo_unitario_kg,
    cmv_orcado_reais = EXCLUDED.cmv_orcado_reais,
    cmv_realizado_reais = EXCLUDED.cmv_realizado_reais,
    desvio_cmv_reais = EXCLUDED.desvio_cmv_reais,
    fc_ficha = EXCLUDED.fc_ficha,
    fc_real = EXCLUDED.fc_real,
    motivo_desvio = EXCLUDED.motivo_desvio;

-- fato_proteinas
CREATE TEMP TABLE stg_fato_proteinas (LIKE analytics.fato_proteinas INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_proteinas (id_lote_processado, data, id_filial, categoria, item, fornecedor, lote, peso_bruto_kg, perda_degelo_kg, apara_kg, rejeito_kg, peso_limpo_kg, perda_total_kg, limite_perda_pct, status_perda, critico_descongelamento, lancamento_valido) FROM 'E6/dados_gold/fato_proteinas.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_proteinas (id_lote_processado, data, id_filial, categoria, item, fornecedor, lote, peso_bruto_kg, perda_degelo_kg, apara_kg, rejeito_kg, peso_limpo_kg, perda_total_kg, limite_perda_pct, status_perda, critico_descongelamento, lancamento_valido)
SELECT id_lote_processado, data, id_filial, categoria, item, fornecedor, lote, peso_bruto_kg, perda_degelo_kg, apara_kg, rejeito_kg, peso_limpo_kg, perda_total_kg, limite_perda_pct, status_perda, critico_descongelamento, lancamento_valido FROM stg_fato_proteinas
ON CONFLICT (id_lote_processado) DO UPDATE SET
    data = EXCLUDED.data,
    id_filial = EXCLUDED.id_filial,
    categoria = EXCLUDED.categoria,
    item = EXCLUDED.item,
    fornecedor = EXCLUDED.fornecedor,
    lote = EXCLUDED.lote,
    peso_bruto_kg = EXCLUDED.peso_bruto_kg,
    perda_degelo_kg = EXCLUDED.perda_degelo_kg,
    apara_kg = EXCLUDED.apara_kg,
    rejeito_kg = EXCLUDED.rejeito_kg,
    peso_limpo_kg = EXCLUDED.peso_limpo_kg,
    perda_total_kg = EXCLUDED.perda_total_kg,
    limite_perda_pct = EXCLUDED.limite_perda_pct,
    status_perda = EXCLUDED.status_perda,
    critico_descongelamento = EXCLUDED.critico_descongelamento,
    lancamento_valido = EXCLUDED.lancamento_valido;

-- fato_estoque
CREATE TEMP TABLE stg_fato_estoque (LIKE analytics.fato_estoque INCLUDING DEFAULTS) ON COMMIT DROP;
\copy stg_fato_estoque (id_lote, id_filial, categoria, item, embalagem, unidade, fornecedor, lote, data_recebimento, data_validade, dias_para_vencer, saldo, estoque_minimo, custo_unitario_reais, valor_reais, status_estoque, ordem_status, abaixo_do_minimo, pendente_cesic) FROM 'E6/dados_gold/fato_estoque.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
INSERT INTO analytics.fato_estoque (id_lote, id_filial, categoria, item, embalagem, unidade, fornecedor, lote, data_recebimento, data_validade, dias_para_vencer, saldo, estoque_minimo, custo_unitario_reais, valor_reais, status_estoque, ordem_status, abaixo_do_minimo, pendente_cesic)
SELECT id_lote, id_filial, categoria, item, embalagem, unidade, fornecedor, lote, data_recebimento, data_validade, dias_para_vencer, saldo, estoque_minimo, custo_unitario_reais, valor_reais, status_estoque, ordem_status, abaixo_do_minimo, pendente_cesic FROM stg_fato_estoque
ON CONFLICT (id_lote) DO UPDATE SET
    id_filial = EXCLUDED.id_filial,
    categoria = EXCLUDED.categoria,
    item = EXCLUDED.item,
    embalagem = EXCLUDED.embalagem,
    unidade = EXCLUDED.unidade,
    fornecedor = EXCLUDED.fornecedor,
    lote = EXCLUDED.lote,
    data_recebimento = EXCLUDED.data_recebimento,
    data_validade = EXCLUDED.data_validade,
    dias_para_vencer = EXCLUDED.dias_para_vencer,
    saldo = EXCLUDED.saldo,
    estoque_minimo = EXCLUDED.estoque_minimo,
    custo_unitario_reais = EXCLUDED.custo_unitario_reais,
    valor_reais = EXCLUDED.valor_reais,
    status_estoque = EXCLUDED.status_estoque,
    ordem_status = EXCLUDED.ordem_status,
    abaixo_do_minimo = EXCLUDED.abaixo_do_minimo,
    pendente_cesic = EXCLUDED.pendente_cesic;

COMMIT;

-- Conferência: linhas por tabela
SELECT 'dim_tempo' AS tabela, count(*) AS linhas FROM analytics.dim_tempo
UNION ALL SELECT 'dim_unidade', count(*) FROM analytics.dim_unidade
UNION ALL SELECT 'dim_turno', count(*) FROM analytics.dim_turno
UNION ALL SELECT 'dim_receita', count(*) FROM analytics.dim_receita
UNION ALL SELECT 'dim_insumo', count(*) FROM analytics.dim_insumo
UNION ALL SELECT 'fato_cardapio', count(*) FROM analytics.fato_cardapio
UNION ALL SELECT 'fato_desperdicio', count(*) FROM analytics.fato_desperdicio
UNION ALL SELECT 'fato_termometria', count(*) FROM analytics.fato_termometria
UNION ALL SELECT 'fato_consumo', count(*) FROM analytics.fato_consumo
UNION ALL SELECT 'fato_proteinas', count(*) FROM analytics.fato_proteinas
UNION ALL SELECT 'fato_estoque', count(*) FROM analytics.fato_estoque
ORDER BY tabela;
