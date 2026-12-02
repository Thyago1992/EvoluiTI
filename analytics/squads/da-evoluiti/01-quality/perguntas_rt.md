# Perguntas de negócio para a nutricionista RT

Saem da análise exploratória da Sprint 1 ([README](README.md)). Cada pergunta diz o que vimos nos dados e por que a resposta muda a análise. As marcadas com ★ travam a Sprint 2 e são as primeiras a levar. Há uma versão curta, para enviar no grupo, em [`perguntas_rt_grupo.md`](perguntas_rt_grupo.md).

## Antes de tudo

1. ★ **Quem valida cada base?** No cadastro, cada filial de PE tem uma RT diferente (5 nutricionistas). As unidades IND-01, HOSP-02 e ESC-03, de proteínas e requisições, não têm RT no dado. A quem levamos as perguntas de cada arquivo?

## Desperdício e temperatura (RDC 216)

2. ★ **Na Suape vale 60 °C ou 65 °C?** A Suape é cozinha satélite e recebe comida em Hot Box. Pela regra de 60 °C, 2 das 5 sobras estão em risco térmico. Pela de 65 °C (Hot Box), as 5 ficam abaixo, inclusive as 3 marcadas como "Conforme RDC 216" (61,5 a 63,0 °C).
3. **Em que momento a temperatura da sobra é medida?** No fim da distribuição, na hora do descarte ou na chegada da Hot Box? E a sobra limpa conforme é reaproveitada ou sempre descartada? Isso define se o custo registrado é perda de fato.
4. ★ **O resto-ingesta é calculado sobre refeições produzidas ou servidas?** A fórmula do KPI fala em refeições servidas, mas o arquivo divide pelas produzidas. Como sempre sobra comida sem servir, o índice real por pessoa tende a ser maior que o registrado.
5. **A meta de 35 g por refeição vale para todos os turnos e tipos de unidade?** A ceia da Suape (320 refeições) deu 56,9 g, o único valor com Z > 2. As 4 medições da Suape ficaram acima da meta (média de 45,9 g).
6. **As aparas de pré-preparo foram registradas a 17,9 e 18,2 °C.** Essa é a temperatura da carne ou do ambiente? Existe um tempo máximo de manipulação fora da refrigeração que devemos checar?
7. **Por que só a Cozinha Central Recife registra perda em pré-preparo?** As outras 3 filiais não têm nenhum registro desse tipo. É porque não fazem pré-preparo ou porque não pesam?
8. **Dia sem registro quer dizer que não houve descarte ou que ninguém pesou?** Exemplos: Petrolina não tem nada em 03 e 04/03, Caruaru não tem nada em 03/03, e Vitória não aparece em nenhum arquivo.
9. **Como o custo do descarte é estimado?** A sobra limpa usa um valor fixo de R$ 13,50 a R$ 14,00/kg, seja arroz, seja frango. A apara usa R$ 5,50/kg e o resto de prato fica sem custo. Devemos custear o resto-ingesta?

## Beneficiamento de proteínas

10. ★ **De onde vêm os limites de perda de cada item?** Ficha técnica, fornecedor ou histórico? Eles mudam de item para item (frango 25%, coxa 26%, asinha 15%, costela 35%). Precisamos saber se mudam por unidade ou por fornecedor.
11. **Qual é o critério de `CRITICO_DESCONGELAMENTO`?** O filé de frango da ESC-03 (05/11, perda no degelo de 15% do peso) foi classificado como crítico. Já o filé de peixe da HOSP-02 (05/11), que perdeu 20% no degelo, ficou só como "acima do limite".
12. **Osso entra como rejeito (desperdício) ou como perda esperada do corte?** O rejeito é 19% do peso na costela bovina e 14% na costela suína. Isso muda o quanto de "desperdício" atribuímos ao beneficiamento.
13. **Qual fator de correção vale para o acém?** Aparecem quatro valores: 1,25 na ficha técnica, 1,28 numa anotação do desperdício, 1,39 a 1,40 no consumo de março e 1,47 no beneficiamento de novembro.

## Requisições D-1 e compras

14. ★ **A data da requisição D-1 é o dia do pedido ou o dia de uso?** O filé de frango da IND-01 foi requisitado e beneficiado no mesmo dia (02/11). Além disso, 17 dos 18 lotes beneficiados não têm requisição. Todo beneficiamento deveria ter uma?
15. **A compra estimada já considera o fator de correção?** Ou seja: compra-se peso bruto suficiente para chegar ao peso limpo do cardápio? Exemplo: compra de 150 kg de filé de frango para a ESC-03, onde o FC observado variou de 1,20 a 1,54.
16. **Por que uma requisição é atendida em parte quando o estoque cobre o pedido?** No arroz da HOSP-02, havia 190 kg, foram pedidos 80 e entregues 70. E o saldo informado é de qual estoque? Na transferência de extrato de tomate, foram entregues 15 unidades com saldo de 12.

## Consumo e CMV

17. **Qual meta de CMV vale?** As filiais têm metas próprias de 32,5% a 35%, todas acima da meta do briefing (≤ 32%). Usamos a meta de cada filial ou a do briefing?
18. **Por que o consumo real nunca fica abaixo do previsto?** Nos 20 registros, o realizado foi maior que o orçado (de 1,7% a 20% a mais). A ficha técnica está subestimando o consumo ou só se registram os desvios para cima?
