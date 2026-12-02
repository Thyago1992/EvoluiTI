# Perguntas para a nutricionista RT (Sprint 1 · EDA)

Versão curta, para enviar no grupo. O contexto de cada pergunta (o que vimos nos dados e por que a resposta importa) está em [`perguntas_rt.md`](perguntas_rt.md).

★ = trava a Sprint 2

## Geral

1. ★ Quem valida cada base? Cada filial de PE tem uma RT diferente e as unidades IND-01, HOSP-02 e ESC-03 não têm RT no dado.

## Desperdício e temperatura

2. ★ Na Suape (cozinha satélite, recebe Hot Box) vale 60 °C ou 65 °C? Com 65 °C as 5 sobras dela ficam não conformes, inclusive 3 marcadas como "Conforme".
3. Em que momento a temperatura da sobra é medida? A sobra limpa conforme é reaproveitada ou descartada?
4. ★ O resto-ingesta é por refeição produzida ou servida? O KPI fala em servidas, mas o arquivo usa produzidas.
5. A meta de 35 g vale para todos os turnos? A ceia da Suape deu 56,9 g.
6. As aparas foram registradas a ~18 °C: é temperatura da carne ou do ambiente? Há tempo máximo de manipulação a checar?
7. Por que só a Cozinha Central Recife registra perda em pré-preparo?
8. Dia sem registro quer dizer que não houve descarte ou que ninguém pesou? (Petrolina 03 e 04/03, Caruaru 03/03, Vitória nunca)
9. Como é estimado o custo do descarte? A sobra limpa custa R$ 13,50–14,00/kg fixo e o resto de prato fica sem custo.

## Proteínas

10. ★ De onde vêm os limites de perda de cada item (ficha técnica, fornecedor, histórico)?
11. Qual é o critério de `CRITICO_DESCONGELAMENTO`? O frango da ESC-03 (15% de degelo) é crítico, mas o peixe da HOSP-02 (20%) não.
12. Osso entra como rejeito (desperdício) ou como perda esperada do corte? A costela bovina tem 19% de rejeito.
13. Qual FC vale para o acém? Aparecem 1,25 / 1,28 / 1,39–1,40 / 1,47.

## Requisições D-1 e compras

14. ★ A data da requisição D-1 é o dia do pedido ou o dia de uso? 17 dos 18 lotes beneficiados não têm requisição.
15. A compra estimada já considera o fator de correção (peso bruto para chegar ao peso limpo)?
16. Por que o arroz da HOSP-02 foi entregue em parte (70 de 80) com 190 kg em estoque? O saldo é de qual estoque?

## CMV

17. Vale a meta de CMV de cada filial (32,5–35%) ou a do briefing (≤ 32%)?
18. Por que o consumo real nunca fica abaixo do previsto (20 de 20 registros)?
