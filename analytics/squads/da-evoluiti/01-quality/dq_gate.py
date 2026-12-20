"""
Sprint 1 · Data Quality Gate · Prato Certo (Equipe EvoluiTI)

Confere os 8 CSVs do Portal APONTI (base de 6 meses) contra as regras do gate e grava o relatório de inconsistências.

Regras obrigatórias da sprint:
    R01 PB >= PL · R02 e R03 FC >= 1 · R04 e R05 insumos vencidos · R06 ruptura (saldo <= estoque mínimo)
    R07 e R08 zero chaves órfãs
Regras extras (alerta): duplicadas, datas fora do padrão, saldo negativo, FC × PB ÷ PL, ruptura no pedido, validade antes do recebimento.

Uso (na raiz do repositório, com os 8 CSVs em dados_brutos/):
    python analytics/squads/da-evoluiti/01-quality/dq_gate.py
    python analytics/squads/da-evoluiti/01-quality/dq_gate.py --dados dados_brutos --saida analytics/squads/da-evoluiti/01-quality/outputs/gate --estrito

Saídas (em --saida):
    dq_resumo.csv                    uma linha por regra: verificadas, inconsistências, resultado
    dq_inconsistencias.csv           uma linha por registro reprovado, com a chave e o valor que falhou
    dq_relatorio.md                  o mesmo resumo em Markdown, para leitura
Com --estrito, o script termina com código 1 se alguma regra obrigatória reprovar (útil em pipeline).

Não lê app_users, senhas nem PINs, e não altera os CSVs de entrada.
"""
import argparse
import sys
from pathlib import Path

import pandas as pd

ARQUIVOS = {
    "filiais": "gastrocore_filiais_pe.csv",
    "cardapio": "gastrocore_cardapios_faturamento.csv",
    "desperdicio": "gastrocore_desperdicio_rdc216.csv",
    "consumo": "gastrocore_consumo_cmv.csv",
    "proteinas": "gastrocore_processamento_proteinas.csv",
    "requisicoes": "gastrocore_requisicoes_compras.csv",
    "estoque": "gastrocore_estoque_lotes.csv",
    "termometria": "gastrocore_termometria_rdc216.csv",
}
DATA_REF_PADRAO = "2026-12-14"  # último dia da base: a foto do estoque é desta data
TOL_FC = 0.01


def ler(pasta):
    faltando = [a for a in ARQUIVOS.values() if not (pasta / a).exists()]
    if faltando:
        sys.exit(f"Faltam em {pasta}: {faltando}")
    return {nome: pd.read_csv(pasta / arq) for nome, arq in ARQUIVOS.items()}


def para_data(serie):
    """Aceita AAAA-MM-DD e DD/MM/AAAA; o que não for data vira NaT."""
    iso = pd.to_datetime(serie, format="%Y-%m-%d", errors="coerce")
    br = pd.to_datetime(serie, format="%d/%m/%Y", errors="coerce")
    return iso.fillna(br)


class Gate:
    def __init__(self):
        self.resumo, self.linhas = [], []

    def regra(self, codigo, nome, fonte, obrigatoria, verificadas, falhas, chave, valor, acao):
        """falhas: DataFrame com as linhas reprovadas; chave e valor: colunas (ou função) para o relatório."""
        n = len(falhas)
        self.resumo.append(dict(codigo=codigo, regra=nome, fonte=fonte, obrigatoria="sim" if obrigatoria else "não",
                                verificadas=int(verificadas), inconsistencias=int(n),
                                resultado="aprovado" if n == 0 else ("reprovado" if obrigatoria else "alerta"),
                                tratamento=acao))
        for _, l in falhas.iterrows():
            self.linhas.append(dict(codigo=codigo, regra=nome, fonte=fonte,
                                    chave=chave(l) if callable(chave) else l[chave],
                                    valor=valor(l) if callable(valor) else l[valor]))


def main():
    ap = argparse.ArgumentParser(description="Data Quality Gate · Prato Certo")
    ap.add_argument("--dados", default="dados_brutos", type=Path)
    ap.add_argument("--saida", default=Path(__file__).parent / "outputs" / "gate", type=Path)
    ap.add_argument("--data-ref", default=DATA_REF_PADRAO, help="data da foto do estoque (AAAA-MM-DD)")
    ap.add_argument("--estrito", action="store_true", help="código de saída 1 se uma regra obrigatória reprovar")
    a = ap.parse_args()

    d = ler(a.dados)
    ref = pd.Timestamp(a.data_ref)
    g = Gate()

    # ---------------- Obrigatórias ----------------
    p = d["proteinas"].reset_index(drop=True)
    p["chave"] = p["lote"].fillna("(sem lote)").astype(str) + " · " + p["data_processamento"].astype(str)
    g.regra("R01", "PB >= PL (peso bruto maior ou igual ao limpo)", "proteinas", True, len(p),
            p[p["peso_bruto_kg"] < p["peso_limpo_kg"]], "chave",
            lambda l: f"PB {l.peso_bruto_kg} < PL {l.peso_limpo_kg}",
            "Lançamento marcado como inválido; fora das médias de perda e FC")
    g.regra("R02", "FC >= 1 no açougue", "proteinas", True, len(p),
            p[p["fator_correcao_real"] < 1], "chave", lambda l: f"FC {l.fator_correcao_real}",
            "Vem do PB < PL: mesmo tratamento da R01")

    c = d["consumo"]
    fc_ruim = c[(c["fator_correcao_real"] < 1) | (c["fator_correcao_teorico"] < 1)]
    g.regra("R03", "FC >= 1 no consumo (ficha e real)", "consumo", True, len(c), fc_ruim, "id_consumo",
            lambda l: f"FC ficha {l.fator_correcao_teorico} · FC real {l.fator_correcao_real}",
            "FC real recalculado (FC ficha × qtd real ÷ qtd prevista)")

    e = d["estoque"].copy()
    e["validade"] = para_data(e["data_validade"])
    e["recebimento"] = para_data(e["data_recebimento"])
    incoerente = e["validade"] < e["recebimento"]
    vencidos = e[(e["validade"] < ref) & (e["saldo_lote"] != 0) & ~incoerente]
    g.regra("R04", f"Insumo vencido em estoque (validade antes de {ref:%d/%m/%Y})", "estoque", True, len(e),
            vencidos, "id_lote", lambda l: f"{l.nome_item} · validade {l.data_validade} · saldo {l.saldo_lote}",
            "Status 'vencido'; entra no valor em risco do painel")

    r = d["requisicoes"].reset_index(drop=True).copy()
    r["solicitacao"] = para_data(r["data_solicitacao"])
    r["validade"] = para_data(r["data_validade"])
    r["chave"] = r["lote"].fillna("(sem lote)").astype(str) + " · " + r["data_solicitacao"].astype(str) + " · " + r["nome_item"]
    lote_vencido = r[r["validade"].notna() & (r["validade"] < r["solicitacao"]) & (r["qtd_entregue"] > 0)]
    g.regra("R05", "Lote vencido entregue em requisição", "requisicoes", True, len(r), lote_vencido, "chave",
            lambda l: f"validade {l.data_validade} antes da solicitação {l.data_solicitacao}",
            "Marcado para auditoria")

    ruptura = e[(e["saldo_lote"] >= 0) & (e["saldo_lote"] <= e["estoque_minimo"])]
    g.regra("R06", "Ruptura no estoque (saldo <= estoque mínimo)", "estoque", True, len(e), ruptura, "id_lote",
            lambda l: f"{l.nome_item} · saldo {abs(l.saldo_lote)} · mínimo {l.estoque_minimo}",
            "Flag abaixo_do_minimo na fato_estoque")
    ruptura_req = r[r["saldo_estoque"].abs() <= r["estoque_minimo"]]
    g.regra("X05", "Ruptura na requisição (saldo <= estoque mínimo ao pedir)", "requisicoes", False, len(r), ruptura_req,
            "chave", lambda l: f"saldo {l.saldo_estoque} · mínimo {l.estoque_minimo}",
            "Informativo: é o gatilho da solicitação de compra")

    fil = d["filiais"]
    ids = set(fil["id_filial"])
    erp = dict(zip(fil["id_filial"], fil["codigo_erp_unidade"]))
    total_orfas, verificadas = [], 0
    for nome in ["cardapio", "desperdicio", "consumo", "proteinas", "requisicoes", "estoque", "termometria"]:
        df = d[nome].reset_index(drop=True)
        verificadas += len(df)
        col_erp = "codigo_erp_unidade" if "codigo_erp_unidade" in df else "unidade_codigo"
        sem_filial = df[~df["id_filial"].isin(ids)]
        erp_errado = df[df["id_filial"].isin(ids) & (df["id_filial"].map(erp) != df[col_erp])]
        for falha, motivo in [(sem_filial, "id_filial sem cadastro"), (erp_errado, "unidade ERP diferente do cadastro")]:
            if len(falha):
                total_orfas.append(falha.assign(_fonte=nome, _motivo=motivo, _col=col_erp))
    orfas = pd.concat(total_orfas) if total_orfas else pd.DataFrame(columns=["_fonte", "_motivo", "id_filial", "_col"])
    g.regra("R07", "Zero chaves órfãs (id_filial e unidade ERP contra o cadastro)", "7 fontes × filiais", True, verificadas,
            orfas, lambda l: f"{l._fonte} · id_filial {l.id_filial}", lambda l: l._motivo, "Nenhum tratamento necessário")

    # Cardápio como espinha: pesagens e consumo precisam cair num turno do cardápio
    card = d["cardapio"].assign(data=para_data(d["cardapio"]["data_competencia"]),
                                turno=d["cardapio"]["turno"].astype(str).str.strip().str.lower()
                                .str.normalize("NFKD").str.encode("ascii", "ignore").str.decode("ascii"))
    chaves_card = set(zip(card["data"], card["id_filial"], card["turno"]))
    sem_card = []
    for nome, col_data in [("desperdicio", "data_registro"), ("consumo", "data_competencia")]:
        df = d[nome].reset_index(drop=True)
        k = list(zip(para_data(df[col_data]), df["id_filial"], df["turno"].astype(str).str.strip().str.lower()
                     .str.normalize("NFKD").str.encode("ascii", "ignore").str.decode("ascii")))
        f = df[[x not in chaves_card for x in k]]
        sem_card.append(f.assign(_fonte=nome, _data=f[col_data], _turno=f["turno"]))
    sem_card = pd.concat(sem_card)
    g.regra("R08", "Pesagem ou consumo sem turno no cardápio (dia × filial × turno)", "desperdicio, consumo", True,
            len(d["desperdicio"]) + len(d["consumo"]), sem_card,
            lambda l: f"{l._fonte} · {l._data} · filial {l.id_filial}", lambda l: f"turno '{l._turno}'",
            "Turno corrigido pelo cardápio (pax previsto ou faturamento do turno)")

    # ---------------- Extras ----------------
    dup = pd.concat([df[df.duplicated()].assign(_fonte=n) for n, df in d.items()])
    g.regra("X01", "Linha 100% duplicada", "8 fontes", False, sum(len(x) for x in d.values()), dup,
            "_fonte", lambda l: "linha repetida", "Segunda ocorrência removida")
    datas_br = card[pd.to_datetime(card["data_competencia"], format="%Y-%m-%d", errors="coerce").isna()]
    g.regra("X02", "Data fora do padrão AAAA-MM-DD", "cardapio", False, len(card), datas_br, "id_cardapio",
            "data_competencia", "Convertida de DD/MM/AAAA")
    g.regra("X03", "Saldo de estoque negativo", "estoque", False, len(e), e[e["saldo_lote"] < 0], "id_lote",
            "saldo_lote", "Sinal corrigido")
    g.regra("X06", "Validade antes do recebimento", "estoque", False, len(e), e[incoerente], "id_lote",
            lambda l: f"recebido {l.data_recebimento} · validade {l.data_validade}", "Pendente com a CESIC; fora do valor vencido")
    validos = p[p["peso_limpo_kg"] > 0]
    fc_incoerente = validos[(validos["peso_bruto_kg"] / validos["peso_limpo_kg"] - validos["fator_correcao_real"]).abs() > TOL_FC]
    g.regra("X04", "FC diferente de PB ÷ PL", "proteinas", False, len(validos), fc_incoerente, "chave",
            lambda l: f"FC {l.fator_correcao_real} · PB/PL {l.peso_bruto_kg / l.peso_limpo_kg:.2f}", "Recalculado")

    # ---------------- Saídas ----------------
    a.saida.mkdir(parents=True, exist_ok=True)
    resumo = pd.DataFrame(g.resumo)
    resumo.to_csv(a.saida / "dq_resumo.csv", index=False, encoding="utf-8")
    pd.DataFrame(g.linhas, columns=["codigo", "regra", "fonte", "chave", "valor"]).to_csv(
        a.saida / "dq_inconsistencias.csv", index=False, encoding="utf-8")

    resumo = resumo.sort_values("codigo", key=lambda c: c.str[0].map({"R": 0, "X": 1}) * 100 + c.str[1:].astype(int))
    resumo.to_csv(a.saida / "dq_resumo.csv", index=False, encoding="utf-8")
    obrig = resumo[resumo["obrigatoria"] == "sim"]
    reprovadas = obrig[obrig["resultado"] == "reprovado"]
    linhas = ["# Data Quality Gate · Prato Certo", "",
              f"Base: 8 CSVs em `{a.dados}` · data de referência do estoque: {ref:%d/%m/%Y}", "",
              f"**Regras obrigatórias:** {len(obrig) - len(reprovadas)} aprovadas, {len(reprovadas)} reprovadas · "
              f"**inconsistências no total:** {int(resumo['inconsistencias'].sum())}", "",
              "| Código | Regra | Fonte | Obrigatória | Verificadas | Inconsistências | Resultado | Tratamento na E3/E4 |",
              "| --- | --- | --- | --- | --- | --- | --- | --- |"]
    for l in resumo.itertuples():
        br = lambda n: f"{n:,}".replace(",", ".")
        linhas.append(f"| {l.codigo} | {l.regra} | {l.fonte} | {l.obrigatoria} | {br(l.verificadas)} | {br(l.inconsistencias)} | "
                      f"{l.resultado} | {l.tratamento} |")
    linhas += ["", "O detalhe de cada registro reprovado está em `dq_inconsistencias.csv`.",
               "Reprovar no gate quer dizer que o dado bruto tem o problema; a E3 e a E4 tratam ou marcam cada caso (coluna Tratamento)."]
    (a.saida / "dq_relatorio.md").write_text("\n".join(linhas) + "\n", encoding="utf-8")

    print(resumo[["codigo", "regra", "verificadas", "inconsistencias", "resultado"]].to_string(index=False))
    print(f"\nRelatório em {a.saida}")
    if a.estrito and len(reprovadas):
        sys.exit(1)


if __name__ == "__main__":
    main()
