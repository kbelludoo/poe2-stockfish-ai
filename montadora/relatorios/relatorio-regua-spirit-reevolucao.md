# Régua do Spirit corrigida e re-evolução Perfect Strike (2026-12-31)

## O que estava errado, em linguagem simples

O medidor (PoB2 0.28.1 local) não contava os 100 de Spirit que a campanha
dá pelas três caveiras (30+30+40) nas builds de árvore antiga (0_5), porque
nelas esse bônus não existe como nó. Na árvore nova (1_0) o bônus virou nó
de quest (14354=+30, 46213=+30, 55625=+40) e a medição já contava certo.
Resultado: build antiga parecia faltar Spirit que em jogo ela tem.

Correção na régua, declarada por build na saída do medidor:

```
Spirit corrigido = Spirit medido + (100 - soma dos nós de quest de Spirit alocados)
correção com piso 0 e teto 100; build com os 3 nós recebe correção 0
```

A saída do medidor ganhou as colunas `spirit_corrigido`, `correcao_spirit`
e `nos_quest_spirit`. DPS e EHP não mudam: a reserva conta mesmo com Spirit
negativo.

## Prova nos casos conhecidos (medido no PoB2, régua padronizada)

| Caso | DPS | EHP | Spirit medido | Spirit corrigido | Correção |
|---|---:|---:|---:|---:|---:|
| Semente Perfect Strike (existente) | 14.321.242 | 10.212 | −92 | **+8** | 100 |
| Campeã anterior nossa | 12.643.613 | 8.854 | 0 | **+100** | 100 |
| Dark Consequences (existente, árvore 1_0) | 10.188.143 | 18.792 | +3 | **+3** | 0 |

Os três batem exatos com o esperado, inclusive o +8 que o próprio XML do
autor da semente declarava. Consequência honesta: a campeã anterior não
estava acima do topo jogável existente; contra a semente jogável ela estava
**−11,7%**.

## Builds existentes com Spirit verdadeiro

Remedidas no PoB as 129 builds da rodada de distância (124 novas +
2 referências + 3 nossas), em pedaços com checkpoint. DPS/EHP mudaram em
**0 das 129**.

- Nas 124 novas: jogáveis (Spirit corrigido ≥ 0) eram **31**, viraram
  **90**; **59 builds viraram jogáveis** com a correção.
- Correções aplicadas nas 124: 0 em 18 builds, 40 em 2, 100 em 104.
- **Topo jogável existente: a própria semente Perfect Strike,
  14.321.242 DPS / 10.212 EHP / Spirit corrigido +8.** Depois dela,
  Dark Consequences com 10.188.143 / 18.792 / +3.
- Ranking jogável completo (91 linhas) em
  `ranking-jogavel-spirit-corrigido.tsv`.
- Referências antigas seguem não jogáveis mesmo corrigidas: Deadeye
  2.007.028 DPS com Spirit corrigido −57; Shattering Spite 1.995.452 /
  241.923 EHP com −118.

## Re-evolução a partir da semente

Trava dura: campeã só com Spirit corrigido ≥ 0. Cinco gerações, cada uma
10.000 receitas julgadas pela julgadora etapa 22 e 48 validadas no PoB
(seleção diversa: 1/4 topo de fitness + resto estratificado por operador).

| Geração | Julgadas | Validadas | Viáveis (Spirit corr. ≥ 0) | Melhor viável (DPS) | Erro mediano da julgadora |
|---|---:|---:|---:|---:|---:|
| 1 | 10.000 | 48 | 44 | 20.287.060 | 98,5% |
| 2 | 10.000 | 48 | 48 | 18.937.767 | 98,8% |
| 3 | 10.000 | 48 | 44 | 20.527.405 | 98,9% |
| 4 | 10.000 | 48 | 46 | **20.750.712** | 98,9% |
| 5 | 10.000 | 48 | 48 | 20.750.712 (empate) | 98,9% |
| **Total** | **50.000** | **240** | **230** | | |

Platô declarado: a geração 5 empatou com a 4, sem passar dela; os ganhos
já vinham caindo (geração 3 +1,2% e geração 4 +1,1% sobre a anterior).

### Nova campeã

**Witch/Blood Mage, Perfect Strike: 20.750.712 DPS / 119.901 EHP /
Spirit corrigido +15** (medido −85, correção 100). XML em
`montadora/builds-xml/reevolucao-perfect-strike-campeao.xml`; todas as 230
viáveis em `campeas-reevolucao-spirit.tsv`.

Distância até a semente (14.321.242 DPS): **+44,9%**.

Linhagem declarada, da semente até a campeã:

1. Peito transplantado de campeã nossa Mercenary/Tactician (o salto de EHP:
   10.212 → 124.887) e Herald of Blood desligado — 15.753.366 DPS.
2. Suporte Rageforged II trocado por Swift Affliction — 20.287.060 DPS.
   Esse descendente já existia na rodada anterior e tinha sido descartado
   pelo Spirit fantasma; com a régua corrigida ele vale +15.
3. Herald of Blood religado e Mana Remnants desligado (Spirit fecha em
   +15); Boneshatter desligado, sem mudar o DPS na régua.
4. Um nó de passiva trocado — 20.527.405 DPS / 124.887 EHP
   (`reevolucao-perfect-strike-fronteira-ehp.xml`).
5. Anel transplantado de campeã nossa Monk/Invoker — 20.750.712 DPS /
   119.901 EHP.

Variantes pedidas foram testadas e medidas: religar Herald of Blood
(Spirit corrigido +70, mesmo DPS) e Boneshatter (mesmo DPS) não muda o
número na régua; 3 variantes de transplante de amuleto entraram nas
validações e nenhuma passou da campeã (melhor delas 14.697.059 DPS).
Religar Mana Remnants derruba o Spirit corrigido para −35 e não muda o
DPS: continua fora.

### Fronteira dano+defesa (só Spirit corrigido ≥ 0)

Pontos não dominados entre as nossas viáveis:

| Build | DPS | EHP | Spirit corrigido |
|---|---:|---:|---:|
| Campeã (geração 4) | 20.750.712 | 119.901 | +15 |
| Geração 3, nó trocado | 20.527.405 | 124.887 | +15 |
| Geração 2, suporte+anel | 16.332.773 | 124.909 | +15 |
| Geração 5, luvas tank | 8.189.302 | 128.395 | +15 |

A campeã domina a semente (14.321.242/10.212/+8), a Dark Consequences
(10.188.143/18.792/+3), a campeã anterior (12.643.613/8.854/+100) e a
versão tank anterior (5.445.709/109.917/+112 corrigido) nos dois eixos ao
mesmo tempo.

## Testes

- `medir_distancia`: **17/17 ok**, exit 0 (correção 0, parcial 30/70 e
  100, Spec ativo, XML sem árvore).
- `evoluir_sementes`: **15/15 ok**, exit 0 (trava pelo Spirit corrigido).
- `analisar_spirit_corrigido`: **3/3 ok**, exit 0.

## Limites honestos

- A julgadora etapa 22 segue cega neste bairro: erro mediano de previsão
  entre 98,5% e 98,9% por geração (ela prevê ~160 mil onde o PoB mede
  ~20 milhões). Ela serve de filtro grosseiro; quem decide é a validação
  no PoB. Retreinar com as linhas rotuladas novas é o próximo passo fora
  deste escopo.
- Sustentação de mana/vida continua não medida pela régua; EHP é o da
  régua padronizada (boss Pinnacle, resistência −60, sem buff manual).
- O topo existente é o da amostra permitida (código público), não o topo
  real do jogo; a ladder inteira segue sem medição.
- A campeã é descendente próximo da semente com transplantes de itens de
  campeãs nossas e sem limite de custo; não é build montada do zero nem
  tem preço estimado.
- XML de build de terceiro ficou fora do git; só fonte, medição e
  relatório foram publicados nesta branch.
