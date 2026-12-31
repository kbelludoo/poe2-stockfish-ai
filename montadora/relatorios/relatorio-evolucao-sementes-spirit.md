# Evolução a partir das sementes Dark Consequences e Perfect Strike, com Spirit ≥ 0 (2026-12-31)

Pedido refinado 90/100 no corretor-cego. Régua honesta em tudo:
PoB2 0.28.1, boss Pinnacle, resistência -60, sem buff manual,
medição em pedaços de 10–12 builds com resultado gravado linha
a linha (`medir_distancia`). Spirit ≥ 0 é trava dura: campeã
com Spirit negativo não entra no TSV entregue nem é recorde.

## Resposta curta

**A distância fechou e passou.** A nova campeã nossa com
Spirit fechado é Witch/Blood Mage Perfect Strike com
**12.643.613 DPS / 8.854 EHP / Spirit 0**, medida no PoB2.
Ela está **24,1% acima** do topo jogável existente
(Dark Consequences, 10.188.143 DPS) e 414,4% acima do nosso
topo jogável anterior (Deadeye Snipe, 2.457.864 DPS). A
distância de -75,9% virou +24,1%.

Ela nasceu da semente Perfect Strike em 2 gerações, com 3
mudanças acumuladas declaradas: transplante de amuleto com
+62 de Spirit vindo de campeã nossa (Monk/Invoker), desligar
o grupo Boneshatter e desligar o grupo Herald of Blood. O
preço do Spirit fechado foi DPS: a semente fazia 14.321.242
com Spirit -92; a campeã faz 12.643.613 com Spirit 0
(-11,7% de DPS para fechar o Spirit).

XML: `montadora/builds-xml/evolucao-perfect-strike-spirit.xml`.

## As duas sementes

| Semente | DPS | EHP | Spirit | Melhor descendente Spirit ≥ 0 |
|---|---:|---:|---:|---|
| Dark Consequences (Monk/Acolyte of Chayula) | 10.188.143 | 18.792 | +3 | 10.188.143 / 18.797 / +3 (geração 3) |
| Perfect Strike (Witch/Blood Mage) | 14.321.242 | 10.212 | -92 | **12.643.613 / 8.854 / 0** (geração 2) |

Dark Consequences bateu num teto duro: em 3 gerações, nenhuma
mutação passou de 10.188.143 DPS — o número se repete exato
em dezenas de descendentes e qualquer mudança maior derruba.
O ganho dela foi defesa mínima (+5 de EHP) e Spirit folgado
em variantes (até +73). XML:
`montadora/builds-xml/evolucao-dark-consequences-spirit.xml`.

Na fronteira dano+defesa com Spirit fechado entram ainda:
Perfect Strike tank 5.445.709 DPS / 109.917 EHP / Spirit +12
(geração 4, XML `evolucao-perfect-strike-tank-spirit.xml`) e
a Dark Consequences acima. Fora da trava, só como referência
do que a busca enxergou: descendente Perfect Strike com
20.666.108 DPS / 119.910 EHP e Spirit -105, e a Shattering
Spite existente com 1.995.452 / 241.923 e Spirit -218.
Nenhum dos dois é campeã nem recorde, pela trava.

## Como evoluiu

Mutação direta no XML da semente, em Nim puro
(`montadora/evolucao_sementes/evoluir_sementes.nim`, teste
15/15): troca de nós passivos folha→fronteira na árvore 1_0,
liga/desliga grupo de skill não principal, troca de suporte
do grupo principal por suporte visto no pool e transplante
de item de mesmo slot do pool (campeãs nossas + a outra
semente). Julgadora etapa 22 (pesos-tudo, vocab v24) como
filtro com pessimismo k=0,5; PoB2 como juiz; pais da geração
seguinte escolhidos entre os validados no PoB2.

Contagens: **42.000 receitas julgadas** pela julgadora
(Dark 16.000 em 3 gerações; Perfect 26.000 em 4 gerações),
**344 validações no PoB2** (48+40+48+40+48+60+60 por rodada),
**199 viáveis com Spirit ≥ 0**, 146 delas acima da Deadeye
jogável anterior. TSV entregue
(`evolucao-sementes-spirit-campeas.tsv`) traz as 199 viáveis,
0 com Spirit negativo, com semente, geração, pai, operadores,
classe, ascendência, skill, DPS, EHP, Spirit e previsão.

Referências remedidas na mesma rodada, diferença 0,0%:
Dark Consequences 10.188.143/18.792/+3, Perfect Strike
14.321.242/10.212/-92 e Deadeye jogável 2.457.864/21.835/+2,
exatos contra o registrado.

## A julgadora está cega neste bairro

Erro mediano de previsão nas 344 validadas: **98,8%**. Ela
previa 68.667 DPS para a semente Dark Consequences (real
10.188.143) e 135.321 para a Perfect Strike (real
14.321.242): o bairro das sementes está fora do que ela
aprendeu, e o filtro por fitness sozinho escolhia
transplante de arma que derrubava a build para ~111 mil DPS
no PoB2. Da geração 2 em diante a seleção virou diversa
(1/4 topo fitness + resto estratificado por operador,
sorteado no balde) e quem mandou foi a seleção dos pais pelo
número medido no PoB2. Próximo passo declarado: retreinar a
julgadora incluindo as 344 linhas rotuladas desta rodada e
as 124 builds existentes da rodada de distância, antes de
usar fitness dela para filtrar neste bairro de novo.

## Limites honestos

- A campeã é descendente próximo da semente (3 mudanças):
  evolução a partir de semente forte, não build inventada do
  zero. O quanto mudou está declarado acima e no TSV.
- Sustentação de mana/vida não é medida pela régua; EHP da
  campeã de DPS é baixo (8.854). A variante tank troca DPS
  por 109.917 de EHP com Spirit +12.
- Dark Consequences não melhorou em DPS em 3 gerações: teto
  do conceito nesta busca, declarado, não maquiado.
- Máquina disputada com a etapa 24 em andamento em outra
  conversa: trabalhadores limitados a 1 processo por vez com
  prioridade baixa, validação em pedaços de 10–12, nenhuma
  interrupção nem alteração de arquivo dela.
- Sem coleta nova, sem XML de terceiro no git, sem merge,
  sem release, sem push nesta entrega: branch local pronta
  para conferência do agente principal.
