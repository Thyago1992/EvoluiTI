-- ==============================================================================
-- E6 · Camada Gold (modelo estrela) para o BI Executivo · Prato Certo
-- Projeto Integrador APONTI · Desafio CESIC / GastroCore ERP · base de 6 meses
--
-- Como rodar (na raiz do repositório, DEPOIS da E3, no mesmo banco):
--     duckdb prato_certo.duckdb < E3/E3_consultas_prato_certo.sql
--     duckdb prato_certo.duckdb < E6/E6_gold.sql
-- Antes, crie a pasta dados_gold/. O script grava as 11 tabelas em dados_gold/*.csv.
--
-- Lê só as tabelas silver e a visão do grão da E3, que já estão limpas.
-- Não lê app_users, senhas nem PINs do schema.sql.
--
-- Modelo:
--   dimensões: dim_tempo, dim_unidade, dim_turno, dim_receita, dim_insumo
--   fatos:     fato_cardapio (dia × filial × turno, com o alvo),
--              fato_desperdicio (uma linha por pesagem),
--              fato_termometria (uma linha por aferição),
--              fato_consumo (insumo × dia × filial × turno: CMV e fator de correção),
--              fato_proteinas (um lote processado no açougue),
--              fato_estoque (foto do estoque por lote em 14/12/2026)
--
-- Os nomes para exibição (com acento) ficam nas dimensões. As chaves continuam
-- sem acento, iguais às da E3.
-- ==============================================================================


-- ------------------------------------------------------------------------------
-- 1. dim_tempo: calendário contínuo de 18/06 a 14/12/2026 (180 dias)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_dim_tempo AS
WITH dias AS (
    SELECT CAST(d AS DATE) AS data
    FROM generate_series((SELECT min(data) FROM vw_dia_filial_turno),
                         (SELECT max(data) FROM vw_dia_filial_turno), INTERVAL 1 DAY) AS g(d)
)
SELECT data,
       year(data)                                       AS ano,
       month(data)                                      AS mes_num,
       strftime(data, '%Y-%m')                          AS ano_mes,
       ['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'][month(data)] AS mes_abrev,
       ['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho','Agosto','Setembro',
        'Outubro','Novembro','Dezembro'][month(data)]   AS mes_nome,
       ['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'][month(data)]
           || '/' || right(CAST(year(data) AS VARCHAR), 2) AS mes_rotulo,
       quarter(data)                                    AS trimestre,
       weekofyear(data)                                 AS semana_iso,
       day(data)                                        AS dia_mes,
       isodow(data)                                     AS ordem_dia_semana,
       ['Segunda','Terça','Quarta','Quinta','Sexta','Sábado','Domingo'][isodow(data)] AS dia_semana,
       ['Seg','Ter','Qua','Qui','Sex','Sáb','Dom'][isodow(data)]                      AS dia_semana_abrev,
       CASE WHEN isodow(data) >= 6 THEN 'Fim de semana' ELSE 'Dia útil' END            AS tipo_dia
FROM dias
ORDER BY data;


-- ------------------------------------------------------------------------------
-- 2. dim_unidade: as 5 filiais (chave id_filial), com segmento e unidade do ERP
--    responsavel_tecnica fica fora: é dado de pessoa e não explica o alvo.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_dim_unidade AS
WITH nomes(id_filial, nome_unidade, nome_curto, regiao, tipo_operacao) AS (
    VALUES (1, 'Cozinha Central Recife Antigo',   'Recife',    'Metropolitana do Recife', 'Cozinha Central (Produção & Distribuição)'),
           (2, 'Cozinha Satélite Complexo Suape', 'Suape',     'Litoral Sul',             'Cozinha Satélite (Termofinalização)'),
           (3, 'Unidade Polo Caruaru',            'Caruaru',   'Agreste Central',         'Produção Local Mista'),
           (4, 'Unidade Vale Petrolina',          'Petrolina', 'Sertão do São Francisco', 'Produção Local Hospitalar/Corporativa'),
           (5, 'Refeitório Industrial Vitória',   'Vitória',   'Zona da Mata',            'Refeitório Satélite (Regeneração)')
)
SELECT f.id_filial,
       f.codigo_unidade,
       n.nome_unidade,
       n.nome_curto,
       f.cidade,
       n.regiao,
       upper(left(f.tipologia, 1)) || substr(f.tipologia, 2) AS segmento,
       n.tipo_operacao,
       f.codigo_erp_unidade                                  AS unidade_erp,
       CASE WHEN f.recebe_transporte_hotbox THEN 'Sim' ELSE 'Não' END AS recebe_hotbox,
       f.capacidade_refeicoes_dia,
       f.meta_cmv_percentual                                 AS meta_cmv_pct,
       f.preco_contrato_pax_reais                            AS preco_contrato_pax
FROM silver_filiais f
JOIN nomes n USING (id_filial)
ORDER BY f.id_filial;


-- ------------------------------------------------------------------------------
-- 3. dim_turno
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_dim_turno AS
SELECT * FROM (VALUES ('almoco', 'Almoço', 1),
                      ('jantar', 'Jantar', 2),
                      ('ceia',   'Ceia',   3)) AS t(turno, turno_nome, ordem_turno);


-- ------------------------------------------------------------------------------
-- 4. dim_receita: os pratos principais do cardápio
--    O desperdício pesa por prato principal (sobra e resto). As aparas do pré-preparo
--    não têm prato: entram na linha 0. Guarnição, salada e sobremesa têm só 2 opções
--    cada e ficam como colunas da fato_cardapio.
--    proteina_principal: classificação pelo nome do prato.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_dim_receita AS
WITH nomes(prato_origem, nome_receita, proteina_principal) AS (
    VALUES ('File de Tilapia ao Forno c/ Legumes',      'Filé de Tilápia ao Forno c/ Legumes',      'Peixe'),
           ('Iscas de Acem ao Molho Ferrugem',          'Iscas de Acém ao Molho Ferrugem',          'Bovina'),
           ('Estrogonofe de Frango c/ Arroz Integral',  'Estrogonofe de Frango c/ Arroz Integral',  'Aves'),
           ('Sopa Cremosa de Legumes c/ Frango',        'Sopa Cremosa de Legumes c/ Frango',        'Aves'),
           ('Lombo Suino Assado c/ Pure de Batata',     'Lombo Suíno Assado c/ Purê de Batata',     'Suína'),
           ('Escondidinho de Carne Moida c/ Macaxeira', 'Escondidinho de Carne Moída c/ Macaxeira', 'Bovina'),
           ('Bife Acebolado c/ Arroz e Feijao',         'Bife Acebolado c/ Arroz e Feijão',         'Bovina'),
           ('Peito de Frango Grelhado ao Molho Ervas',  'Peito de Frango Grelhado ao Molho Ervas',  'Aves'),
           ('Coxa e Sobrecoxa Assada c/ Macaxeira',     'Coxa e Sobrecoxa Assada c/ Macaxeira',     'Aves'),
           ('Caldo Verde c/ Carne Desfiada e Torradas', 'Caldo Verde c/ Carne Desfiada e Torradas', 'Bovina')
),
pratos AS (
    SELECT prato_principal AS prato_origem,
           count(*)                                        AS turnos_no_cardapio,
           mode(turno)                                     AS turno_mais_comum
    FROM vw_dia_filial_turno GROUP BY 1
)
SELECT 0 AS id_receita, 'Pre-preparo de Proteinas e Hortifruti' AS prato_origem,
       'Pré-preparo (sem prato)' AS nome_receita, 'Pré-preparo' AS categoria,
       'Não se aplica' AS proteina_principal, NULL::VARCHAR AS turno_mais_comum, 0 AS turnos_no_cardapio
UNION ALL
SELECT row_number() OVER (ORDER BY n.nome_receita) AS id_receita,
       p.prato_origem, n.nome_receita, 'Prato principal', n.proteina_principal,
       t.turno_nome, p.turnos_no_cardapio
FROM pratos p
JOIN nomes n USING (prato_origem)
JOIN gold_dim_turno t ON t.turno = p.turno_mais_comum
ORDER BY id_receita;


-- ------------------------------------------------------------------------------
-- 5. fato_cardapio: grão dia × filial × turno (2.160 linhas), com o alvo
--    Os valores em R$ e pax são somáveis. Percentuais e g/pax são calculados
--    nas medidas DAX, nunca somados.
--    sobra_limpa_kg e resto_ingesto_kg são os totais do turno (os mesmos da
--    fato_desperdicio). Ficam aqui de propósito: assim o g/pax responde a filtros
--    que só existem no turno (faixa de erro de pax, motivo do alvo).
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_cardapio AS
SELECT c.id_cardapio,
       v.data,
       v.id_filial,
       v.turno,
       r.id_receita,
       b.guarnicao,
       b.salada,
       b.sobremesa,
       v.pax_previsto,
       v.pax_servido,
       v.erro_pax,
       CASE WHEN v.erro_pax_pct < 2 THEN 'Menos de 2%' WHEN v.erro_pax_pct < 4 THEN '2% a 4%'
            WHEN v.erro_pax_pct < 6 THEN '4% a 6%' ELSE '6% ou mais' END AS faixa_erro_pax,
       CASE WHEN v.erro_pax_pct < 2 THEN 1 WHEN v.erro_pax_pct < 4 THEN 2
            WHEN v.erro_pax_pct < 6 THEN 3 ELSE 4 END              AS ordem_faixa_erro_pax,
       round(c.faturamento_previsto_reais, 2)   AS faturamento_previsto_reais,
       round(v.faturamento_real_reais, 2)       AS faturamento_real_reais,
       round(v.custo_total_realizado_reais, 2)  AS custo_total_realizado_reais,
       round(v.cmv_orcado_reais, 2)             AS cmv_orcado_reais,
       round(v.cmv_realizado_reais, 2)          AS cmv_realizado_reais,
       round(v.desvio_cmv_reais, 2)             AS desvio_cmv_reais,
       round(v.sobra_limpa_kg, 3)               AS sobra_limpa_kg,
       round(v.resto_ingesto_kg, 3)             AS resto_ingesto_kg,
       v.flag_resto_acima_35g,
       v.flag_cmv_acima_10pct,
       v.dia_nao_conforme,
       CASE WHEN v.flag_resto_acima_35g = 1 AND v.flag_cmv_acima_10pct = 1 THEN 'Resto e CMV'
            WHEN v.flag_resto_acima_35g = 1 THEN 'Só resto-ingesto'
            WHEN v.flag_cmv_acima_10pct = 1 THEN 'Só CMV'
            ELSE 'Conforme' END                 AS motivo_alvo,
       v.flag_risco_termico
FROM vw_dia_filial_turno v
JOIN silver_cardapio c   ON c.data = v.data AND c.id_filial = v.id_filial AND c.turno = v.turno
JOIN (SELECT DISTINCT id_cardapio, guarnicao, salada, sobremesa FROM bronze_cardapio) b ON b.id_cardapio = c.id_cardapio
JOIN gold_dim_receita r  ON r.prato_origem = v.prato_principal
ORDER BY v.data, v.id_filial, v.ordem_turno;


-- ------------------------------------------------------------------------------
-- 6. fato_desperdicio: uma linha por pesagem (4.860)
--    Sem coluna de pax: o pax se repete em todas as pesagens do turno e não pode
--    ser somado aqui. O g/pax usa o pax servido da fato_cardapio.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_desperdicio AS
SELECT d.id_registro,
       d.data,
       d.id_filial,
       d.turno,
       coalesce(r.id_receita, 0)                  AS id_receita,
       CASE d.tipo_descarte WHEN 'sobra_limpa'   THEN 'Sobra limpa'
                            WHEN 'resto_ingesto' THEN 'Resto-ingesto'
                            WHEN 'pre_preparo'   THEN 'Pré-preparo' END AS tipo_descarte,
       round(d.peso_kg, 3)                        AS peso_kg,
       round(d.custo_estimado_reais, 2)           AS custo_reais,
       d.temp_c                                   AS temperatura_c,
       CASE d.status_sanitario WHEN 'Conforme RDC 216'     THEN 'Conforme RDC 216'
                               WHEN 'Risco Termico (<60C)' THEN 'Risco térmico (< 60 °C)'
                               WHEN 'Descarte Obrigatorio' THEN 'Descarte obrigatório'
                               WHEN 'Apara Organica'       THEN 'Apara orgânica'
                               ELSE d.status_sanitario END AS status_sanitario,
       CASE d.causa_padronizada WHEN 'Superestimativa_Producao'    THEN 'Superestimativa de produção'
                                WHEN 'Superporcionamento_Noturno'  THEN 'Superporcionamento noturno'
                                WHEN 'Porcionamento_Excessivo'     THEN 'Porcionamento excessivo'
                                WHEN 'Descarte_Normal_Bandejas'    THEN 'Descarte normal de bandejas'
                                WHEN 'Atraso_Transporte_HotBox'    THEN 'Atraso no transporte (Hot Box)'
                                WHEN 'Limpeza_E_Descasque'         THEN 'Limpeza e descasque'
                                WHEN 'Pico_Rejeicao_Ou_Chuva'      THEN 'Pico de rejeição ou chuva'
                                ELSE d.causa_padronizada END AS causa,
       CASE d.grupo_alimentar WHEN 'Lixo Organico do Salao' THEN 'Lixo orgânico do salão'
                              WHEN 'Guarnicao' THEN 'Guarnição'
                              WHEN 'Suino'     THEN 'Suíno'
                              ELSE d.grupo_alimentar END AS grupo_alimentar,
       CASE WHEN d.houve_transporte THEN 'Sim' ELSE 'Não' END AS houve_transporte,
       d.qtd_cubas_gn
FROM silver_desperdicio d
LEFT JOIN gold_dim_receita r ON r.prato_origem = d.nome_prato
ORDER BY d.id_registro;


-- ------------------------------------------------------------------------------
-- 7. fato_termometria: uma linha por aferição (4.140)
--    O turno não entra: na origem todas as aferições vêm como almoço.
--    afericao_valida = 0 nas 5 temperaturas impossíveis, que ficam fora do índice.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_termometria AS
SELECT t.id_afericao,
       t.data,
       h.hora_afericao,
       t.id_filial,
       CASE t.equipamento WHEN 'Caldeirao / Coccao Central'            THEN 'Caldeirão / Cocção Central'
                          WHEN 'Balcao Termico / Banho-Maria'          THEN 'Balcão Térmico / Banho-Maria'
                          WHEN 'Camara Fria 01 (Proteinas)'            THEN 'Câmara Fria 01 (Proteínas)'
                          WHEN 'Camara Fria 02 (Hortifruti & Lacteos)' THEN 'Câmara Fria 02 (Hortifrúti & Lácteos)'
                          WHEN 'Expedicao Hot Box Transportada'        THEN 'Expedição Hot Box'
                          ELSE t.equipamento END AS equipamento,
       CASE t.cadeia_termica WHEN 'quente' THEN 'Quente' ELSE 'Frio' END AS cadeia_termica,
       CASE WHEN t.houve_transporte THEN 'Sim' ELSE 'Não' END            AS houve_transporte,
       CASE WHEN t.tempo_rota_min < 0 THEN NULL ELSE t.tempo_rota_min END AS tempo_rota_min,  -- negativo = não medido [#18]
       t.temperatura_c,
       replace(replace(t.limite_referencia, ' C', ' °C'), '.0', '')       AS limite_referencia,
       CASE WHEN t.temperatura_c IS NULL THEN 0 ELSE 1 END                AS afericao_valida,
       CASE WHEN t.temperatura_c IS NOT NULL AND t.conforme_rdc216 THEN 1 ELSE 0 END AS conforme
FROM silver_termometria t
JOIN (SELECT DISTINCT id_afericao, hora_afericao FROM bronze_termometria) h USING (id_afericao)
ORDER BY t.id_afericao;


-- ------------------------------------------------------------------------------
-- 7b. dim_insumo: os 12 insumos do CMV, com as duas Curvas ABC da base inteira
--     classe_abc_cmv: a que veio na origem (peso no CMV realizado).
--     classe_abc_desvio: calculada na E3 (peso no desvio em R$; A até 80%, B até 95%).
--     As classes são fixas; a medida "Classe ABC (filtro atual)" recalcula no painel.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_dim_insumo AS
WITH nomes(nome_origem, nome_insumo) AS (
    VALUES ('Acem Bovino em Cubos',        'Acém Bovino em Cubos'),
           ('Coxa e Sobrecoxa Desossada',  'Coxa e Sobrecoxa Desossada'),
           ('Peito de Frango Sem Osso',    'Peito de Frango Sem Osso'),
           ('Alcatra Fatiada p/ Bife',     'Alcatra Fatiada p/ Bife'),
           ('File de Tilapia Fresco',      'Filé de Tilápia Fresco'),
           ('Lombo Suino Fatiado',         'Lombo Suíno Fatiado'),
           ('Batata Inglesa Lisa',         'Batata Inglesa Lisa'),
           ('Feijao Carioca Selecionado',  'Feijão Carioca Selecionado'),
           ('Mandioca Manteiga Macaxeira', 'Mandioca Manteiga Macaxeira'),
           ('Abobora Jacarezinho',         'Abóbora Jacarezinho'),
           ('Arroz Parboilizado Tipo 1',   'Arroz Parboilizado Tipo 1'),
           ('Tomate Longa Vida',           'Tomate Longa Vida')
),
cat AS (SELECT DISTINCT nome_insumo AS nome_origem, categoria_insumo, grupo_insumo, classificacao_abc FROM silver_cmv)
SELECT q.rank                                  AS id_insumo,
       q.nome_insumo                           AS nome_origem,
       n.nome_insumo,
       CASE c.categoria_insumo WHEN 'Proteina Bovina' THEN 'Proteína bovina'
                               WHEN 'Proteina Ave'    THEN 'Proteína de aves'
                               WHEN 'Proteina Suina'  THEN 'Proteína suína'
                               WHEN 'Proteina Peixe'  THEN 'Proteína de peixe'
                               WHEN 'Hortifruti'      THEN 'Hortifrúti'
                               WHEN 'Graos e Cereais' THEN 'Grãos e cereais'
                               ELSE c.categoria_insumo END AS categoria,
       CASE c.grupo_insumo WHEN 'Proteinas' THEN 'Proteínas' WHEN 'Hortifruti' THEN 'Hortifrúti'
                           WHEN 'Graos e Cereais' THEN 'Grãos e cereais' ELSE c.grupo_insumo END AS grupo,
       replace(c.classificacao_abc, 'Curva ', '') AS classe_abc_cmv,
       q.classe_abc_desvio,
       q.rank                                  AS ranking_desvio
FROM q_ranking_insumos q
JOIN cat c   ON c.nome_origem = q.nome_insumo
JOIN nomes n ON n.nome_origem = q.nome_insumo
ORDER BY id_insumo;


-- ------------------------------------------------------------------------------
-- 7c. fato_consumo: CMV orçado × realizado por insumo, dia, filial e turno (8.640)
--     id_receita vem do cardápio do mesmo turno: mostra os insumos de cada prato.
--     Os totais em R$ são os mesmos da fato_cardapio (o SQL confere).
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_consumo AS
SELECT m.id_consumo,
       m.data,
       m.id_filial,
       m.turno,
       c.id_receita,
       i.id_insumo,
       m.qtd_prevista_kg,
       m.qtd_real_kg,
       round(m.custo_unitario_kg, 4)                          AS custo_unitario_kg,
       round(m.cmv_orcado_reais, 2)                           AS cmv_orcado_reais,
       round(m.cmv_realizado_reais, 2)                        AS cmv_realizado_reais,
       round(m.desvio_cmv_reais, 2)                           AS desvio_cmv_reais,
       m.fator_correcao_teorico                               AS fc_ficha,
       m.fator_correcao_real                                  AS fc_real,
       CASE m.motivo_desvio
            WHEN 'Porcionamento ou perda termica moderada no turno'         THEN 'Porcionamento ou perda térmica no turno'
            WHEN 'Variacao dentro da margem de tolerancia operacional'      THEN 'Variação dentro da tolerância'
            WHEN 'Descasque irregular e perda acima do FC teorico'          THEN 'Descasque irregular (FC acima da ficha)'
            WHEN 'Lote com teor de gordura/exsudato acima da ficha tecnica' THEN 'Lote com gordura ou exsudato acima da ficha'
            ELSE m.motivo_desvio END                          AS motivo_desvio
FROM silver_cmv m
JOIN gold_dim_insumo i     ON i.nome_origem = m.nome_insumo
JOIN gold_fato_cardapio c  ON c.data = m.data AND c.id_filial = m.id_filial AND c.turno = m.turno
ORDER BY m.id_consumo;


-- ------------------------------------------------------------------------------
-- 7d. fato_proteinas: um lote processado no açougue (436)
--     lancamento_valido = 0 nos 4 lotes com peso limpo maior que o bruto (FC < 1,
--     regra da CESIC): ficam fora das médias.
--     CRITICO_DESCONGELAMENTO conta como acima do limite (CESIC) e fica marcado à parte.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_proteinas AS
WITH nomes(nome_origem, item) AS (
    VALUES ('Alcatra Bovina Resfriada', 'Alcatra Bovina Resfriada'),
           ('File de Frango Congelado', 'Filé de Frango Congelado'),
           ('Bisteca Suina Congelada',  'Bisteca Suína Congelada'),
           ('Calabresa Defumada',       'Calabresa Defumada'),
           ('Costela Suina Congelada',  'Costela Suína Congelada'),
           ('File de Peixe Congelado',  'Filé de Peixe Congelado'),
           ('Acem Bovino Congelado',    'Acém Bovino Congelado'),
           ('Coxao Mole Resfriado',     'Coxão Mole Resfriado'),
           ('Costela Bovina Serrada',   'Costela Bovina Serrada'),
           ('Coxa com Sobrecoxa',       'Coxa com Sobrecoxa'),
           ('Figado Bovino Resfriado',  'Fígado Bovino Resfriado')
)
SELECT row_number() OVER (ORDER BY p.data, p.id_filial, p.lote, p.nome_proteina) AS id_lote_processado,
       p.data,
       p.id_filial,
       CASE p.categoria WHEN 'bovino' THEN 'Bovino' WHEN 'suino' THEN 'Suíno' WHEN 'aves' THEN 'Aves'
                        WHEN 'peixe' THEN 'Peixe' WHEN 'embutidos' THEN 'Embutidos' WHEN 'miudos' THEN 'Miúdos' END AS categoria,
       coalesce(n.item, p.nome_proteina)        AS item,
       coalesce(replace(replace(replace(replace(p.fornecedor, 'Avicola', 'Avícola'), 'Sao Francisco', 'São Francisco'),
                'Frigorifico', 'Frigorífico'), 'Sertao', 'Sertão'), 'Não informado') AS fornecedor,
       p.lote,
       p.peso_bruto_kg,
       round(p.perda_degelo_kg, 3)              AS perda_degelo_kg,
       p.apara_kg,
       p.rejeito_kg,
       p.peso_limpo_kg,
       p.perda_total_kg,
       p.limite_perda_pct,
       CASE WHEN p.status_perda = 'dentro_da_meta' THEN 'Dentro da meta' ELSE 'Acima do limite' END AS status_perda,
       CASE WHEN p.critico_descongelamento THEN 1 ELSE 0 END AS critico_descongelamento,
       CASE WHEN p.lancamento_invalido THEN 0 ELSE 1 END     AS lancamento_valido
FROM silver_proteinas p
LEFT JOIN nomes n ON n.nome_origem = p.nome_proteina
ORDER BY id_lote_processado;


-- ------------------------------------------------------------------------------
-- 7e. fato_estoque: foto do estoque por lote na data de referência (14/12/2026)
--     Não liga com dim_tempo: é uma posição, não um movimento do período.
--     Correções iguais às da planilha tratada: unidade pela embalagem, saldo negativo
--     = valor do lote ÷ custo unitário, galão de azeite convertido para litros (× 5).
--     Pendências da CESIC ficam marcadas e não são corrigidas:
--       validade anterior ao recebimento (2 lotes) e frasco de azeite com números de galão (1 lote).
--     status_estoque é o da origem; abaixo_do_minimo segue a regra do dicionário
--     (saldo igual ou menor que o mínimo).
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_fato_estoque AS
WITH e AS (
    SELECT *,
           CASE WHEN capacidade_embalagem_desc LIKE '%Galao%' THEN 'l'
                WHEN regexp_matches(capacidade_embalagem_desc, 'Frasco|Pote|Sache|Pacote 250g') THEN 'un'
                ELSE 'kg' END                                          AS unidade,
           nome_item = 'Azeite Composto' AND capacidade_embalagem_desc LIKE '%Galao%' AS galao
    FROM bronze_estoque
), s AS (
    SELECT *,
           CASE WHEN saldo_lote < 0 THEN valor_total_lote_reais / custo_unitario_reais ELSE saldo_lote END AS saldo_corrigido
    FROM e
)
SELECT s.id_lote,
       s.id_filial,
       CASE s.categoria_item WHEN 'PROTEINAS' THEN 'Proteínas' WHEN 'SECOS' THEN 'Secos' ELSE s.categoria_item END AS categoria,
       CASE s.nome_item WHEN 'Acem Bovino Congelado'    THEN 'Acém Bovino Congelado'
                        WHEN 'Acucar Cristal 1kg'       THEN 'Açúcar Cristal 1kg'
                        WHEN 'Cafe Tradicional 250g'    THEN 'Café Tradicional 250g'
                        WHEN 'Carne Moida Congelada'    THEN 'Carne Moída Congelada'
                        WHEN 'Feijao Carioca'           THEN 'Feijão Carioca'
                        WHEN 'File de Frango Congelado' THEN 'Filé de Frango Congelado'
                        ELSE s.nome_item END                           AS item,
       replace(replace(replace(s.capacidade_embalagem_desc, 'Galao', 'Galão'), 'Peca Vacuo', 'Peça a vácuo'),
               'Sache', 'Sachê')                                       AS embalagem,
       s.unidade,
       replace(replace(replace(s.fornecedor, 'Atacadao', 'Atacadão'), 'Frigorifico', 'Frigorífico'), 'Sertao', 'Sertão') AS fornecedor,
       s.lote,
       s.data_recebimento,
       s.data_validade,
       s.dias_para_vencer,
       round(CASE WHEN s.galao THEN s.saldo_corrigido * 5 ELSE s.saldo_corrigido END, 2) AS saldo,
       round(CASE WHEN s.galao THEN s.estoque_minimo * 5 ELSE s.estoque_minimo END, 2)  AS estoque_minimo,
       round(CASE WHEN s.galao THEN s.custo_unitario_reais / 5 ELSE s.custo_unitario_reais END, 4) AS custo_unitario_reais,
       round(s.valor_total_lote_reais, 2)                              AS valor_reais,
       CASE s.status_estoque WHEN 'normal' THEN 'Normal' WHEN 'baixo' THEN 'Baixo'
                             WHEN 'vencendo' THEN 'Vencendo' WHEN 'vencido' THEN 'Vencido' END AS status_estoque,
       CASE s.status_estoque WHEN 'vencido' THEN 1 WHEN 'vencendo' THEN 2 WHEN 'baixo' THEN 3 ELSE 4 END AS ordem_status,
       CASE WHEN s.saldo_corrigido <= s.estoque_minimo THEN 1 ELSE 0 END AS abaixo_do_minimo,
       CASE WHEN s.data_validade < s.data_recebimento
                 OR (s.nome_item = 'Azeite Composto' AND s.capacidade_embalagem_desc LIKE '%Frasco%') THEN 1 ELSE 0 END AS pendente_cesic
FROM s
ORDER BY s.id_lote;


-- ------------------------------------------------------------------------------
-- 8. Conferência da Gold: os números têm de repetir os da E3 (q_conferencia)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE TABLE gold_conferencia AS
SELECT 'linhas fato_cardapio' AS indicador, count(*)::DOUBLE AS gold,
       (SELECT valor FROM q_conferencia WHERE indicador = 'linhas_dia_filial_turno') AS e3 FROM gold_fato_cardapio
UNION ALL SELECT 'turnos não conformes', sum(dia_nao_conforme),
       (SELECT valor FROM q_conferencia WHERE indicador = 'dias_nao_conformes') FROM gold_fato_cardapio
UNION ALL SELECT 'resto-ingesto g/pax', round(1000.0 * sum(resto_ingesto_kg) / sum(pax_servido), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'resto_ingesto_g_pax_global') FROM gold_fato_cardapio
UNION ALL SELECT 'desperdício total kg', round(sum(peso_kg), 1),
       (SELECT valor FROM q_conferencia WHERE indicador = 'desperdicio_total_kg') FROM gold_fato_desperdicio
UNION ALL SELECT 'custo do desperdício R$', round(sum(custo_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'custo_desperdicio_reais_total') FROM gold_fato_desperdicio
UNION ALL SELECT 'CMV orçado R$', round(sum(cmv_orcado_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'cmv_teorico_reais_total') FROM gold_fato_cardapio
UNION ALL SELECT 'CMV realizado R$', round(sum(cmv_realizado_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'cmv_real_reais_total') FROM gold_fato_cardapio
UNION ALL SELECT 'desvio de CMV %', round(100.0 * sum(desvio_cmv_reais) / sum(cmv_orcado_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'desvio_cmv_pct_global') FROM gold_fato_cardapio
UNION ALL SELECT 'faturamento real R$', round(sum(faturamento_real_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'faturamento_real_total') FROM gold_fato_cardapio
UNION ALL SELECT 'CMV % do faturamento', round(100.0 * sum(custo_total_realizado_reais) / sum(faturamento_real_reais), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'cmv_pct_faturamento_global') FROM gold_fato_cardapio
UNION ALL SELECT 'conformidade térmica %', round(100.0 * sum(conforme) / sum(afericao_valida), 2),
       (SELECT valor FROM q_conferencia WHERE indicador = 'ic_termico_pct') FROM gold_fato_termometria;

INSERT INTO gold_conferencia
SELECT 'sobra limpa kg (cardápio = pesagens)', (SELECT round(sum(sobra_limpa_kg), 1) FROM gold_fato_cardapio),
       (SELECT round(sum(peso_kg), 1) FROM gold_fato_desperdicio WHERE tipo_descarte = 'Sobra limpa')
UNION ALL
SELECT 'resto-ingesto kg (cardápio = pesagens)', (SELECT round(sum(resto_ingesto_kg), 1) FROM gold_fato_cardapio),
       (SELECT round(sum(peso_kg), 1) FROM gold_fato_desperdicio WHERE tipo_descarte = 'Resto-ingesto');

INSERT INTO gold_conferencia
SELECT 'CMV realizado R$ (consumo = cardápio)', (SELECT round(sum(cmv_realizado_reais), 2) FROM gold_fato_consumo),
       (SELECT round(sum(cmv_realizado_reais), 2) FROM gold_fato_cardapio)
UNION ALL
SELECT 'linhas fato_consumo', (SELECT count(*) FROM gold_fato_consumo), (SELECT count(*) FROM silver_cmv)
UNION ALL
SELECT 'lotes válidos do açougue', (SELECT sum(lancamento_valido) FROM gold_fato_proteinas),
       (SELECT count(*) FROM silver_proteinas WHERE NOT lancamento_invalido)
UNION ALL
SELECT 'valor do estoque R$', (SELECT round(sum(valor_reais), 2) FROM gold_fato_estoque),
       (SELECT round(sum(valor_reais), 2) FROM q_estoque_status);

SELECT indicador, gold, e3, CASE WHEN abs(gold - e3) <= 0.011 THEN 'ok' ELSE 'DIVERGENTE' END AS status
FROM gold_conferencia;


-- ------------------------------------------------------------------------------
-- 9. Exportação para o Power BI (UTF-8, vírgula, ponto decimal, datas AAAA-MM-DD)
-- ------------------------------------------------------------------------------
COPY gold_dim_tempo        TO 'dados_gold/dim_tempo.csv'        (HEADER, DELIMITER ',');
COPY gold_dim_unidade      TO 'dados_gold/dim_unidade.csv'      (HEADER, DELIMITER ',');
COPY gold_dim_turno        TO 'dados_gold/dim_turno.csv'        (HEADER, DELIMITER ',');
COPY gold_dim_receita      TO 'dados_gold/dim_receita.csv'      (HEADER, DELIMITER ',');
COPY gold_fato_cardapio    TO 'dados_gold/fato_cardapio.csv'    (HEADER, DELIMITER ',');
COPY gold_fato_desperdicio TO 'dados_gold/fato_desperdicio.csv' (HEADER, DELIMITER ',');
COPY gold_fato_termometria TO 'dados_gold/fato_termometria.csv' (HEADER, DELIMITER ',');
COPY gold_dim_insumo       TO 'dados_gold/dim_insumo.csv'       (HEADER, DELIMITER ',');
COPY gold_fato_consumo     TO 'dados_gold/fato_consumo.csv'     (HEADER, DELIMITER ',');
COPY gold_fato_proteinas   TO 'dados_gold/fato_proteinas.csv'   (HEADER, DELIMITER ',');
COPY gold_fato_estoque     TO 'dados_gold/fato_estoque.csv'     (HEADER, DELIMITER ',');
