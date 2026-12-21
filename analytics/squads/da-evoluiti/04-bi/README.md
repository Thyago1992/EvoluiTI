# Sprint 4 · 04-bi: BI Executivo Gold

O painel da Sprint 4 é o da entrega E6: [`E6/E6_Prato_Certo.pbix`](../../../../E6/), em Power BI, com 8 páginas e 106 medidas DAX.

| Peça | Onde está |
| --- | --- |
| Pitch do projeto (5 slides) | [`EvoluiTI_Pitch_FAP2026.pdf`](EvoluiTI_Pitch_FAP2026.pdf) |
| Painel Power BI | [`E6/E6_Prato_Certo.pbix`](../../../../E6/E6_Prato_Certo.pbix) |
| Guia de montagem e medidas | [`E6/README.md`](../../../../E6/README.md) e [`E6/E6_medidas_dax.md`](../../../../E6/E6_medidas_dax.md) |
| Relatório do painel | [`E6/E6_relatorio_painel.pdf`](../../../../E6/E6_relatorio_painel.pdf) |
| Planejamento Estratégico - Analytics | [`E6/E6_PEA_Prato_Certo.pdf`](../../../../E6/E6_PEA_Prato_Certo.pdf) |

O painel lê só tabelas da camada Gold (5 dimensões e 6 fatos), nunca os dados brutos.

## Ligar o painel ao schema `analytics`

Hoje o `.pbix` lê a Gold pelos CSVs de `E6/dados_gold/`. Para cumprir "conectado exclusivamente à camada Gold (`analytics.*`)", troque a fonte para o PostgreSQL da Sprint 2. As tabelas têm os mesmos nomes e colunas:

1. Rode a Sprint 2 (`02-star-schema/`) para criar e carregar o schema `analytics`.
2. No Power BI, crie as consultas com **Obter dados → Banco de dados PostgreSQL** (servidor e banco `prato_certo`), ou troque a origem em **Transformar dados → Configurações da fonte de dados**.
3. Em cada uma das 11 consultas, aponte para a tabela `analytics.<nome>` no lugar do CSV e clique em **Fechar e aplicar**.
4. Confira os números da seção 8 do README da E6.

As views da Sprint 3 (`03-gold-ml/`) também podem entrar no painel pelo mesmo conector.

## Pendente: Demo Day

O [pitch do projeto](EvoluiTI_Pitch_FAP2026.pdf) apresenta o desafio, o aprendizado, o planejado e o realizado, a solução proposta (controle de perdas por turno) e os próximos passos. Ele ainda não traz o plano de economia.

A sprint pede uma apresentação de 5 minutos para a diretoria da Bondegusto, com um **plano quantificado de economia em R$ e kg**. O plano depende de definir a meta de economia (por exemplo: trazer todos os turnos para 35 g de resto e o FC real de volta ao da ficha).
