"""
Sprint 1 · DA · 01-quality — Perfil e análise exploratória dos 5 CSVs do GastroCore.

Como rodar (a partir da raiz do repositório):
    pip install pandas matplotlib
    python analytics/squads/da-evoluiti/01-quality/eda_01_quality.py

Lê os CSVs de docs/ e grava, ao lado deste script:
    outputs/  tabelas de perfil e de achados (CSV)
    figs/     gráficos usados no README.md

O script só lê os dados de docs/; não altera nenhum arquivo de origem.
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import pandas as pd  # noqa: E402

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[3]
DADOS = RAIZ / "docs"
OUT = AQUI / "outputs"
FIGS = AQUI / "figs"
OUT.mkdir(exist_ok=True)
FIGS.mkdir(exist_ok=True)

ARQUIVOS = {
    "filiais": "gastrocore_filiais_pe.csv",
    "desperdicio": "gastrocore_desperdicio_rdc216.csv",
    "consumo_cmv": "gastrocore_consumo_cmv.csv",
    "proteinas": "gastrocore_processamento_proteinas.csv",
    "requisicoes": "gastrocore_requisicoes_compras.csv",
}

# Metas do briefing da Sprint e do gastrocore_schema.json
META_RESTO_G_PAX = 35.0
META_QUENTE_C = 60.0
META_HOTBOX_C = 65.0
META_CMV_PCT = 32.0

TOL = 0.011  # tolerância de arredondamento (2 casas decimais)

# ---------------------------------------------------------------- estilo dos gráficos
COR = {
    "s1": "#257de0", "s2": "#f47230", "s3": "#00b894",
    "ok": "#0aac23", "critico": "#dc3c3d",
    "texto": "#191919", "texto2": "#666666", "grade": "#e7e7e7", "eixo": "#c2c2c2",
}
plt.rcParams.update({
    "font.family": ["Inter", "DejaVu Sans"],
    "font.size": 10,
    "axes.edgecolor": COR["eixo"],
    "axes.labelcolor": COR["texto2"],
    "xtick.color": COR["texto2"],
    "ytick.color": COR["texto2"],
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.grid": True,
    "grid.color": COR["grade"],
    "grid.linewidth": 0.8,
    "axes.axisbelow": True,
    "figure.dpi": 150,
})


def titulo(ax, t, sub=None):
    ax.set_title(t, loc="left", fontsize=12, fontweight="bold", color=COR["texto"], pad=30 if sub else 8)
    if sub:
        ax.text(0, 1.065, sub, transform=ax.transAxes, fontsize=9, color=COR["texto2"], va="bottom")


def carregar():
    return {k: pd.read_csv(DADOS / v) for k, v in ARQUIVOS.items()}


# ---------------------------------------------------------------- 1. perfil
def tipo_inferido(s: pd.Series) -> str:
    if pd.api.types.is_integer_dtype(s):
        return "inteiro"
    if pd.api.types.is_float_dtype(s):
        return "decimal"
    amostra = s.dropna().astype(str)
    if amostra.str.fullmatch(r"\d{4}-\d{2}-\d{2}").all():
        return "data (texto AAAA-MM-DD)"
    return "texto"


def perfil(dfs):
    linhas, resumo = [], []
    for nome, df in dfs.items():
        resumo.append({
            "arquivo": ARQUIVOS[nome], "linhas": len(df), "colunas": df.shape[1],
            "nulos_total": int(df.isna().sum().sum()),
            "linhas_duplicadas": int(df.duplicated().sum()),
        })
        for c in df.columns:
            s = df[c]
            t = tipo_inferido(s)
            reg = {
                "arquivo": ARQUIVOS[nome], "coluna": c, "tipo": t,
                "nulos": int(s.isna().sum()), "unicos": int(s.nunique()),
                "zeros": int((s == 0).sum()) if t in ("inteiro", "decimal") else "",
                "min": "", "max": "", "media": "", "valores_frequentes": "",
            }
            if t in ("inteiro", "decimal"):
                reg.update(min=s.min(), max=s.max(), media=round(s.mean(), 2))
            elif t.startswith("data"):
                reg.update(min=s.min(), max=s.max())
            if t == "texto" or s.nunique() <= 8:
                vc = s.value_counts()
                reg["valores_frequentes"] = "; ".join(f"{k} ({v})" for k, v in vc.head(8).items())
                if len(vc) > 8:
                    reg["valores_frequentes"] += f"; … +{len(vc) - 8}"
            linhas.append(reg)
    pd.DataFrame(resumo).to_csv(OUT / "perfil_arquivos.csv", index=False)
    pd.DataFrame(linhas).to_csv(OUT / "perfil_colunas.csv", index=False)
    return pd.DataFrame(resumo), pd.DataFrame(linhas)


# ---------------------------------------------------------------- 2. desperdício e temperatura
def analisar_desperdicio(d, fil):
    d = d.copy()
    d["tipo"] = d["tipo_descarte"].map({
        "Sobra Limpa (Nao Distribuida)": "sobra_limpa",
        "Resto Ingesta (Descarte Prato)": "resto_ingesta",
        "Perda em Pre-Preparo (Aparas)": "pre_preparo",
    })
    d["filial"] = d["id_filial"].map(fil.set_index("id_filial")["codigo_unidade"])
    d["g_por_pax"] = d["peso_kg"] * 1000 / d["refeicoes_produzidas_pax"]
    d["custo_por_kg"] = (d["custo_estimado_reais"] / d["peso_kg"]).round(2)

    resto = d[d.tipo == "resto_ingesta"].copy()
    resto["recalc_ok"] = (resto["g_por_pax"] - resto["resto_ingesta_por_pax_gramas"]).abs() <= TOL
    resto["acima_meta"] = resto["resto_ingesta_por_pax_gramas"] > META_RESTO_G_PAX
    resto["z"] = ((resto["resto_ingesta_por_pax_gramas"] - resto["resto_ingesta_por_pax_gramas"].mean())
                  / resto["resto_ingesta_por_pax_gramas"].std())

    sobra = d[d.tipo == "sobra_limpa"].copy()
    sobra["abaixo_60"] = sobra["temp_afericao_celsius"] < META_QUENTE_C
    sobra["abaixo_65"] = sobra["temp_afericao_celsius"] < META_HOTBOX_C

    # cobertura: quais tipos foram registrados em cada dia/filial/turno
    cob = (d.pivot_table(index=["data_registro", "filial", "turno"], columns="tipo",
                         values="peso_kg", aggfunc="count", fill_value=0)
             .reset_index())
    cob.to_csv(OUT / "desperdicio_cobertura_registros.csv", index=False)

    por_filial = d.groupby(["filial", "tipo"]).agg(
        registros=("peso_kg", "size"), peso_kg=("peso_kg", "sum"),
        custo_reais=("custo_estimado_reais", "sum"), g_por_pax_medio=("g_por_pax", "mean"),
    ).round(2).reset_index()
    por_filial.to_csv(OUT / "desperdicio_por_filial_tipo.csv", index=False)

    status_vs_temp = sobra.groupby(["status_sanitario"]).agg(
        n=("temp_afericao_celsius", "size"),
        temp_min=("temp_afericao_celsius", "min"), temp_max=("temp_afericao_celsius", "max"))
    custo_kg = d.groupby(["tipo", "filial"])["custo_por_kg"].agg(["min", "max"])

    resto.to_csv(OUT / "resto_ingesta_registros.csv", index=False)
    sobra.to_csv(OUT / "sobra_limpa_temperatura.csv", index=False)
    return d, resto, sobra, cob, por_filial, status_vs_temp, custo_kg


def fig_resto(resto):
    r = resto.sort_values("resto_ingesta_por_pax_gramas")
    rot = r["filial"] + " · " + pd.to_datetime(r["data_registro"]).dt.strftime("%d/%m") + " · " + r["turno"]
    cores = [COR["critico"] if a else COR["s1"] for a in r["acima_meta"]]
    fig, ax = plt.subplots(figsize=(8, 5.2))
    ax.barh(rot, r["resto_ingesta_por_pax_gramas"], color=cores, height=0.6)
    ax.axvline(META_RESTO_G_PAX, color=COR["texto"], lw=1.2, ls="--")
    ax.text(META_RESTO_G_PAX + 0.6, -0.9, "meta ≤ 35 g", fontsize=9, color=COR["texto"])
    for y, (v, a) in enumerate(zip(r["resto_ingesta_por_pax_gramas"], r["acima_meta"])):
        if a:
            ax.text(v + 0.6, y, f"{v:.1f} g ▲", va="center", fontsize=9, color=COR["texto"])
    ax.set_xlabel("resto-ingesta (g por refeição)")
    ax.grid(axis="y", visible=False)
    titulo(ax, "Resto-ingesta por registro", "Barra vermelha com ▲ = acima da meta de 35 g/PAX · 01 a 04/03/2026")
    fig.tight_layout()
    fig.savefig(FIGS / "01_resto_ingesta.png")
    plt.close(fig)


def fig_temp(sobra):
    s = sobra.sort_values(["filial", "data_registro"]).reset_index(drop=True)
    rot = s["filial"] + " · " + pd.to_datetime(s["data_registro"]).dt.strftime("%d/%m") + " · " + s["turno"]
    fig, ax = plt.subplots(figsize=(8, 5.2))
    ok = ~s["abaixo_60"]
    ax.scatter(s.loc[ok, "temp_afericao_celsius"], rot[ok], s=48, color=COR["s1"], label="≥ 60 °C", zorder=3,
               edgecolor="white", linewidth=1.5)
    ax.scatter(s.loc[~ok, "temp_afericao_celsius"], rot[~ok], s=60, color=COR["critico"], marker="v",
               label="< 60 °C (Risco Térmico)", zorder=3, edgecolor="white", linewidth=1.5)
    ax.axvline(META_QUENTE_C, color=COR["texto"], lw=1.2, ls="--")
    ax.axvline(META_HOTBOX_C, color=COR["texto2"], lw=1.2, ls=":")
    ax.text(META_QUENTE_C, 1.0, " 60 °C", transform=ax.get_xaxis_transform(), fontsize=9, va="bottom")
    ax.text(META_HOTBOX_C, 1.0, " 65 °C Hot Box", transform=ax.get_xaxis_transform(), fontsize=9,
            va="bottom", color=COR["texto2"])
    ax.set_xlabel("temperatura aferida da sobra limpa (°C)")
    ax.invert_yaxis()
    ax.grid(axis="y", visible=False)
    ax.legend(loc="lower right", frameon=False, fontsize=9)
    titulo(ax, "Temperatura das sobras limpas", "Toda a Suape (cozinha satélite, recebe Hot Box) fica abaixo de 65 °C")
    fig.tight_layout()
    fig.savefig(FIGS / "02_temperatura_sobras.png")
    plt.close(fig)


# ---------------------------------------------------------------- 3. proteínas
def analisar_proteinas(p):
    p = p.copy()
    p["degelo_kg"] = (p["peso_bruto_kg"] - p["peso_pos_descong_kg"]).round(2)
    p["degelo_pct"] = (p["degelo_kg"] / p["peso_bruto_kg"] * 100).round(2)
    p["apara_pct"] = (p["apara_kg"] / p["peso_bruto_kg"] * 100).round(2)
    p["rejeito_pct"] = (p["rejeito_kg"] / p["peso_bruto_kg"] * 100).round(2)
    p["pontos_acima_limite"] = (p["perda_pct"] - p["limite_perda_pct"]).round(2)
    p["conservacao"] = p["nome_proteina"].str.extract(r"(Congelad[oa]|Resfriad[oa])", expand=False) \
        .str[:-1].map({"Congelad": "congelado", "Resfriad": "resfriado"}).fillna("não informado no nome")

    chk = pd.DataFrame({
        "PL = pos_descong - apara - rejeito": (p["peso_pos_descong_kg"] - p["apara_kg"] - p["rejeito_kg"]
                                               - p["peso_limpo_kg"]).abs() <= TOL,
        "perda_total = PB - PL": (p["peso_bruto_kg"] - p["peso_limpo_kg"] - p["perda_total_kg"]).abs() <= TOL,
        "perda_pct = perda/PB*100": (p["perda_total_kg"] / p["peso_bruto_kg"] * 100 - p["perda_pct"]).abs() <= TOL,
        "FC = PB/PL (2 casas)": (p["peso_bruto_kg"] / p["peso_limpo_kg"] - p["fator_correcao_real"]).abs() <= 0.006,
        "PB >= PL": p["peso_bruto_kg"] >= p["peso_limpo_kg"],
        "FC >= 1": p["fator_correcao_real"] >= 1,
        "pos_descong <= PB": p["peso_pos_descong_kg"] <= p["peso_bruto_kg"],
        "status coerente (perda <= limite -> DENTRO)": (p["perda_pct"] <= p["limite_perda_pct"])
                                                       == (p["status_perda"] == "DENTRO_DA_META"),
    })
    checagens = chk.agg(["sum", "count"]).T.rename(columns={"sum": "linhas_ok", "count": "linhas"})

    por_tipo = p.groupby("tipo_proteina").agg(
        lotes=("perda_pct", "size"), pb_kg=("peso_bruto_kg", "sum"), perda_kg=("perda_total_kg", "sum"),
        degelo_kg=("degelo_kg", "sum"), apara_kg=("apara_kg", "sum"), rejeito_kg=("rejeito_kg", "sum"),
        fc_medio=("fator_correcao_real", "mean"), fora_limite=("status_perda", lambda s: (s != "DENTRO_DA_META").sum()),
    ).round(2)
    por_tipo["perda_pct_ponderada"] = (por_tipo["perda_kg"] / por_tipo["pb_kg"] * 100).round(2)
    por_unidade = p.groupby("unidade_codigo").agg(
        lotes=("perda_pct", "size"), pb_kg=("peso_bruto_kg", "sum"), perda_kg=("perda_total_kg", "sum"),
        fora_limite=("status_perda", lambda s: (s != "DENTRO_DA_META").sum()),
    ).round(2)
    por_unidade["perda_pct_ponderada"] = (por_unidade["perda_kg"] / por_unidade["pb_kg"] * 100).round(2)

    p.to_csv(OUT / "proteinas_enriquecido.csv", index=False)
    checagens.to_csv(OUT / "proteinas_checagens.csv")
    por_tipo.to_csv(OUT / "proteinas_por_tipo.csv")
    return p, checagens, por_tipo, por_unidade


def fig_proteinas(p):
    q = p.sort_values("perda_pct").reset_index(drop=True)
    rot = q["unidade_codigo"] + " · " + pd.to_datetime(q["data_processamento"]).dt.strftime("%d/%m") + " · " + \
        q["nome_proteina"]
    fig, ax = plt.subplots(figsize=(9, 6.4))
    esq = pd.Series(0.0, index=q.index)
    for col, nome, cor in [("degelo_pct", "degelo", COR["s1"]), ("apara_pct", "apara", COR["s2"]),
                           ("rejeito_pct", "rejeito", COR["s3"])]:
        ax.barh(rot, q[col], left=esq, color=cor, height=0.62, label=nome, edgecolor="white", linewidth=1)
        esq += q[col]
    ax.scatter(q["limite_perda_pct"], rot, marker="|", s=220, color=COR["texto"], linewidth=2,
               label="limite de perda", zorder=4)
    for y, (v, st) in enumerate(zip(q["perda_pct"], q["status_perda"])):
        marca = {"DENTRO_DA_META": "", "ACIMA_DO_LIMITE": " ▲", "CRITICO_DESCONGELAMENTO": " ▲▲ crítico"}[st]
        ax.text(max(v, q.loc[y, "limite_perda_pct"]) + 0.6, y, f"{v:.1f}%{marca}", va="center", fontsize=8.5,
                color=COR["texto"])
    ax.set_xlabel("perda em % do peso bruto")
    ax.set_xlim(0, 46)
    ax.grid(axis="y", visible=False)
    ax.legend(loc="lower right", frameon=False, fontsize=9)
    titulo(ax, "Beneficiamento de proteínas: de onde vem a perda",
           "▲ = acima do limite · ▲▲ = CRITICO_DESCONGELAMENTO · 02 a 14/11/2026")
    fig.tight_layout()
    fig.savefig(FIGS / "03_proteinas_perda.png")
    plt.close(fig)


# ---------------------------------------------------------------- 4. requisições D-1
def analisar_requisicoes(r, p):
    r = r.copy()
    r["valor_entregue"] = (r["qtd_entregue"] * r["valor_unit_estimado"]).round(2)
    r["valor_pendente"] = (r["qtd_pendente"] * r["valor_unit_estimado"]).round(2)
    r["pct_atendido"] = (r["qtd_entregue"] / r["qtd_solicitada"] * 100).round(1)
    r["pendente_com_saldo"] = (r["qtd_pendente"] > 0) & (r["saldo_estoque"] >= r["qtd_solicitada"]) & \
        (r["tipo_movimento"] == "requisicao_estoque")
    r["entregue_maior_que_saldo"] = r["qtd_entregue"] > r["saldo_estoque"]

    chk = pd.DataFrame({
        "pendente = solicitada - entregue": (r["qtd_solicitada"] - r["qtd_entregue"] - r["qtd_pendente"]).abs() <= TOL,
        "total = solicitada x unitario": (r["qtd_solicitada"] * r["valor_unit_estimado"]
                                          - r["valor_total_estimado"]).abs() <= TOL,
        "entregue <= solicitada": r["qtd_entregue"] <= r["qtd_solicitada"],
    })
    checagens = chk.agg(["sum", "count"]).T.rename(columns={"sum": "linhas_ok", "count": "linhas"})

    por_tipo = r.groupby("tipo_movimento").agg(
        linhas=("qtd_solicitada", "size"), valor_solicitado=("valor_total_estimado", "sum"),
        valor_entregue=("valor_entregue", "sum"), valor_pendente=("valor_pendente", "sum"),
        linhas_com_pendencia=("qtd_pendente", lambda s: (s > 0).sum()),
    ).round(2)

    # saldo encadeado: o saldo da compra bate com o saldo anterior menos o que foi entregue?
    enc = []
    for (u, item), g in r.sort_values("data_solicitacao").groupby(["unidade_codigo", "nome_item"]):
        if len(g) > 1:
            prev = None
            for _, row in g.iterrows():
                if prev is not None:
                    enc.append({"unidade": u, "item": item, "data_anterior": prev["data_solicitacao"],
                                "saldo_anterior": prev["saldo_estoque"], "entregue_anterior": prev["qtd_entregue"],
                                "saldo_esperado": prev["saldo_estoque"] - prev["qtd_entregue"],
                                "data": row["data_solicitacao"], "saldo_informado": row["saldo_estoque"]})
                prev = row
    encadeamento = pd.DataFrame(enc)

    # cruzamento com o beneficiamento de proteínas (mesma unidade e mesmo nome de item)
    cruz = r[r.categoria_item == "PROTEINAS"].merge(
        p[["data_processamento", "unidade_codigo", "nome_proteina", "peso_bruto_kg", "fator_correcao_real"]],
        left_on=["unidade_codigo", "nome_item"], right_on=["unidade_codigo", "nome_proteina"], how="left")
    cruz["dias_req_para_processo"] = (pd.to_datetime(cruz["data_processamento"])
                                      - pd.to_datetime(cruz["data_solicitacao"])).dt.days
    cruz = cruz[["tipo_movimento", "data_solicitacao", "unidade_codigo", "nome_item", "saldo_estoque",
                 "qtd_solicitada", "qtd_entregue", "data_processamento", "peso_bruto_kg",
                 "fator_correcao_real", "dias_req_para_processo"]]

    r.to_csv(OUT / "requisicoes_enriquecido.csv", index=False)
    checagens.to_csv(OUT / "requisicoes_checagens.csv")
    cruz.to_csv(OUT / "requisicoes_x_proteinas.csv", index=False)
    return r, checagens, por_tipo, encadeamento, cruz


def fig_requisicoes(r):
    g = r.groupby("tipo_movimento")[["valor_entregue", "valor_pendente"]].sum()
    g = g.loc[["requisicao_estoque", "transferencia_unidade", "solicitacao_compra"]]
    fig, ax = plt.subplots(figsize=(8, 3.4))
    ax.barh(g.index, g["valor_entregue"], color=COR["s1"], height=0.55, label="entregue",
            edgecolor="white", linewidth=1)
    ax.barh(g.index, g["valor_pendente"], left=g["valor_entregue"], color=COR["s2"], height=0.55,
            label="pendente", edgecolor="white", linewidth=1)
    for y, (e, pd_) in enumerate(zip(g["valor_entregue"], g["valor_pendente"])):
        tot = e + pd_
        ax.text(tot + 150, y, f"R$ {tot:,.0f} · {pd_ / tot * 100:.0f}% pendente".replace(",", "."),
                va="center", fontsize=9, color=COR["texto"])
    ax.set_xlim(0, g.sum(axis=1).max() * 1.45)
    ax.set_xlabel("valor estimado (R$)")
    ax.grid(axis="y", visible=False)
    ax.legend(loc="lower right", frameon=False, fontsize=9)
    titulo(ax, "Requisições D-1: valor entregue x pendente", "02 a 13/11/2026 · valor = quantidade × preço unitário estimado")
    fig.tight_layout()
    fig.savefig(FIGS / "04_requisicoes_valor.png")
    plt.close(fig)


# ---------------------------------------------------------------- 5. consumo / CMV
def analisar_cmv(c, fil):
    c = c.copy()
    c["filial"] = c["id_filial"].map(fil.set_index("id_filial")["codigo_unidade"])
    c["fc_real_recalc"] = (c["fator_correcao_teorico"] * c["qtd_real_kg"] / c["qtd_prevista_kg"]).round(2)
    chk = pd.DataFrame({
        "orcado = prevista x custo": (c["qtd_prevista_kg"] * c["custo_unitario_kg"] - c["cmv_orcado_reais"]).abs() <= TOL,
        "realizado = real x custo": (c["qtd_real_kg"] * c["custo_unitario_kg"] - c["cmv_realizado_reais"]).abs() <= TOL,
        "desvio = realizado - orcado": (c["cmv_realizado_reais"] - c["cmv_orcado_reais"] - c["desvio_cmv_reais"]).abs() <= TOL,
        "desvio % = desvio/orcado*100": (c["desvio_cmv_reais"] / c["cmv_orcado_reais"] * 100
                                         - c["desvio_cmv_percentual"]).abs() <= TOL,
        "FC real ~ FC teo x real/prevista": (c["fc_real_recalc"] - c["fator_correcao_real"]).abs() <= 0.011,
        "FC teorico >= 1 e FC real >= 1": (c["fator_correcao_teorico"] >= 1) & (c["fator_correcao_real"] >= 1),
    })
    checagens = chk.agg(["sum", "count"]).T.rename(columns={"sum": "linhas_ok", "count": "linhas"})

    # Curva ABC recalculada sobre o próprio arquivo (por valor realizado, 80/15/5) para comparar com a informada
    abc = c.groupby("nome_insumo").agg(valor=("cmv_realizado_reais", "sum"),
                                       abc_informada=("classificacao_abc", lambda s: "/".join(sorted(set(s))))) \
        .sort_values("valor", ascending=False)
    abc["acum_pct"] = (abc["valor"].cumsum() / abc["valor"].sum() * 100).round(1)
    abc["abc_recalculada"] = pd.cut(abc["acum_pct"].shift(fill_value=0), [-1, 80, 95, 101],
                                    labels=["Curva A", "Curva B", "Curva C"]).astype(str)
    abc["diverge"] = abc["abc_informada"] != abc["abc_recalculada"]

    c.to_csv(OUT / "consumo_cmv_enriquecido.csv", index=False)
    checagens.to_csv(OUT / "consumo_cmv_checagens.csv")
    abc.to_csv(OUT / "consumo_cmv_abc_recalculada.csv")
    return c, checagens, abc


# ---------------------------------------------------------------- 6. inconsistências entre arquivos
def inconsistencias(dfs):
    f, d, c, p, r = (dfs[k] for k in ARQUIVOS)
    dom = []

    def add(conceito, arquivo, coluna, valores):
        dom.append({"conceito": conceito, "arquivo": arquivo, "coluna": coluna,
                    "valores": "; ".join(f"{k} ({v})" for k, v in valores.value_counts().items())})

    add("turno", ARQUIVOS["desperdicio"], "turno", d["turno"])
    add("turno", ARQUIVOS["proteinas"], "turno", p["turno"])
    add("turno", ARQUIVOS["requisicoes"], "turno", r["turno"])
    add("unidade", ARQUIVOS["filiais"], "codigo_unidade", f["codigo_unidade"])
    add("unidade", ARQUIVOS["desperdicio"], "id_filial", d["id_filial"])
    add("unidade", ARQUIVOS["consumo_cmv"], "id_filial", c["id_filial"])
    add("unidade", ARQUIVOS["proteinas"], "unidade_codigo", p["unidade_codigo"])
    add("unidade", ARQUIVOS["requisicoes"], "unidade_codigo", r["unidade_codigo"])
    add("categoria de proteína", ARQUIVOS["consumo_cmv"], "categoria_insumo",
        c.loc[c.categoria_insumo.str.startswith("Proteina"), "categoria_insumo"])
    add("categoria de proteína", ARQUIVOS["proteinas"], "tipo_proteina", p["tipo_proteina"])
    add("categoria de proteína", ARQUIVOS["requisicoes"], "categoria_item", r["categoria_item"])
    add("unidade de medida", ARQUIVOS["requisicoes"], "unidade_medida", r["unidade_medida"])
    add("status", ARQUIVOS["desperdicio"], "status_sanitario", d["status_sanitario"])
    add("status", ARQUIVOS["proteinas"], "status_perda", p["status_perda"])
    add("período", ARQUIVOS["desperdicio"], "data_registro", d["data_registro"].str[:7])
    add("período", ARQUIVOS["consumo_cmv"], "data_competencia", c["data_competencia"].str[:7])
    add("período", ARQUIVOS["proteinas"], "data_processamento", p["data_processamento"].str[:7])
    add("período", ARQUIVOS["requisicoes"], "data_solicitacao", r["data_solicitacao"].str[:7])
    dominios = pd.DataFrame(dom)
    dominios.to_csv(OUT / "dominios_entre_arquivos.csv", index=False)

    nomes = pd.concat([
        d[["id_filial", "nome_filial"]].assign(origem="desperdicio"),
        c[["id_filial", "nome_filial"]].assign(origem="consumo_cmv"),
    ]).drop_duplicates().merge(f[["id_filial", "nome_unidade"]], on="id_filial")
    nomes["nome_igual_ao_cadastro"] = nomes["nome_filial"] == nomes["nome_unidade"]

    filiais_sem_fato = sorted(set(f["id_filial"]) - set(d["id_filial"]) - set(c["id_filial"]))
    return dominios, nomes, filiais_sem_fato


# ---------------------------------------------------------------- main
def main():
    dfs = carregar()
    resumo, colunas = perfil(dfs)
    d, resto, sobra, cob, desp_filial, status_temp, custo_kg = analisar_desperdicio(dfs["desperdicio"], dfs["filiais"])
    p, p_chk, p_tipo, p_unid = analisar_proteinas(dfs["proteinas"])
    r, r_chk, r_tipo, r_enc, r_cruz = analisar_requisicoes(dfs["requisicoes"], dfs["proteinas"])
    c, c_chk, abc = analisar_cmv(dfs["consumo_cmv"], dfs["filiais"])
    dominios, nomes, sem_fato = inconsistencias(dfs)

    fig_resto(resto)
    fig_temp(sobra)
    fig_proteinas(p)
    fig_requisicoes(r)

    pd.set_option("display.width", 220)
    pd.set_option("display.max_columns", 30)
    pd.set_option("display.max_colwidth", 60)
    print("== RESUMO DOS ARQUIVOS ==\n", resumo.to_string(index=False))
    print("\n== DESPERDÍCIO por filial/tipo ==\n", desp_filial.to_string(index=False))
    print("\n== Resto-ingesta ==\n", resto[["data_registro", "filial", "turno", "peso_kg", "refeicoes_produzidas_pax",
                                             "resto_ingesta_por_pax_gramas", "recalc_ok", "acima_meta", "z"]]
          .round(2).to_string(index=False))
    print("\nmédia resto:", round(resto.resto_ingesta_por_pax_gramas.mean(), 2),
          "| ponderada:", round(resto.peso_kg.sum() * 1000 / resto.refeicoes_produzidas_pax.sum(), 2))
    print("\n== Sobra limpa: temperatura ==\n", sobra[["data_registro", "filial", "turno", "peso_kg", "g_por_pax",
                                                       "temp_afericao_celsius", "status_sanitario", "abaixo_60",
                                                       "abaixo_65"]].round(1).to_string(index=False))
    print("\nstatus x temperatura (sobras):\n", status_temp)
    print("\ncusto por kg por tipo/filial:\n", custo_kg)
    print("\npré-preparo:\n", d[d.tipo == "pre_preparo"][["data_registro", "filial", "peso_kg", "temp_afericao_celsius",
                                                          "motivo_declarado"]].to_string(index=False))
    print("\n== Cobertura de registros ==\n", cob.to_string(index=False))
    print("\n== PROTEÍNAS checagens ==\n", p_chk)
    print("\n", p[["data_processamento", "unidade_codigo", "nome_proteina", "conservacao", "degelo_pct", "apara_pct",
                   "rejeito_pct", "perda_pct", "limite_perda_pct", "pontos_acima_limite", "fator_correcao_real",
                   "status_perda"]].to_string(index=False))
    print("\npor tipo:\n", p_tipo)
    print("\npor unidade:\n", p_unid)
    print("\n== REQUISIÇÕES checagens ==\n", r_chk)
    print("\npor tipo:\n", r_tipo)
    print("\n", r[["tipo_movimento", "data_solicitacao", "unidade_codigo", "nome_item", "unidade_medida",
                   "saldo_estoque", "qtd_solicitada", "qtd_entregue", "qtd_pendente", "pct_atendido",
                   "pendente_com_saldo", "entregue_maior_que_saldo"]].to_string(index=False))
    print("\nsaldo encadeado:\n", r_enc.to_string(index=False))
    print("\nrequisições x proteínas:\n", r_cruz.to_string(index=False))
    print("\n== CMV checagens ==\n", c_chk)
    print("\nABC:\n", abc.to_string())
    print("\nFC por insumo (CMV):\n", c[["filial", "nome_insumo", "fator_correcao_teorico", "fator_correcao_real",
                                         "desvio_cmv_percentual"]].to_string(index=False))
    print("\ndesvios negativos:", int((c.desvio_cmv_reais < 0).sum()), "de", len(c))
    print("\n== Domínios ==\n", dominios.to_string(index=False))
    print("\n== Nomes de filial ==\n", nomes.to_string(index=False))
    print("\nfiliais sem nenhum fato:", sem_fato)


if __name__ == "__main__":
    main()
