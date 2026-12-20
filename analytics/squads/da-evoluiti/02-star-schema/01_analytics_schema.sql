-- ==============================================================================
-- Sprint 2 · Star Schema no PostgreSQL (schema analytics) · Prato Certo · Equipe EvoluiTI
-- 5 dimensões e 6 fatos, as mesmas da camada Gold da E6 (E6/E6_gold.sql).
-- Idempotente: pode rodar quantas vezes quiser (CREATE ... IF NOT EXISTS).
--
-- Uso (na raiz do repositório):
--     psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/01_analytics_schema.sql
--     psql -d prato_certo -f analytics/squads/da-evoluiti/02-star-schema/02_carga_gold.sql
-- Testado no PostgreSQL 16.
-- ==============================================================================

CREATE SCHEMA IF NOT EXISTS analytics;

-- dim_tempo: uma linha por um dia do período (18/06 a 14/12/2026)
CREATE TABLE IF NOT EXISTS analytics.dim_tempo (
    data                           date NOT NULL,
    ano                            integer NOT NULL,
    mes_num                        integer NOT NULL,
    ano_mes                        text NOT NULL,
    mes_abrev                      text NOT NULL,
    mes_nome                       text NOT NULL,
    mes_rotulo                     text NOT NULL,
    trimestre                      integer NOT NULL,
    semana_iso                     integer NOT NULL,
    dia_mes                        integer NOT NULL,
    ordem_dia_semana               integer NOT NULL,
    dia_semana                     text NOT NULL,
    dia_semana_abrev               text NOT NULL,
    tipo_dia                       text NOT NULL,
    CONSTRAINT pk_dim_tempo PRIMARY KEY (data)
);

-- dim_unidade: uma linha por filial, com segmento, unidade ERP, Hot Box e meta de CMV
CREATE TABLE IF NOT EXISTS analytics.dim_unidade (
    id_filial                      integer NOT NULL,
    codigo_unidade                 text NOT NULL,
    nome_unidade                   text NOT NULL,
    nome_curto                     text NOT NULL,
    cidade                         text NOT NULL,
    regiao                         text NOT NULL,
    segmento                       text NOT NULL,
    tipo_operacao                  text NOT NULL,
    unidade_erp                    text NOT NULL,
    recebe_hotbox                  text NOT NULL,
    capacidade_refeicoes_dia       integer NOT NULL,
    meta_cmv_pct                   numeric(14,4) NOT NULL,
    preco_contrato_pax             numeric(14,4) NOT NULL,
    CONSTRAINT pk_dim_unidade PRIMARY KEY (id_filial)
);

-- dim_turno: uma linha por turno (almoço, jantar, ceia)
CREATE TABLE IF NOT EXISTS analytics.dim_turno (
    turno                          text NOT NULL,
    turno_nome                     text NOT NULL,
    ordem_turno                    integer NOT NULL,
    CONSTRAINT pk_dim_turno PRIMARY KEY (turno)
);

-- dim_receita: uma linha por prato principal (id 0 = pré-preparo)
CREATE TABLE IF NOT EXISTS analytics.dim_receita (
    id_receita                     integer NOT NULL,
    prato_origem                   text NOT NULL,
    nome_receita                   text NOT NULL,
    categoria                      text NOT NULL,
    proteina_principal             text NOT NULL,
    turno_mais_comum               text,
    turnos_no_cardapio             integer NOT NULL,
    CONSTRAINT pk_dim_receita PRIMARY KEY (id_receita)
);

-- dim_insumo: uma linha por insumo do CMV, com as Curvas ABC
CREATE TABLE IF NOT EXISTS analytics.dim_insumo (
    id_insumo                      integer NOT NULL,
    nome_origem                    text NOT NULL,
    nome_insumo                    text NOT NULL,
    categoria                      text NOT NULL,
    grupo                          text NOT NULL,
    classe_abc_cmv                 text NOT NULL,
    classe_abc_desvio              text NOT NULL,
    ranking_desvio                 integer NOT NULL,
    CONSTRAINT pk_dim_insumo PRIMARY KEY (id_insumo)
);

-- fato_cardapio: uma linha por dia × filial × turno, com o alvo dia_nao_conforme
CREATE TABLE IF NOT EXISTS analytics.fato_cardapio (
    id_cardapio                    integer NOT NULL,
    data                           date NOT NULL,
    id_filial                      integer NOT NULL,
    turno                          text NOT NULL,
    id_receita                     integer NOT NULL,
    guarnicao                      text NOT NULL,
    salada                         text NOT NULL,
    sobremesa                      text NOT NULL,
    pax_previsto                   integer NOT NULL,
    pax_servido                    integer NOT NULL,
    erro_pax                       integer NOT NULL,
    faixa_erro_pax                 text NOT NULL,
    ordem_faixa_erro_pax           integer NOT NULL,
    faturamento_previsto_reais     numeric(14,4) NOT NULL,
    faturamento_real_reais         numeric(14,4) NOT NULL,
    custo_total_realizado_reais    numeric(14,4) NOT NULL,
    cmv_orcado_reais               numeric(14,4) NOT NULL,
    cmv_realizado_reais            numeric(14,4) NOT NULL,
    desvio_cmv_reais               numeric(14,4) NOT NULL,
    sobra_limpa_kg                 numeric(14,4) NOT NULL,
    resto_ingesto_kg               numeric(14,4) NOT NULL,
    flag_resto_acima_35g           integer NOT NULL,
    flag_cmv_acima_10pct           integer NOT NULL,
    dia_nao_conforme               integer NOT NULL,
    motivo_alvo                    text NOT NULL,
    flag_risco_termico             integer NOT NULL,
    CONSTRAINT pk_fato_cardapio PRIMARY KEY (id_cardapio),
    CONSTRAINT fk_fato_cardapio_data FOREIGN KEY (data) REFERENCES analytics.dim_tempo(data),
    CONSTRAINT fk_fato_cardapio_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial),
    CONSTRAINT fk_fato_cardapio_turno FOREIGN KEY (turno) REFERENCES analytics.dim_turno(turno),
    CONSTRAINT fk_fato_cardapio_receita FOREIGN KEY (id_receita) REFERENCES analytics.dim_receita(id_receita)
);

CREATE INDEX IF NOT EXISTS ix_fato_cardapio_data ON analytics.fato_cardapio (data);
CREATE INDEX IF NOT EXISTS ix_fato_cardapio_id_filial ON analytics.fato_cardapio (id_filial);

-- fato_desperdicio: uma linha por pesagem da balança
CREATE TABLE IF NOT EXISTS analytics.fato_desperdicio (
    id_registro                    integer NOT NULL,
    data                           date NOT NULL,
    id_filial                      integer NOT NULL,
    turno                          text NOT NULL,
    id_receita                     integer NOT NULL,
    tipo_descarte                  text NOT NULL,
    peso_kg                        numeric(14,4) NOT NULL,
    custo_reais                    numeric(14,4) NOT NULL,
    temperatura_c                  numeric(14,4),
    status_sanitario               text NOT NULL,
    causa                          text NOT NULL,
    grupo_alimentar                text NOT NULL,
    houve_transporte               text NOT NULL,
    qtd_cubas_gn                   integer NOT NULL,
    CONSTRAINT pk_fato_desperdicio PRIMARY KEY (id_registro),
    CONSTRAINT fk_fato_desperdicio_data FOREIGN KEY (data) REFERENCES analytics.dim_tempo(data),
    CONSTRAINT fk_fato_desperdicio_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial),
    CONSTRAINT fk_fato_desperdicio_turno FOREIGN KEY (turno) REFERENCES analytics.dim_turno(turno),
    CONSTRAINT fk_fato_desperdicio_receita FOREIGN KEY (id_receita) REFERENCES analytics.dim_receita(id_receita)
);

CREATE INDEX IF NOT EXISTS ix_fato_desperdicio_data ON analytics.fato_desperdicio (data);
CREATE INDEX IF NOT EXISTS ix_fato_desperdicio_id_filial ON analytics.fato_desperdicio (id_filial);

-- fato_termometria: uma linha por aferição de temperatura
CREATE TABLE IF NOT EXISTS analytics.fato_termometria (
    id_afericao                    integer NOT NULL,
    data                           date NOT NULL,
    hora_afericao                  time NOT NULL,
    id_filial                      integer NOT NULL,
    equipamento                    text NOT NULL,
    cadeia_termica                 text NOT NULL,
    houve_transporte               text NOT NULL,
    tempo_rota_min                 numeric(14,4),
    temperatura_c                  numeric(14,4),
    limite_referencia              text NOT NULL,
    afericao_valida                integer NOT NULL,
    conforme                       integer NOT NULL,
    CONSTRAINT pk_fato_termometria PRIMARY KEY (id_afericao),
    CONSTRAINT fk_fato_termometria_data FOREIGN KEY (data) REFERENCES analytics.dim_tempo(data),
    CONSTRAINT fk_fato_termometria_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial)
);

CREATE INDEX IF NOT EXISTS ix_fato_termometria_data ON analytics.fato_termometria (data);
CREATE INDEX IF NOT EXISTS ix_fato_termometria_id_filial ON analytics.fato_termometria (id_filial);

-- fato_consumo: uma linha por insumo × dia × filial × turno (CMV orçado × realizado)
CREATE TABLE IF NOT EXISTS analytics.fato_consumo (
    id_consumo                     integer NOT NULL,
    data                           date NOT NULL,
    id_filial                      integer NOT NULL,
    turno                          text NOT NULL,
    id_receita                     integer NOT NULL,
    id_insumo                      integer NOT NULL,
    qtd_prevista_kg                numeric(14,4) NOT NULL,
    qtd_real_kg                    numeric(14,4) NOT NULL,
    custo_unitario_kg              numeric(14,4) NOT NULL,
    cmv_orcado_reais               numeric(14,4) NOT NULL,
    cmv_realizado_reais            numeric(14,4) NOT NULL,
    desvio_cmv_reais               numeric(14,4) NOT NULL,
    fc_ficha                       numeric(14,4) NOT NULL,
    fc_real                        numeric(14,4) NOT NULL,
    motivo_desvio                  text NOT NULL,
    CONSTRAINT pk_fato_consumo PRIMARY KEY (id_consumo),
    CONSTRAINT fk_fato_consumo_data FOREIGN KEY (data) REFERENCES analytics.dim_tempo(data),
    CONSTRAINT fk_fato_consumo_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial),
    CONSTRAINT fk_fato_consumo_turno FOREIGN KEY (turno) REFERENCES analytics.dim_turno(turno),
    CONSTRAINT fk_fato_consumo_receita FOREIGN KEY (id_receita) REFERENCES analytics.dim_receita(id_receita),
    CONSTRAINT fk_fato_consumo_insumo FOREIGN KEY (id_insumo) REFERENCES analytics.dim_insumo(id_insumo)
);

CREATE INDEX IF NOT EXISTS ix_fato_consumo_data ON analytics.fato_consumo (data);
CREATE INDEX IF NOT EXISTS ix_fato_consumo_id_filial ON analytics.fato_consumo (id_filial);

-- fato_proteinas: uma linha por lote processado no açougue
CREATE TABLE IF NOT EXISTS analytics.fato_proteinas (
    id_lote_processado             integer NOT NULL,
    data                           date NOT NULL,
    id_filial                      integer NOT NULL,
    categoria                      text NOT NULL,
    item                           text NOT NULL,
    fornecedor                     text NOT NULL,
    lote                           text,
    peso_bruto_kg                  numeric(14,4) NOT NULL,
    perda_degelo_kg                numeric(14,4) NOT NULL,
    apara_kg                       numeric(14,4) NOT NULL,
    rejeito_kg                     numeric(14,4) NOT NULL,
    peso_limpo_kg                  numeric(14,4) NOT NULL,
    perda_total_kg                 numeric(14,4) NOT NULL,
    limite_perda_pct               numeric(14,4) NOT NULL,
    status_perda                   text NOT NULL,
    critico_descongelamento        integer NOT NULL,
    lancamento_valido              integer NOT NULL,
    CONSTRAINT pk_fato_proteinas PRIMARY KEY (id_lote_processado),
    CONSTRAINT fk_fato_proteinas_data FOREIGN KEY (data) REFERENCES analytics.dim_tempo(data),
    CONSTRAINT fk_fato_proteinas_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial)
);

CREATE INDEX IF NOT EXISTS ix_fato_proteinas_data ON analytics.fato_proteinas (data);
CREATE INDEX IF NOT EXISTS ix_fato_proteinas_id_filial ON analytics.fato_proteinas (id_filial);

-- fato_estoque: uma linha por lote em estoque na foto de 14/12/2026
CREATE TABLE IF NOT EXISTS analytics.fato_estoque (
    id_lote                        text NOT NULL,
    id_filial                      integer NOT NULL,
    categoria                      text NOT NULL,
    item                           text NOT NULL,
    embalagem                      text NOT NULL,
    unidade                        text NOT NULL,
    fornecedor                     text NOT NULL,
    lote                           text NOT NULL,
    data_recebimento               date NOT NULL,
    data_validade                  date NOT NULL,
    dias_para_vencer               integer NOT NULL,
    saldo                          numeric(14,4) NOT NULL,
    estoque_minimo                 numeric(14,4) NOT NULL,
    custo_unitario_reais           numeric(14,4) NOT NULL,
    valor_reais                    numeric(14,4) NOT NULL,
    status_estoque                 text NOT NULL,
    ordem_status                   integer NOT NULL,
    abaixo_do_minimo               integer NOT NULL,
    pendente_cesic                 integer NOT NULL,
    CONSTRAINT pk_fato_estoque PRIMARY KEY (id_lote),
    CONSTRAINT fk_fato_estoque_filial FOREIGN KEY (id_filial) REFERENCES analytics.dim_unidade(id_filial)
);

CREATE INDEX IF NOT EXISTS ix_fato_estoque_id_filial ON analytics.fato_estoque (id_filial);

