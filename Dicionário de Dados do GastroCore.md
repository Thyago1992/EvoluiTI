# Diagnóstico do Modelo de Dados do GastroCore ERP

*Versão 0.4.0 · explicado em linguagem simples*

Responsável: Thyago (thyago.antonio) · 01/12/2026, revisado em 16/12/2026 com a base de 6 meses e o gastrocore_schema.json 2.2.0 · Projeto Integrador APONTI / CESIC Tecnologias

### Sumário

- 1. Para que serve este documento
- 2. Resumo em um minuto
- 3. Palavras que você vai encontrar
- 4. Como as tabelas se ligam
- 5. As 15 tabelas, campo a campo
- 6. Comparação com o documento de especificação (JSON)
- 7. Riscos para a análise e o que fazer
- 8. Perguntas para a CESIC

## 1. Para que serve este documento

O GastroCore é o sistema que a CESIC Tecnologias usa para administrar cozinhas industriais. Antes de analisar os dados, o time precisa saber o que cada informação significa e como as partes se conectam.

Este documento faz três coisas:

- Explica cada uma das 15 tabelas do sistema e cada um dos 211 campos (seção 5).
- Compara a estrutura real do banco de dados com o documento de especificação que a CESIC publicou (seção 6).
- Mostra como as tabelas se ligam umas às outras (seção 4).

Se você nunca trabalhou com banco de dados, comece pela seção 3: ela explica as palavras que aparecem no resto do texto.

## 2. Resumo em um minuto

- O sistema tem **15 tabelas** com **211 campos** no total.
- Quase tudo gira em torno de uma tabela: **kitchen_units** (as unidades, ou cozinhas). Nove tabelas estão ligadas a ela com proteção do sistema.
- Outras **7 ligações** (15 campos) existem só por combinação: o sistema não confere se o código apontado existe. Isso permite registros 'órfãos' (que apontam para algo que não existe).
- O documento de especificação (o arquivo JSON) **bate com o banco** em nomes de tabelas, identificadores, ligações e listas de valores aceitos. Ele só deixa de mencionar 23 campos secundários.
- Os **8 arquivos de dados (CSV)** da base de 6 meses (18/06 a 14/12/2026) seguem exatamente as colunas que o JSON 2.2.0 descreve. A correspondência entre as filiais (FIL-*) e as unidades do sistema (IND-01, HOSP-02, ESC-03) agora está no próprio cadastro de filiais.
- Os CSVs **não são cópias das tabelas** do banco: têm outros nomes de colunas e trazem informações que o banco não tem (refeições servidas, faturamento por turno). A ligação entre cada CSV e a tabela mais próxima está na seção 6.
- **14 campos de data ou hora** estão gravados como texto, o que exige conversão antes de qualquer cálculo com datas.
- Os dados de exemplo trazem **7 senhas escritas de forma legível**, apesar de o cabeçalho do schema.sql dizer que o seed foi sanitizado. A tabela de usuários não deve ir para relatórios.

| O que foi verificado | Resultado |
| --- | --- |
| Tabelas no banco × no arquivo de especificação (JSON) | 15 × 15, com os mesmos nomes |
| Identificador de cada tabela | As 15 têm um campo 'id' do tipo texto |
| Ligações protegidas no banco × no JSON | 9 × 9, idênticas (8 deixam o campo vazio e 1 apaga a linha se a unidade for excluída) |
| Listas de valores aceitos no banco × no JSON | 18 de 18 idênticas |
| Campos do JSON que não existem no banco | Nenhum |
| Campos do banco que o JSON não menciona | 23, em 9 tabelas |
| Datas e horas gravadas como texto | 14 campos, em 10 tabelas |
| Senhas legíveis nos dados de exemplo | 7, no campo password_hash da tabela app_users |
| Colunas dos 8 CSVs × JSON 2.2.0 | 8 de 8 idênticas, na mesma ordem |

> Fontes conferidas: schema.sql versão 0.4.0 (a 'planta' do banco, sem mudança na atualização), gastrocore_schema.json versão 2.2.0 (documento de especificação, atualizado em 16/12/2026), os 8 CSVs de 6 meses, as respostas da CESIC às dúvidas da turma e o Dicionário de Dados v0.4.0 (PDF), todos do Portal APONTI.

## 3. Palavras que você vai encontrar

### Termos de banco de dados

| Termo | O que significa |
| --- | --- |
| Banco de dados | O lugar onde o sistema guarda todas as informações, organizadas em tabelas. |
| Tabela | Um conjunto de informações sobre um mesmo assunto. Funciona como uma aba de planilha: por exemplo, a tabela de unidades. |
| Campo | Uma coluna da tabela. Exemplo: o campo 'name' guarda o nome da unidade. |
| Registro (linha) | Uma linha da tabela, com todos os campos de um item. Exemplo: a linha da unidade IND-01. |
| Identificador (chave primária, PK) | O campo que dá um código único a cada linha, como um CPF. Aqui é sempre o campo 'id'. |
| Ligação protegida (chave estrangeira, FK) | Um campo que aponta para uma linha de outra tabela, e o sistema confere se ela existe. Exemplo: 'unit_id' em ingredients aponta para uma unidade de kitchen_units. |
| Ligação sem proteção (ligação lógica) | Um campo que também aponta para outra tabela, mas o sistema não confere. Se alguém digitar um código errado, ele é aceito. |
| Registro órfão | Uma linha que aponta para algo que não existe. Exemplo: uma pesagem com o código de uma unidade que nunca foi cadastrada. |
| O que acontece ao excluir | Nas ligações protegidas, quando a unidade é excluída, o campo fica vazio (em 8 tabelas) ou a linha inteira é apagada junto (na fila da cozinha, kds_dish_status). |
| Campo obrigatório | Não pode ficar vazio. |
| Valores aceitos | Lista fechada de opções que o campo aceita. Exemplo: o tipo de unidade só pode ser industrial, hospitalar ou escolar. |
| Valor padrão | O valor que o sistema preenche sozinho quando ninguém informa outro. |
| Dados agrupados (JSON) | Um formato que guarda várias informações dentro de um único campo, como uma lista de lotes com número, validade e quantidade. |
| schema.sql | O arquivo que cria o banco de dados. É a 'planta' oficial das tabelas. |
| gastrocore_schema.json | O documento de especificação da CESIC que descreve as tabelas e os arquivos de exemplo. |
| CSV | Arquivo de planilha simples, em texto. A CESIC forneceu 8 CSVs com 6 meses de dados de exemplo (18/06 a 14/12/2026). |
| Camadas Silver e Gold | Etapas do tratamento de dados: na Silver os dados são limpos e conferidos; na Gold ficam prontos para análise e relatórios. |
| Permissão de acesso (RLS) | Regra que define quem pode ler ou alterar cada tabela. Nos dados de exemplo, qualquer pessoa pode ler e alterar as 15 tabelas. |

### Tipos de informação

| Tipo neste documento | Nome técnico | O que guarda |
| --- | --- | --- |
| Texto | text | Letras, números e símbolos, sem cálculo. |
| Número | numeric | Valores com ou sem casas decimais (peso, preço). |
| Número inteiro | integer | Números sem casas decimais (minutos). |
| Sim/Não | boolean | Verdadeiro ou falso. |
| Data e hora | timestamptz | Data e hora com fuso horário, prontas para cálculo. |
| Lista de textos | text[] | Vários textos num mesmo campo (lista de alérgenos). |
| Dados agrupados (JSON) | jsonb | Várias informações organizadas num mesmo campo. |

### Termos do negócio

| Termo | O que significa |
| --- | --- |
| Unidade | Cada cozinha ou refeitório atendido (fábrica, hospital, escola). |
| Pax | Pessoa atendida, ou seja, uma refeição servida. |
| CMV | Custo da comida usada (Custo da Mercadoria Vendida). Em %, é o custo dividido pelo faturamento. |
| Margem | Quanto sobra do faturamento depois de pagar o custo. |
| Fator de correção (FC) | Quanto se perde ao limpar um alimento: peso bruto ÷ peso limpo. FC 1,25 significa que, para ter 1 kg limpo, é preciso comprar 1,25 kg. |
| Fator de cocção | Quanto o alimento muda de peso ao cozinhar: peso pronto ÷ peso cru. |
| Ficha técnica | A receita padronizada, com ingredientes, rendimento e custo. |
| Sobra limpa | Comida pronta que não chegou a ser servida. |
| Resto-ingesto | Comida que volta nos pratos. Meta da CESIC: até 35 g por pessoa. |
| Pré-preparo | Cascas, aparas e partes retiradas antes de cozinhar. |
| Curva ABC | Ranking que mostra os poucos itens que respondem pela maior parte do custo. |
| PVPS | Primeiro que vence, primeiro que sai: usar antes o lote com validade mais curta. |
| Kardex | O histórico de entradas e saídas do estoque, como um extrato bancário. |
| KDS | A tela da cozinha que mostra o que precisa ser preparado e em que etapa está. |
| Hot Box | Caixa térmica usada para transportar comida quente. |
| RDC 216 | Norma da ANVISA com as regras de higiene para serviços de alimentação. |
| D-1 | Pedido feito na véspera do dia em que o insumo será usado. |
| RT | Responsável técnica: a nutricionista que responde pela unidade. |

## 4. Como as tabelas se ligam

O sistema funciona como uma estrela: a tabela de unidades (kitchen_units) fica no centro, e quase todas as outras dizem a qual unidade pertencem. Receitas, insumos e cardápio se ligam entre si, mas sem a proteção do sistema.

```mermaid
flowchart TB
  TS["technical_sheets<br/>receitas, sem unidade"]
  KU["kitchen_units<br/>unidades (centro do modelo)"]
  subgraph COM_UNIDADE["Tabelas com unit_id"]
    DMP["daily_menu_plans"]
    KDS["kds_dish_status"]
    TL["temperature_logs"]
    SR["stock_requisitions"]
    WR["waste_records<br/>unit_id sem proteção"]
    HB["hot_box_deliveries"]
    PQ["proposal_quotes"]
    PPL["protein_processing_logs"]
    ING["ingredients"]
    AU["app_users"]
  end
  SM["stock_movements<br/>histórico de estoque, sem unidade"]
  TC["tenant_configs<br/>sem ligação"]
  SH["system_heartbeat<br/>sem ligação"]
  COM_UNIDADE -->|"unit_id (9 protegidas)"| KU
  WR -.->|"unit_id (sem proteção)"| KU
  SR -.->|"target_unit_id"| KU
  DMP -.->|"8 listas de receitas"| TS
  KDS -.->|"recipe_id"| TS
  SR -.->|"menu_plan_id"| DMP
  PPL -.->|"ingredient_id"| ING
  SM -.->|"ingredient_id, batch_id"| ING
```

Linha contínua = ligação protegida. Linha tracejada = ligação sem proteção.

### Como ler o mapa

- Tudo o que está dentro da área cinza tem um campo unit_id, que aponta para a unidade.
- Linha contínua = ligação protegida: o sistema confere se o código existe.
- Linha tracejada = ligação sem proteção: o sistema aceita um código que não existe.
- A caixa laranja (waste_records) tem o campo de unidade obrigatório, mas sem proteção.
- tenant_configs e system_heartbeat não se ligam a nenhuma outra tabela.

### Todas as ligações

| Tabela de origem | Aponta para | Campo | Tipo de ligação |
| --- | --- | --- | --- |
| ingredients, daily_menu_plans, hot_box_deliveries, proposal_quotes, app_users, temperature_logs, protein_processing_logs | kitchen_units | unit_id | Protegida. Se a unidade for excluída, o campo fica vazio. |
| kds_dish_status | kitchen_units | unit_id | Protegida. Se a unidade for excluída, a linha é apagada junto. |
| stock_requisitions | kitchen_units | source_unit_id (quem pede) | Protegida. Se a unidade for excluída, o campo fica vazio. |
| stock_requisitions | kitchen_units | target_unit_id (quem recebe) | Sem proteção. |
| waste_records | kitchen_units | unit_id | Sem proteção, embora o campo seja obrigatório. |
| daily_menu_plans | technical_sheets | principais_ids … dietas_ids (8 listas de receitas) | Sem proteção. Um cardápio tem várias receitas e uma receita aparece em vários cardápios. |
| kds_dish_status | technical_sheets | recipe_id | Sem proteção. |
| stock_requisitions | daily_menu_plans | menu_plan_id | Sem proteção. |
| stock_movements | ingredients | ingredient_id e batch_id | Sem proteção. |
| protein_processing_logs | ingredients | ingredient_id | Sem proteção. |

Em todas elas, várias linhas de origem podem apontar para a mesma linha de destino (exemplo: muitas pesagens para a mesma unidade). A exceção são as listas de receitas do cardápio: um cardápio tem várias receitas e uma receita aparece em vários cardápios.

Alguns campos guardam só o nome de uma pessoa ou de um cliente, em texto: reported_by, user_name, requested_by e client_name. Eles não apontam para a tabela de usuários (app_users) nem para a de unidades.

## 5. As 15 tabelas, campo a campo

As tabelas estão agrupadas por assunto. Para cada uma há: o que ela guarda, um exemplo e a lista completa de campos. O nome técnico (em inglês) aparece primeiro, porque é assim que ele está no banco.

Colunas das tabelas de campos:

- **Campo**: nome técnico do campo.
- **O que é**: significado, regras, valores aceitos e valor padrão.
- **Tipo**: tipo de informação (seção 3).
- **Obrig.**: 'sim' se o campo não pode ficar vazio.
- **Ligação**: se é o identificador ou se aponta para outra tabela.
- **No JSON**: 'sim' se o campo aparece no documento de especificação da CESIC.

### Unidades

#### `kitchen_units` · Unidades (cozinhas)

**O que guarda:** A lista das cozinhas e refeitórios atendidos. É a tabela mais importante do sistema: quase todas as outras dizem a qual unidade cada registro pertence.

**Exemplo:** A unidade IND-01 (Fábrica Alpha) serve em média 550 refeições por dia, a R$ 14,50 cada. (Dado real dos dados de exemplo do sistema.)

**Ligações:** 9 tabelas apontam para cá com ligação protegida e 2 sem proteção (waste_records e o destino de stock_requisitions).

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único da unidade dentro do sistema (exemplo: unit-industrial). | Texto | sim | Identificador da linha | sim |
| `name` | Nome da unidade, como aparece nas telas. | Texto | sim | — | sim |
| `code` | Código usado pelas pessoas no dia a dia (IND-01, HOSP-02, ESC-03). O sistema não impede que dois códigos se repitam. | Texto | sim | — | sim |
| `type` | Tipo de cliente atendido. Define o estilo de cardápio e de dietas. Valores aceitos: industrial, hospitalar, escolar. | Texto | sim | — | sim |
| `address` | Endereço da unidade. | Texto | sim | — | sim |
| `manager_name` | Gerente ou nutricionista responsável técnica (RT). | Texto | sim | — | sim |
| `contact_email` | E-mail de contato da unidade. | Texto | sim | — | sim |
| `average_pax_per_day` | Média de refeições servidas por dia. Multiplicada pelo preço, dá o faturamento esperado. Se não informado: 0. | Número | sim | — | sim |
| `contract_price_per_pax` | Preço combinado em contrato por refeição, em reais. É a base para calcular o custo da comida em relação ao faturamento (CMV %) e a margem. Se não informado: 0. | Número | sim | — | sim |
| `status` | Situação da unidade. Só as unidades 'ativa' devem entrar nos números de operação. Valores aceitos: ativa, manutencao, inativa. Se não informado: ativa. | Texto | sim | — | sim |
| `created_at` | Data e hora em que a unidade foi cadastrada (preenchida automaticamente). Se não informado: data e hora atuais. | Data e hora | não | — | sim |

### Cardápio e receitas

#### `daily_menu_plans` · Cardápio planejado

**O que guarda:** O cardápio de cada unidade, por dia e por turno, com o número de refeições esperado e o preço combinado.

**Exemplo:** Unidade HOSP-02, almoço de segunda-feira: 320 refeições previstas, com um prato principal, arroz, feijão e salada. (Exemplo ilustrativo: a tabela ainda não tem dados.)

**Ligações:** unit_id → kitchen_units, protegida; principais_ids … dietas_ids (8 listas de receitas) → technical_sheets, sem proteção; stock_requisitions → daily_menu_plans, via menu_plan_id, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do cardápio do dia. É usado pelas requisições ao estoque para dizer a que cardápio se referem. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade do cardápio. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `date_str` | Data do cardápio, gravada como texto. Precisa ser convertida em data para cálculos. | Texto | sim | — | sim |
| `day_of_week` | Dia da semana, em texto (repete uma informação que já está na data). | Texto | sim | — | sim |
| `shift` | Turno (almoço, jantar, ceia). É texto livre e vem, por padrão, como 'Almoço' (com acento e maiúscula): precisa ser padronizado com os turnos das outras tabelas. Se não informado: Almoço. | Texto | sim | — | sim |
| `planned_pax` | Número de refeições previsto (pax = pessoa atendida). Base para medir o erro de previsão (previsto × real) e para pedir os insumos na véspera. Se não informado: 100. | Número | sim | — | sim |
| `price_per_pax_contracted` | Preço por refeição naquele dia, em reais. Base para calcular o custo da comida em % e a margem. Se não informado: 0. | Número | sim | — | sim |
| `principais_ids` | Receitas de prato principal do dia (lista de códigos de fichas técnicas). Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `guarnicoes_ids` | Receitas de guarnição do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `bases_ids` | Receitas de base do dia (arroz, feijão). Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `saladas_ids` | Receitas de salada do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `molhos_ids` | Receitas de molho do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `sobremesas_ids` | Receitas de sobremesa do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `bebidas_ids` | Receitas de bebida do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `dietas_ids` | Receitas de dietas especiais do dia. Se não informado: lista vazia. | Lista de textos | não | Liga a technical_sheets (sem proteção) | sim |
| `notes` | Observações do nutricionista. | Texto | não | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | não |

#### `technical_sheets` · Fichas técnicas (receitas)

**O que guarda:** As receitas padronizadas: quanto rendem, o tamanho da porção, os ingredientes, o custo por porção e o preço sugerido. Valem para todas as unidades.

**Exemplo:** Uma receita que rende 100 porções de 150 g. Se custar R$ 420 no total, cada porção custa R$ 4,20. (Exemplo ilustrativo: a tabela ainda não tem dados.)

**Ligações:** daily_menu_plans → technical_sheets, via principais_ids … dietas_ids (8 listas de receitas), sem proteção; kds_dish_status → technical_sheets, via recipe_id, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único da receita. É usado pelo cardápio e pela fila de produção para dizer qual receita será feita. | Texto | sim | Identificador da linha | sim |
| `title` | Nome da preparação. | Texto | sim | — | sim |
| `category` | Lugar da receita no cardápio (prato principal, guarnição, salada...). Corresponde às listas de receitas do cardápio. Valores aceitos: principal, guarnicao, salada, sobremesa, bebida, molho, lanche. | Texto | sim | — | sim |
| `target_audience` | Para quem a receita é indicada (exemplo: hospitalar, escolar). Se não informado: lista vazia. | Lista de textos | não | — | não |
| `dietary_tags` | Marcações de dieta (sem glúten, pouco sal...). Se não informado: lista vazia. | Lista de textos | não | — | sim |
| `yield_portions` | Quantas porções a receita rende. Se não informado: 1. | Número | sim | — | sim |
| `portion_size_grams` | Tamanho da porção, em gramas. Base para calcular quanto cada pessoa consome (per capita). Se não informado: 100. | Número | sim | — | sim |
| `preparation_time_min` | Tempo de preparo, em minutos. Serve de referência para medir o tempo real na cozinha. Se não informado: 30. | Número inteiro | sim | — | sim |
| `preparation_method` | Modo de preparo, passo a passo (procedimento padrão). | Texto | não | — | não |
| `cooking_factor` | Fator de cocção: peso depois de pronto ÷ peso cru. Não confundir com o fator de correção (FC), que mede a perda ao limpar o alimento. Se não informado: 1.0. | Número | sim | — | sim |
| `ingredients` | Lista de ingredientes da receita, com quantidade e fator de correção previsto (FC teórico), num formato agrupado (JSON). É de onde vem o FC esperado. Se não informado: lista vazia. | Dados agrupados (JSON) | sim | — | sim |
| `total_cost` | Custo total da receita, em reais. Se não informado: 0. | Número | sim | — | sim |
| `cost_per_portion` | Custo de uma porção: custo total ÷ número de porções. Se não informado: 0. | Número | sim | — | sim |
| `suggested_selling_price` | Preço sugerido por porção, em reais. Se não informado: 0. | Número | sim | — | sim |
| `margin_percent` | Margem de lucro desejada para a receita, em %. Se não informado: 40. | Número | sim | — | sim |
| `allergens_summary` | Resumo dos alérgenos da receita. Se não informado: lista vazia. | Lista de textos | não | — | sim |
| `allergens` | Repete o resumo de alérgenos e não aparece no arquivo de especificação (JSON). É preciso definir qual dos dois vale. Se não informado: lista vazia. | Lista de textos | não | — | não |
| `created_at` | Data e hora do cadastro. Se não informado: data e hora atuais. | Data e hora | não | — | não |

### Produção

#### `kds_dish_status` · Fila de produção da cozinha (KDS)

**O que guarda:** A tela da cozinha (KDS, sistema de exibição para a cozinha) que mostra cada preparação do cardápio e em que etapa ela está.

**Exemplo:** Uma preparação que começa às 9h10 e fica pronta às 10h05 levou 55 minutos. (Exemplo ilustrativo: a tabela ainda não tem dados.)

**Ligações:** unit_id → kitchen_units, protegida; recipe_id → technical_sheets, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade. Se a unidade for excluída, todo o histórico da fila dela é apagado junto. | Texto | não | Liga a kitchen_units (protegida; apaga junto) | sim |
| `date_str` | Data, gravada como texto. | Texto | sim | — | sim |
| `shift` | Turno. | Texto | sim | — | sim |
| `recipe_id` | Receita que está sendo preparada. O sistema não confere se a receita existe. | Texto | sim | Liga a technical_sheets (sem proteção) | sim |
| `status` | Etapa: a iniciar → preparando → pronto. Valores aceitos: a_iniciar, preparando, pronto. Se não informado: a_iniciar. | Texto | sim | — | sim |
| `started_at` | Hora em que o preparo começou. | Data e hora | não | — | sim |
| `completed_at` | Hora em que ficou pronto. Tempo de preparo = fim − início; o fim não pode ser antes do início. | Data e hora | não | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

### Desperdício e temperatura

#### `waste_records` · Pesagens de desperdício

**O que guarda:** Cada vez que comida descartada é pesada na balança. Separa três tipos: sobra limpa (comida pronta que não foi servida), resto-ingesto (o que volta nos pratos) e pré-preparo (cascas e aparas). Também calcula quanto isso custou.

**Exemplo:** Almoço de 18/06 em Recife: 55,8 kg de resto nos pratos para 1.801 refeições servidas = 31 g por pessoa, dentro da meta de 35 g. (Dado real do CSV de desperdício.)

**Ligações:** unit_id → kitchen_units, sem proteção, embora o campo seja obrigatório.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único da pesagem. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade onde a pesagem foi feita. É obrigatório, mas o sistema não confere se a unidade existe: aceita um código errado. | Texto | sim | Liga a kitchen_units (sem proteção) | sim |
| `timestamp` | Data e hora da pesagem, gravadas como texto. Precisam ser convertidas para cálculos. | Texto | sim | — | sim |
| `period` | Turno da pesagem (almoço, jantar, ceia). Texto livre. | Texto | sim | — | sim |
| `operation_type` | Tipo de operação da unidade no momento da pesagem. Texto livre. | Texto | sim | — | sim |
| `unit_name` | Nome da unidade, copiado no registro (repete o que já está na tabela de unidades). | Texto | sim | — | sim |
| `category` | Tipo de descarte. Resto por pessoa = peso do resto-ingesto ÷ número de refeições SERVIDAS (meta: até 35 g, regra da CESIC). Esta tabela não tem o número de refeições: nos CSVs ele vem em refeicoes_servidas_pax e no cardápio (pax_servido). Valores aceitos: pre_preparo, sobra_limpa, resto_ingesto. | Texto | sim | — | sim |
| `item_or_recipe_name` | Nome da preparação ou do insumo descartado, em texto (não aponta para as fichas técnicas). | Texto | sim | — | sim |
| `weight_kg` | Peso descartado, em kg. Deve ser maior que zero. | Número | sim | — | sim |
| `gastronorm_count` | Quantas cubas (recipientes padrão de cozinha industrial, GN) foram pesadas. | Número | não | — | sim |
| `weight_per_gastronorm_kg` | Peso médio por cuba, em kg. | Número | não | — | sim |
| `food_group` | Grupo alimentar do que foi descartado. | Texto | não | — | sim |
| `estimated_cost_per_kg` | Custo estimado de cada quilo descartado, em reais. | Número | sim | — | sim |
| `total_loss_brl` | Prejuízo em reais. Regra: peso × custo por quilo. | Número | sim | — | sim |
| `reason` | Motivo informado para o descarte. | Texto | sim | — | sim |
| `reported_by` | Quem registrou. É só o nome, não se liga à tabela de usuários. | Texto | sim | — | sim |
| `action_taken` | O que foi feito para corrigir. | Texto | não | — | sim |
| `created_at` | Data e hora em que o registro foi gravado. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

#### `temperature_logs` · Medições de temperatura

**O que guarda:** As medições de temperatura de equipamentos quentes (balcão térmico) e frios (câmaras), exigidas pela norma sanitária da ANVISA (RDC 216).

**Exemplo:** Um balcão quente medido a 62 °C está dentro da regra; a 58 °C estaria fora. (Exemplo ilustrativo da regra.)

**Ligações:** unit_id → kitchen_units, protegida.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único da medição. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `equipment` | Equipamento medido (balcão térmico, câmara fria...). | Texto | sim | — | sim |
| `equipment_type` | Define a regra: quente = 60 °C ou mais; frio = até 4 °C (carnes) ou até 5 °C (hortifrúti). Valores aceitos: quente, frio. Se não informado: quente. | Texto | não | — | sim |
| `temperature` | Temperatura medida, em °C. | Número | sim | — | sim |
| `is_compliant` | Se a medição está dentro da regra, como o aplicativo gravou. Para auditar, recalcular pela regra do tipo de equipamento. | Sim/Não | sim | — | sim |
| `time_str` | Hora da medição, gravada como texto. | Texto | sim | — | sim |
| `shift` | Turno da medição. | Texto | sim | — | sim |
| `recorded_at` | Data e hora em que a medição foi gravada. É esta que deve ser usada como data da medição. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

#### `hot_box_deliveries` · Transporte de comida quente (Hot Box)

**O que guarda:** As entregas de comida em caixas térmicas para outras cozinhas e clientes, com a temperatura na saída e na chegada.

**Exemplo:** Em 23/06, a expedição em Hot Box para Suape, com 49 minutos de rota, foi aferida a 58,2 °C, abaixo do mínimo de 65 °C; a ação foi reaquecer ou descartar. (Dado real do CSV de termometria.)

**Ligações:** unit_id → kitchen_units, protegida.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único da entrega. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade que enviou a comida. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `client_name` | Cliente ou unidade que recebe, em texto (não aponta para a tabela de unidades). | Texto | sim | — | sim |
| `vehicle_plate` | Placa do veículo. | Texto | sim | — | sim |
| `driver_name` | Nome do motorista. | Texto | sim | — | sim |
| `departure_time` | Horário de saída, gravado como texto. | Texto | sim | — | sim |
| `arrival_time_estimated` | Horário previsto de chegada, gravado como texto. Não existe campo para o horário real de chegada. | Texto | sim | — | sim |
| `dispatch_temp_celsius` | Temperatura na saída, em °C. Meta: 65 °C ou mais. | Número | sim | — | sim |
| `arrival_temp_celsius` | Temperatura na chegada, em °C. Abaixo de 60 °C, a comida saiu da faixa segura. | Número | não | — | sim |
| `status` | Situação da entrega. 'nao_conforme' = problema de temperatura ou de entrega. É digitada, não calculada a partir das temperaturas. Valores aceitos: em_preparo, em_transito, entregue, nao_conforme. Se não informado: em_preparo. | Texto | sim | — | sim |
| `boxes_count` | Número de caixas térmicas. Se não informado: 1. | Número | sim | — | sim |
| `seal_number` | Número do lacre, para rastrear a entrega. | Texto | sim | — | sim |
| `pax_count` | Número de refeições transportadas. Se não informado: 1. | Número | sim | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | não |

### Estoque e compras

#### `ingredients` · Insumos e estoque

**O que guarda:** Tudo o que é comprado e guardado: alimentos, descartáveis, produtos de limpeza, utensílios e equipamentos. Guarda quanto tem em estoque, quanto custa e os lotes.

**Exemplo:** Arroz parboilizado na Cozinha Central Recife (lote L26-106-A): 132 kg a R$ 6,10 o quilo, validade 26/02/2027. (Dado real do CSV de estoque por lote.)

**Ligações:** unit_id → kitchen_units, protegida; stock_movements → ingredients, via ingredient_id e batch_id, sem proteção; protein_processing_logs → ingredients, via ingredient_id, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do insumo. | Texto | sim | Identificador da linha | sim |
| `unit_id` | A qual unidade pertence esse estoque. Vazio = estoque central, ou a unidade foi excluída. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `name` | Nome comercial do insumo. | Texto | sim | — | sim |
| `item_type` | Separa o que é alimento (entra no custo da comida) do que não é: descartáveis, limpeza, utensílios e equipamentos. Valores aceitos: alimento, descartavel, higiene, utensilio, equipamento. Se não informado: alimento. | Texto | não | — | sim |
| `category` | Categoria do insumo (proteínas, hortifrúti, secos...). É texto livre, então precisa ser padronizada antes de ranquear os insumos mais caros (Curva ABC). | Texto | sim | — | sim |
| `unit` | Unidade de medida. 'l' e 'L' aparecem como opções diferentes, mas significam a mesma coisa (litro). Valores aceitos: kg, g, l, L, ml, un, cx, pct, rolo. | Texto | sim | — | sim |
| `current_stock` | Quantidade em estoque agora. Deve ser igual ao saldo final do último movimento registrado no histórico de estoque (stock_movements). Se não informado: 0. | Número | sim | — | sim |
| `min_stock` | Estoque mínimo. Quando o estoque atual fica igual ou abaixo dele, falta produto (situação 'baixo'). Se não informado: 0. | Número | sim | — | sim |
| `unit_cost` | Quanto custa cada unidade de medida, em reais. Base para o custo da comida e para o ranking de insumos (Curva ABC). Se não informado: 0. | Número | sim | — | sim |
| `supplier` | Fornecedor principal. | Texto | sim | — | sim |
| `brand` | Marca do lote atual. | Texto | não | — | sim |
| `barcode` | Código de barras do produto. | Texto | não | — | não |
| `lot_number` | Número do lote atual. A lista completa de lotes fica em 'batches'. | Texto | não | — | sim |
| `expiration_date` | Validade do lote atual, gravada como texto. Regra 'primeiro que vence, primeiro que sai' (PVPS): lote vencido não conta como estoque utilizável. | Texto | não | — | sim |
| `status` | Situação do estoque: baixo (no mínimo ou abaixo), vencendo ou vencido. É digitada, não calculada pelo sistema: precisa ser conferida com o saldo e a validade. Valores aceitos: normal, baixo, vencendo, vencido. Se não informado: normal. | Texto | não | — | sim |
| `allergens` | Lista de alérgenos do insumo (glúten, lactose...). Alimenta o resumo de alérgenos das receitas. Se não informado: lista vazia. | Lista de textos | não | — | sim |
| `location` | Onde o insumo fica guardado (câmara fria, prateleira...). | Texto | não | — | não |
| `batches` | Lista de lotes, com número, validade e quantidade, guardada num formato agrupado (JSON). É dela que sai o estoque utilizável para prever compras. Se não informado: lista vazia. | Dados agrupados (JSON) | não | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

#### `stock_movements` · Histórico de estoque (Kardex)

**O que guarda:** Cada entrada, saída, perda ou ajuste de estoque, com o saldo antes e depois. É o 'extrato bancário' do estoque.

**Exemplo:** Uma saída de 40 kg de filé de frango com saldo anterior de 110 kg deixa o saldo em 70 kg. (Exemplo ilustrativo: a tabela ainda não tem dados.)

**Ligações:** ingredient_id e batch_id → ingredients, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do movimento. | Texto | sim | Identificador da linha | sim |
| `ingredient_id` | Insumo movimentado. É obrigatório, mas o sistema não confere se o insumo existe. | Texto | sim | Liga a ingredients (sem proteção) | sim |
| `ingredient_name` | Nome do insumo, copiado (repete o que já está na tabela de insumos). | Texto | sim | — | sim |
| `batch_id` | Lote movimentado, dentro da lista de lotes do insumo. | Texto | não | Liga a ingredients (lista de lotes) (sem proteção) | sim |
| `lot_number` | Número do lote. | Texto | não | — | sim |
| `brand` | Marca do lote. | Texto | não | — | sim |
| `type` | Tipo de movimento. As perdas entram no prejuízo do estoque. Valores aceitos: entrada, saida, perda, ajuste. | Texto | sim | — | sim |
| `quantity` | Quantidade movimentada (sempre positiva). | Número | sim | — | sim |
| `unit` | Unidade de medida. Aqui o sistema não limita as opções, ao contrário da tabela de insumos. | Texto | sim | — | sim |
| `unit_cost` | Custo de cada unidade no momento do movimento, em reais. | Número | não | — | sim |
| `total_cost` | Custo total. Regra: quantidade × custo unitário. | Número | não | — | sim |
| `previous_stock` | Saldo antes do movimento. | Número | sim | — | sim |
| `new_stock` | Saldo depois. Regra: saldo anterior mais ou menos a quantidade, conforme o tipo. | Número | sim | — | sim |
| `reason` | Motivo (requisição, nota fiscal, quebra...). | Texto | sim | — | sim |
| `document_number` | Documento de origem (nota fiscal eletrônica, código da requisição). | Texto | não | — | sim |
| `timestamp` | Data e hora do movimento, gravadas como texto. | Texto | sim | — | sim |
| `user_name` | Quem fez o movimento. É só o nome, não se liga à tabela de usuários. | Texto | sim | — | sim |
| `created_at` | Data e hora em que o registro foi gravado. Se não informado: data e hora atuais. | Data e hora | não | — | não |

#### `protein_processing_logs` · Açougue: limpeza das carnes

**O que guarda:** O que acontece com cada lote de carne no açougue: peso ao chegar, perda ao descongelar, aparas, partes descartadas e peso final limpo. Daí sai o fator de correção real (FC), que mostra quanto se perde.

**Exemplo:** Acém na Cozinha Central Recife (IND-01) em 18/06: 36,99 kg brutos viraram 25,79 kg limpos. Perda de 30,3%, acima do limite de 30%. FC real = 36,99 ÷ 25,79 = 1,43. (Dado real do CSV do açougue.)

**Ligações:** unit_id → kitchen_units, protegida; ingredient_id → ingredients, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do processamento. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade do açougue. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `unit_name` | Nome da unidade, copiado (repete o que já está na tabela de unidades). | Texto | sim | — | não |
| `date_str` | Data, gravada como texto. | Texto | sim | — | sim |
| `month_ref` | Mês de referência (ano-mês), gravado como texto. | Texto | sim | — | sim |
| `category` | Tipo de carne. Valores aceitos: bovino, aves, suino, peixe, embutidos, miudos. | Texto | sim | — | sim |
| `ingredient_id` | Insumo processado. O sistema não confere se o insumo existe. | Texto | não | Liga a ingredients (sem proteção) | sim |
| `item_name` | Corte de carne processado. | Texto | sim | — | sim |
| `supplier` | Fornecedor do lote. | Texto | não | — | não |
| `lot_number` | Número do lote. | Texto | não | — | não |
| `gross_weight_kg` | Peso bruto (PB), como chegou. Regra: peso bruto sempre maior ou igual ao peso limpo. | Número | sim | — | sim |
| `thawed_weight_kg` | Peso depois de descongelar. Vazio para carnes resfriadas. Perda no descongelamento = peso bruto − este peso. | Número | não | — | sim |
| `trim_loss_kg` | Aparas retiradas (gordura, nervos). Se não informado: 0. | Número | sim | — | sim |
| `reject_loss_kg` | Partes descartadas por estarem impróprias. Se não informado: 0. | Número | sim | — | sim |
| `net_weight_kg` | Peso limpo (PL), pronto para usar. | Número | sim | — | sim |
| `total_loss_kg` | Perda total. Regra: peso bruto − peso limpo = descongelamento + aparas + descarte. | Número | sim | — | sim |
| `loss_percent` | Perda em %. Regra: perda total ÷ peso bruto × 100. | Número | sim | — | sim |
| `actual_correction_factor` | Fator de correção real (FC) = peso bruto ÷ peso limpo. Nunca pode ser menor que 1,00 e é comparado com o FC previsto na receita. | Número | sim | — | sim |
| `max_allowed_loss_percent` | Perda máxima aceita para o corte, em %. Se não informado: 15. | Número | sim | — | sim |
| `status` | 'dentro_da_meta' se a perda ficou até o limite; senão, 'acima_do_limite'. Valores aceitos: dentro_da_meta, acima_do_limite. | Texto | sim | — | sim |
| `operator_name` | Açougueiro responsável. | Texto | sim | — | sim |
| `notes` | Observações. | Texto | não | — | não |
| `created_at` | Data e hora em que o registro foi gravado. Se não informado: data e hora atuais. | Data e hora | não | — | não |

#### `stock_requisitions` · Pedidos ao estoque e de compra

**O que guarda:** Os pedidos de insumos: pedido ao estoque na véspera do cardápio (D-1), transferência entre unidades ou pedido de compra. Os itens de cada pedido ficam num formato agrupado (JSON).

**Exemplo:** Em 25/07, a Unidade Polo Caruaru (ESC-03) pediu 34,5 kg de açúcar cristal ao estoque para o almoço e recebeu tudo. (Dado real do CSV de requisições.)

**Ligações:** source_unit_id (quem pede) → kitchen_units, protegida; target_unit_id (quem recebe) → kitchen_units, sem proteção; menu_plan_id → daily_menu_plans, sem proteção.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único. | Texto | sim | Identificador da linha | sim |
| `code` | Código do pedido usado pelas pessoas. | Texto | sim | — | sim |
| `kind` | Tipo de pedido. Valores aceitos: requisicao_d1, transferencia, solicitacao_compra. | Texto | sim | — | sim |
| `status` | Etapa: pendente → separada → parcialmente devolvida ou concluída. Valores aceitos: pendente, separada, parcial_devolvida, concluida. Se não informado: pendente. | Texto | sim | — | sim |
| `source_unit_id` | Unidade que fez o pedido. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `source_unit_name` | Nome da unidade que pediu, copiado (repetido). | Texto | sim | — | não |
| `target_unit_id` | Unidade que recebe, nas transferências. O sistema não confere se essa unidade existe. | Texto | não | Liga a kitchen_units (sem proteção) | sim |
| `target_unit_name` | Nome da unidade que recebe, copiado (repetido). | Texto | não | — | não |
| `target_date_str` | Data em que os insumos serão usados, gravada como texto (D-1 = pedido feito na véspera). | Texto | sim | — | sim |
| `menu_plan_id` | Cardápio que originou o pedido. O sistema não confere se o cardápio existe. | Texto | não | Liga a daily_menu_plans (sem proteção) | sim |
| `requested_by` | Quem pediu (nome). | Texto | sim | — | sim |
| `approved_by` | Quem aprovou (nome). | Texto | não | — | não |
| `separated_at` | Quando o pedido foi separado, gravado como texto. | Texto | não | — | não |
| `returned_at` | Quando houve devolução, gravado como texto. | Texto | não | — | não |
| `notes` | Observações. | Texto | não | — | não |
| `items` | Lista de itens: insumo, quantidade pedida, separada e devolvida (formato agrupado, JSON). Se não informado: lista vazia. | Dados agrupados (JSON) | sim | — | sim |
| `total_estimated_cost` | Valor estimado do pedido, em reais. Regra: soma de quantidade × custo de cada item. Se não informado: 0. | Número | sim | — | sim |
| `created_at` | Data e hora de criação. Se não informado: data e hora atuais. | Data e hora | não | — | não |

### Comercial

#### `proposal_quotes` · Orçamentos comerciais

**O que guarda:** Os orçamentos de eventos e contratos, com a divisão dos custos e a margem desejada.

**Exemplo:** Um coffee break para 50 pessoas com margem de 40%, que são os valores que o sistema preenche sozinho quando ninguém informa outros. (Exemplo ilustrativo.)

**Ligações:** unit_id → kitchen_units, protegida.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do orçamento. | Texto | sim | Identificador da linha | sim |
| `unit_id` | Unidade que vai preparar a comida. | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `client_name` | Cliente. | Texto | sim | — | sim |
| `event_type` | Tipo de evento ou contrato. Valores aceitos: coffee_break, almoco_corporativo, coquetel, contrato_mensal. | Texto | sim | — | sim |
| `event_date` | Data do evento, gravada como texto. | Texto | sim | — | sim |
| `pax` | Número de pessoas atendidas. Se não informado: 50. | Número | sim | — | sim |
| `raw_food_cost` | Custo dos alimentos, em reais. Se não informado: 0. | Número | sim | — | sim |
| `disposables_cost` | Custo dos descartáveis, em reais. Se não informado: 0. | Número | sim | — | sim |
| `staff_cost` | Custo da equipe, em reais. Se não informado: 0. | Número | sim | — | sim |
| `logistics_cost` | Custo de transporte, em reais. Se não informado: 0. | Número | sim | — | sim |
| `target_margin_percent` | Margem de lucro desejada, em %. Se não informado: 40. | Número | sim | — | sim |
| `final_price_per_pax` | Preço final por pessoa, em reais. Se não informado: 0. | Número | sim | — | sim |
| `total_proposal_value` | Valor total. Regra: preço por pessoa × número de pessoas. Se não informado: 0. | Número | sim | — | sim |
| `status` | Situação do orçamento. Só o 'aprovada' vira faturamento. Valores aceitos: rascunho, enviada, aprovada, recusada. Se não informado: rascunho. | Texto | sim | — | sim |
| `items_included` | Lista dos itens incluídos no orçamento. Se não informado: lista vazia. | Lista de textos | não | — | sim |
| `created_at` | Data e hora de criação. Se não informado: data e hora atuais. | Data e hora | não | — | não |

### Usuários e configuração

#### `app_users` · Usuários do sistema

**O que guarda:** As pessoas que acessam o sistema, o que cada uma pode fazer (perfil) e a senha curta (PIN) usada na tela da cozinha.

**Exemplo:** Rafael Costa, perfil estoquista, da unidade IND-01, com PIN de 4 números. (Dado real dos dados de exemplo do sistema.)

**Ligações:** unit_id → kitchen_units, protegida.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único do usuário. | Texto | sim | Identificador da linha | sim |
| `email` | E-mail usado para entrar no sistema. Não pode se repetir. | Texto | sim | Não pode repetir | sim |
| `full_name` | Nome completo. | Texto | sim | — | sim |
| `role` | Perfil de acesso, que define o que a pessoa pode ver e fazer (7 perfis). Valores aceitos: admin, gerente, nutricionista, cozinheiro, estoquista, financeiro, atendente. | Texto | sim | — | sim |
| `unit_id` | Unidade do usuário. Vazio = acesso a todas (administrador, financeiro). | Texto | não | Liga a kitchen_units (protegida; fica vazio) | sim |
| `pin` | Senha de 4 números para a tela da cozinha. O sistema não confere se tem 4 números nem se repete. | Texto | não | — | sim |
| `password_hash` | Deveria guardar a senha embaralhada (hash), impossível de ler. Nos dados de exemplo, 7 senhas estão escritas de forma legível. Nunca levar para relatórios. | Texto | não | — | não |
| `created_at` | Data e hora de criação. Se não informado: data e hora atuais. | Data e hora | não | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

#### `tenant_configs` · Configuração da empresa cliente

**O que guarda:** Os dados da empresa que usa o sistema (o 'inquilino', ou tenant) e a aparência do sistema com a marca dela. Tem uma linha só.

**Exemplo:** Bondegusto Alimentação & Serviços Ltda, cor verde (#059669) nas telas, plano 'pro'. (Dado real dos dados de exemplo do sistema.)

**Ligações:** Nenhuma: não aponta para outras tabelas e nenhuma aponta para ela.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código da empresa cliente. Nenhuma outra tabela aponta para ele: o sistema atende uma empresa por banco de dados. Se não informado: default_tenant. | Texto | sim | Identificador da linha | sim |
| `company_name` | Razão social (Bondegusto Alimentação & Serviços Ltda). | Texto | sim | — | sim |
| `trading_name` | Nome fantasia. | Texto | sim | — | sim |
| `cnpj` | CNPJ da empresa, com pontuação. | Texto | sim | — | sim |
| `primary_color` | Cor da marca usada nas telas. Se não informado: #059669. | Texto | sim | — | sim |
| `active_plan` | Plano contratado do sistema. Se não informado: pro. | Texto | sim | — | sim |
| `enabled_modules` | Quais módulos do sistema estão ligados, num formato agrupado (JSON) de sim/não. | Dados agrupados (JSON) | não | — | sim |
| `updated_at` | Data e hora da última alteração. Se não informado: data e hora atuais. | Data e hora | não | — | sim |

### Técnica

#### `system_heartbeat` · Sinal de funcionamento

**O que guarda:** Um registro técnico: um robô (GitHub Actions) envia um sinal de tempos em tempos para o banco de dados gratuito (Supabase) não 'dormir'. Não entra nas análises.

**Exemplo:** Uma linha por ambiente, com a data e a hora do último sinal recebido. (Exemplo ilustrativo.)

**Ligações:** Nenhuma: não aponta para outras tabelas e nenhuma aponta para ela.

| Campo | O que é | Tipo | Obrig. | Ligação | No JSON |
| --- | --- | --- | --- | --- | --- |
| `id` | Código único. | Texto | sim | Identificador da linha | sim |
| `environment` | Ambiente (hml = testes, prd = produção). | Texto | sim | — | sim |
| `last_ping_at` | Data e hora do último sinal. Se não informado: data e hora atuais. | Data e hora | sim | — | sim |
| `source` | Quem enviou o sinal. Se não informado: github-actions. | Texto | sim | — | sim |

## 6. Comparação com o documento de especificação (JSON)

O documento de especificação (gastrocore_schema.json, versão 2.2.0) está de acordo com o banco de dados: mesmas tabelas, mesmos identificadores, mesmas ligações protegidas e mesmas listas de valores aceitos. A parte que descreve o banco não mudou da versão 2.1.0 para a 2.2.0. Ele não cita nenhum campo inexistente. Só deixa de mencionar 23 campos secundários, a maioria datas de registro, nomes copiados e observações.

A versão 2.2.0 também passou a descrever 8 CSVs de 6 meses, regras de negócio e os indicadores oficiais. Os 8 arquivos recebidos batem com essa descrição. As diferenças que restam estão entre os CSVs e as tabelas do banco.

### Tabela por tabela

| Tabela | Campos no banco | Campos no JSON | Campos do banco que o JSON não cita | Ligações | Valores aceitos |
| --- | --- | --- | --- | --- | --- |
| kitchen_units | 11 | 11 | — | — | 2 de 2 iguais |
| ingredients | 19 | 17 | barcode, location | iguais | 3 de 3 iguais |
| technical_sheets | 18 | 14 | target_audience, preparation_method, allergens, created_at | — | 1 de 1 igual |
| daily_menu_plans | 17 | 16 | updated_at | iguais | — |
| waste_records | 18 | 18 | — | nenhuma nos dois | 1 de 1 igual |
| hot_box_deliveries | 14 | 13 | updated_at | iguais | 1 de 1 igual |
| proposal_quotes | 16 | 15 | created_at | iguais | 2 de 2 iguais |
| tenant_configs | 8 | 8 | — | — | — |
| app_users | 9 | 8 | password_hash (omissão correta: senha não deve circular) | iguais | 1 de 1 igual |
| temperature_logs | 9 | 9 | — | iguais | 1 de 1 igual |
| stock_movements | 18 | 17 | created_at | nenhuma nos dois | 1 de 1 igual |
| kds_dish_status | 9 | 9 | — | iguais | 1 de 1 igual |
| system_heartbeat | 4 | 4 | — | — | — |
| protein_processing_logs | 23 | 18 | unit_name, supplier, lot_number, notes, created_at | iguais | 2 de 2 iguais |
| stock_requisitions | 18 | 11 | source_unit_name, target_unit_name, approved_by, separated_at, returned_at, notes, created_at | iguais | 2 de 2 iguais |
| Total | 211 | 188 | 23 | 9 de 9 | 18 de 18 |

### Os 8 CSVs × o JSON 2.2.0 × as tabelas do banco

> Nome dos arquivos sem o prefixo gastrocore_ e a extensão .csv.

| CSV | Linhas | Colunas × JSON | Tabela do banco mais próxima | O que o CSV tem a mais ou a menos |
| --- | --- | --- | --- | --- |
| filiais_pe | 5 | 15 de 15 iguais | kitchen_units | Cadastro de filiais (FIL-*) com a correspondência para IND-01, HOSP-02 e ESC-03, segmento, preço por pax e Hot Box. O banco só tem as 3 unidades IND/HOSP/ESC. |
| desperdicio_rdc216 | 4.864 | 20 de 20 iguais | waste_records | Tem refeições produzidas e servidas, prato, causa padronizada e transporte; o banco não tem o número de refeições. |
| consumo_cmv | 8.644 | 21 de 21 iguais | nenhuma (o banco não guarda CMV por insumo) | CMV orçado × realizado por insumo e turno, faturamento do turno e CMV %. |
| cardapios_faturamento | 2.162 | 22 de 22 iguais | daily_menu_plans | Pratos em texto (o banco usa códigos de fichas técnicas), pax previsto e servido, faturamento, CMV %, margem e semáforos. |
| processamento_proteinas | 438 | 19 de 19 iguais | protein_processing_logs | Mesmo assunto, com nomes de colunas em português; o status inclui CRITICO_DESCONGELAMENTO, que o banco não aceita. |
| requisicoes_compras | 438 | 19 de 19 iguais | stock_requisitions | Uma linha por item (o banco guarda os itens numa lista JSON); não tem o código do pedido nem a unidade de destino. |
| estoque_lotes | 130 | 18 de 18 iguais | ingredients (lista de lotes) | Um lote por linha, com fornecedor, validade, dias para vencer e status FEFO. |
| termometria_rdc216 | 4.143 | 15 de 15 iguais | temperature_logs e hot_box_deliveries | Junta balcão, câmaras e Hot Box num arquivo só, com tempo de rota e ação corretiva. |

> O número de linhas do JSON conta as linhas duplicadas que vieram nos arquivos (17 no total). Sem elas, a base tem 4.860 pesagens, 8.640 registros de CMV e 2.160 cardápios (5 filiais × 180 dias × os turnos de cada filial).

### Outras diferenças encontradas

| Onde | O que existe de verdade | O que o JSON ou a CESIC diz | Impacto e o que fazer |
| --- | --- | --- | --- |
| Unidades do banco × filiais dos CSVs | 5 filiais (FIL-*) para 3 unidades: Recife, Suape e Vitória → IND-01; Caruaru → ESC-03; Petrolina → HOSP-02 | Mapeamento oficial em regras_negocio_esclarecimentos e nas colunas codigo_erp_unidade e segmento_uan | Resolvido. Cruzar os CSVs por id_filial; usar codigo_erp_unidade só para ligar ao banco. |
| Nomes das unidades | 'Unidade Industrial Metalmecânica (Fábrica Alpha)' no banco; 'Cozinha Central Recife Antigo' nos CSVs | 'Fábrica Alpha' etc. | Baixo. Cruzar sempre pelo id ou pelo código, nunca pelo nome. |
| Valores dos CSVs × valores aceitos pelo banco | BOVINA, Sobra Limpa (Nao Distribuida), requisicao_estoque, CRITICO_DESCONGELAMENTO, GL | O banco aceita bovino, sobra_limpa, requisicao_d1, só 2 status e não aceita galão | Médio. Converter na carga (tabela de conversão da base tratada). |
| Nota fiscal eletrônica (NF-e) | O cabeçalho do schema.sql cita 'XML NF-e', mas não há tabela de notas fiscais | Não cita | Médio. A NF-e só aparece no campo document_number do histórico de estoque. |
| Segurança do seed | 7 senhas legíveis em app_users.password_hash e acesso público às 15 tabelas | Cabeçalho do schema.sql: 'seed sanitizado sem credenciais administrativas' | Alto. Nunca levar app_users para bases ou relatórios; avisar a CESIC. |
| Versão | Banco na versão 0.4.0 | Arquivo na versão 2.2.0, descrevendo o banco 0.4.0 | Nenhum. |

O Dicionário de Dados da CESIC (PDF) mostra as mesmas ligações protegidas do banco: waste_records e stock_movements aparecem só com o identificador, e stock_requisitions aparece com a ligação no campo source_unit_id.

## 7. Riscos para a análise e o que fazer

Nenhum destes riscos impede a análise. Mas cada um pede uma regra de limpeza na etapa Silver, antes de os dados irem para os relatórios (Gold).

| # | Risco | Onde está | O que fazer |
| --- | --- | --- | --- |
| 1 | Ligações sem proteção aceitam registros órfãos | 15 campos em 6 tabelas (seção 4) | Conferir, em cada ligação, se todo código aponta para algo que existe (meta: zero órfãos). |
| 2 | Datas e horas gravadas como texto | 14 campos em 10 tabelas | Converter para data ou data e hora e separar o que não converter. |
| 3 | A tabela de pesagens do banco não tem o número de refeições | waste_records | Usar as refeições SERVIDAS dos CSVs (refeicoes_servidas_pax ou pax_servido do cardápio), como manda a CESIC: resto g/pax = peso do resto ÷ refeições servidas. |
| 4 | Turno escrito de formas diferentes | 4 tabelas (shift, period) e 5 CSVs ('Almoco', '  almoco ', 'JANTAR') | Padronizar para almoco, jantar e ceia antes de cruzar as tabelas. |
| 5 | Histórico de estoque sem unidade | stock_movements | Descobrir a unidade pelo insumo (ingredients.unit_id). |
| 6 | Situações digitadas em vez de calculadas | ingredients.status, hot_box_deliveries.status, temperature_logs.is_compliant, protein_processing_logs.status | Recalcular pela regra e comparar com o que foi digitado. |
| 7 | Excluir uma unidade apaga o histórico da cozinha | kds_dish_status | Preferir marcar a unidade como inativa em vez de excluí-la. |
| 8 | Nomes copiados em várias tabelas | unit_name, ingredient_name, source_unit_name, target_unit_name | Cruzar sempre pelo código (id); usar o nome só para exibir. |
| 9 | Senhas legíveis e acesso liberado a todos | app_users.password_hash e permissões das 15 tabelas | Deixar app_users fora dos relatórios e não usar os dados de exemplo fora do laboratório. |
| 10 | Sistema feito para uma empresa por banco | tenant_configs não se liga a nada | Ter em mente que cada empresa cliente precisa de um banco próprio. |

## 8. Perguntas para a CESIC

Três perguntas da versão anterior foram respondidas pela CESIC em 16/12/2026: a correspondência entre FIL-* e IND/HOSP/ESC (agora no cadastro de filiais), a estrutura dos arquivos de carnes e pedidos (agora igual ao JSON) e o número real de refeições servidas (agora no CSV de desperdício e no de cardápios). Continuam abertas:

1. Em technical_sheets, qual campo de alérgenos vale: allergens ou allergens_summary?
2. A falta de proteção em waste_records.unit_id, stock_movements.ingredient_id e kds_dish_status.recipe_id é proposital?
3. Está prevista uma tabela de notas fiscais (NF-e)? O cabeçalho do schema.sql cita, mas ela não existe.
4. O cabeçalho do schema.sql diz que o seed foi sanitizado, mas app_users ainda traz 7 senhas legíveis. Pode ser corrigido?
5. O banco vai ganhar o status CRITICO_DESCONGELAMENTO e a unidade galão, ou a conversão (acima_do_limite; litro) é definitiva?
6. Existe tabela no banco para o CMV por insumo e para o faturamento por turno, ou esses dados só existem nos CSVs?
