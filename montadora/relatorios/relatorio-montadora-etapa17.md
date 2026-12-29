# Montadora — ciclo etapa 17 (até 19h de 2026-12-29)

Foco, por diretriz do usuário: **build completa** — classe,
ascendência, passivas, itens, gemas e suportes, validada
no PoB. Número de resumo não é objetivo.

## Retreino no vocabulário expandido: bloqueado por OOM

Dataset v16 podado (feature em <5 receitas fora):
dim 7.404 → **3.044**, 11.344 receitas. Três kernels
Kaggle (versões 21, 22, 23/24) morreram com `exit=137`
(OOM) logo após a época 0, mesmo sequencial, batch 128 e
liberando a memória do runner. Fila de GPU consumiu a
tarde (cerca de 1h por tentativa). Retreino fica pendente:
corrigir vazamento de memória do treinador ou treinar
local em CPU com dataset esparso.

## Evolução com sementes v17 (build completa)

Mesmo desenho MAP-Elites itens-primeiro + nós/gems,
julgadora controle v15, sementes do manifesto v17
(inclui campeãs da etapa 16 e builds externas), seed 2,
40.000 conjuntos. Validação PoB: **278/278 ok, 1 DPS
zero**, 27/27 grupos, cobertura 278/324.

| Perfil | Classe/Ascendência | Âncora | DPS | EHP | Previsto |
|---|---|---|---:|---:|---:|
| dps | Sorceress/Chronomancer | The Black Insignia | **576.810** | 29.410 | 9.934 |
| tank | Witch/Blood Mage | Belmund's Bandolier | 505.539 | **205.746** | 2.311 |
| fácil | Sorceress/Chronomancer | The Black Insignia | 576.810 | 29.368 | 10.540 |

Teto subiu de 553.008 para **576.810 DPS** com EHP alto
junto. Ressalva séria: a julgadora previa ~10 mil — ela
está cega para esses esqueletos externos (configuração do
PoB herdada, itens fora do vocabulário v15). O ganho vem
das sementes, não da julgadora; erro absoluto mediano das
campeãs 32,6%. Sem retreino no vocabulário expandido e sem
normalizar configuração, o número é teto de semente, não
prova de montadora melhor.

## Dataset

v18 (v17 + 278 campeãs): 11.899 receitas no manifesto,
dim 7.404, em `kaggle-input/receitas-v18.*`.

## Platô e próximo desenho

Não é platô de teto (subiu nas etapas 16 e 17), é platô
de julgadora: ela não enxerga o que as sementes trouxeram.
Próximo desenho: (1) corrigir OOM e retreinar no v16
podado/v18; (2) normalizar configuração das builds
externas antes de rotular; (3) só então repetir evolução
e comparar erro das campeãs.

Sem push/merge/release; repo original intocado.
