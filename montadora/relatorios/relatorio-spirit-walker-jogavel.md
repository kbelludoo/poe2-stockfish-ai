# Spirit Walker jogável — camada defensiva obrigatória

Rodada de 2026-12-31 (fatia 1 da fila autorizada até 2027-01-02
22h America/Sao_Paulo). Pedido refinado no Protocolo Corretor
Cego, nota 88/100, 0 graves, antes de executar.

## Resposta curta

**Deu para deixar a Spirit Walker jogável sem perder DPS contra a
campeã atual.** A campeã jogável faz **245.418 DPS** (antes:
243.142, **+0,9%**) com **16.230 de EHP** (antes: 5.770,
**+181,3%**) e **Spirit corrigido +11**, com as três peças
defensivas ligadas: Ghost Dance, Convalescence e Pain Offering.
Arquivo: `montadora/builds-xml/jogavel-spirit-walker-campeao.xml`.

Critério de jogável declarado antes de medir e não trocado depois:
camada defensiva presente, Spirit corrigido >= 0 e EHP medido
>= 15.000, tudo no PoB2 na régua honesta com Spirit corrigido.
A campeã passa nos três.

A leitura honesta do custo: contra a campeã antiga (sem camada)
não custou DPS, porque o Pain Offering sobe o dano. Contra a
variante só com Pain Offering (331.631 DPS, EHP 5.770), virar
jogável custou **-26,0% de DPS** para **+181,3% de EHP**. É essa
a troca real da fronteira.

## Teste isolado das 3 peças na campeã atual

Cada peça entrou sozinha num grupo novo, gema nível 20 qualidade
20, sem suporte, para isolar o efeito. Medido no PoB2:

| Variante | DPS | DPS vs base | EHP | EHP vs base | Spirit corrigido |
|---|---:|---:|---:|---:|---:|
| Base (campeã atual) | 243.142 | +0,0% | 5.770 | +0,0% | +78 |
| Ghost Dance | 243.142 | +0,0% | 5.770 | +0,0% | +48 |
| Convalescence | 243.142 | +0,0% | 5.770 | +0,0% | +42 |
| Pain Offering | 331.631 | +36,4% | 5.770 | +0,0% | +78 |
| Ghost Dance + Convalescence | 243.142 | +0,0% | 5.770 | +0,0% | +12 |
| Ghost Dance + Pain Offering | 331.631 | +36,4% | 5.770 | +0,0% | +48 |
| Convalescence + Pain Offering | 331.631 | +36,4% | 5.770 | +0,0% | +42 |
| Trio | 331.631 | +36,4% | 5.770 | +0,0% | +12 |

O que isso mostra, sem maquiagem:

- **Ghost Dance e Convalescence não mexem no EHP que o PoB2
  mede** (recuperação de escudo não entra nessa conta). Elas
  custam Spirit (30 e 36) e, nesta régua, não entregam EHP. Em
  jogo a recuperação pode ajudar, mas isso não foi medido aqui e
  não vira número neste relatório.
- **Pain Offering é peça de dano nesta build**: +36,4% de DPS,
  sem reservar Spirit. Não é defesa medida.
- Ou seja: **nenhuma peça sozinha deixa a build jogável**. O EHP
  teve que vir da evolução (transplante de itens defensivos do
  pool e nós), com a camada obrigatória presente o tempo todo.

## Evolução com camada obrigatória

- Pais da geração 1: as 7 variantes com camada (todas com Spirit
  corrigido >= 0 medido).
- 3 gerações, **8.400 receitas julgadas por geração** (25.200 no
  total), **48 validadas no PoB2 por geração** (144 no total),
  em pedaços de no máximo 24 builds com **limite de memória
  declarado de 2 GiB de RSS por processo de medição** (pico
  observado de ~722 MB num pedaço de 8 builds, amostrado em
  `/proc`; o limite é orçamento declarado do pedaço, não teto
  imposto por cgroup), timeout de 900s por pedaço e resultado
  gravado linha a linha, com retomada sem remediar pedaço
  fechado. Trabalho em cópia própria
  (`~/workspace/spirit-walker-jogavel/repo`, branch local
  `muse/spirit-walker-jogavel`), só leitura do pool, pesos,
  vocabulário e árvore das rodadas anteriores; nenhuma escrita
  nas cópias de outras conversas.
- Seleção para validar: baldes por peso do EHP previsto na
  julgadora (`ln(DPS previsto) + w*ln(EHP previsto)`, w em
  0/0,5/1/1,5/2/3, 8 por balde, teto por pai e por operador).
  Previsão é filtro, nunca resultado.
- Mutação nunca desliga grupo com peça defensiva
  (`--defesa-obrigatoria=1` no `evoluir_sementes`); filhos sem
  camada seriam descartados e contados: **0 descartados**.
- Pais das gerações 2 e 3: fronteira de Pareto DPS x EHP dos
  medidos com camada e Spirit corrigido >= 0 (elitismo com as
  variantes incluídas), 7 pais por geração.
- Spirit corrigido >= 0 nas validadas: geração 1: 47/48,
  geração 2: 44/48, geração 3: 48/48.
- Jogáveis pelo critério: 1 na geração 2, 22 na geração 3,
  **23 no total** de 152 medidas (8 variantes + 144 evoluídas).
- Erro mediano da julgadora nas validadas (DPS previsto contra
  medido): 20,4% na geração 1, 63,9% na 2 e 46,2% na 3. No
  bairro defensivo ela enxerga mal; quem decidiu foi o PoB2.

Linhagem da campeã jogável (tudo medido):

1. Trio na campeã atual: 331.631 DPS / 5.770 EHP / Spirit +12.
2. Geração 1 (`spirit-walker-jogavel-g1-004`, transplantes de
   botas, charm 3 e arma 2): 314.338 DPS / 9.566 EHP / Spirit +11.
3. Geração 2 (`spirit-walker-jogavel-g2-014`, suporte Muster ->
   Garukhan's Resolve e capacete): 245.418 DPS / 13.792 EHP /
   Spirit +11.
4. Geração 3 (`spirit-walker-jogavel-g3-024`, 2 nós e cinto):
   **245.418 DPS / 16.230 EHP / Spirit +11**. O DPS ficou igual
   da geração 2 e o EHP subiu 2.438.

## Fronteira dano x defesa

Pontos não dominados entre os 146 elegíveis (camada presente e
Spirit corrigido >= 0), todos com Spirit corrigido >= 0. XML de
cada ponto em `montadora/builds-xml/jogavel-spirit-walker-*.xml`:

| DPS | DPS vs base | EHP | EHP vs base | Spirit | Peças | Jogável |
|---:|---:|---:|---:|---:|---|---|
| 353.964 | +45,6% | 7.608 | +31,9% | +42 | Convalescence + Pain Offering | não |
| 332.106 | +36,6% | 10.033 | +73,9% | +76 | Pain Offering | não |
| 264.733 | +8,9% | 12.982 | +125,0% | +78 | Pain Offering | não |
| **245.418** | **+0,9%** | **16.230** | **+181,3%** | **+11** | **Ghost Dance + Convalescence + Pain Offering** | **sim (campeã)** |
| 230.378 | -5,2% | 16.884 | +192,6% | +72 | Convalescence + Pain Offering | sim |
| 185.544 | -23,7% | 18.642 | +223,1% | +11 | Ghost Dance + Convalescence + Pain Offering | sim |
| 108.843 | -55,2% | 20.588 | +256,8% | +48 | Convalescence | sim |
| 102.557 | -57,8% | 23.691 | +310,6% | +52 | Convalescence | sim |

Leitura leiga da fronteira: até uns 13 mil de EHP dá para subir
a defesa e ainda bater mais que a campeã antiga. Passar dos
15 mil (critério de jogável) com o maior DPS custa voltar para
perto do DPS antigo (245 mil). Defesa máxima medida (23.691 de
EHP) custa mais da metade do dano.

## Verificação

- Remedição independente dos 8 XMLs da fronteira já copiados
  para o repo: **8/8 com DPS, EHP e Spirit corrigido exatos**.
- Tabela completa das 152 candidatas medidas em
  `montadora/relatorios/candidatas-spirit-walker-jogavel.tsv`
  (percentuais recalculáveis a partir dela).
- Testes Nim exit 0: `spirit_walker_jogavel` 12/12,
  `evoluir_sementes` 19/19, `medir_distancia` 17/17.
- Código novo/alterado em Nim puro, 0 Python novo, 0 coleta
  nova, só material local existente. XMLs entregues são de
  campeãs nossas (descendentes evoluídos da campeã atual);
  0 XML de terceiro, 0 binário, 0 peso/dataset, 0 segredo no
  commit. Sem merge, sem release, sem push nesta rodada.

## Limites honestos

- EHP é o do PoB2 na régua honesta; recuperação de Ghost Dance
  e Convalescence não aparece nele. Sustentação de mana/vida
  continua não medida (fatia própria da fila).
- Campeã descendente próxima da campeã atual, sem limite de
  custo de itens: transplantes vieram do pool local de campeãs
  nossas e células, sem preço conferido nesta rodada.
- A referência continua sendo a amostra permitida das rodadas
  anteriores; nada aqui afirma topo real da ladder.
- Guia, custo e pobb.in não foram atualizados (fora do escopo
  desta fatia; é a fatia 5 da fila).
