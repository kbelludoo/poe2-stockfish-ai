# Fonte única da IA julgadora/montadora PoE2

Regra combinada em 2026-12-29: existe **uma IA só**. O PC do usuário
(Antigravity) e o ambiente Muse treinam a mesma julgadora/montadora.
Nada de arquivos separados divergindo: o GitHub
(`kbelludoo/poe2-stockfish-ai`, pasta `montadora/`) é a fonte única de
código, protocolo, manifesto e estado. Pesos e dataset binário são
versionados junto, com o mesmo número de versão, e distribuídos como
anexo de release (ver "Onde ficam pesos e dataset").

## Ponto de partida (2026-12-29)

- Dataset **v20**: 12.207 receitas, 11.859 rotuladas, dim 8.994.
  Manifesto e vocabulário em `estado/`; binário no pacote/release.
- Pesos **v19** (ensemble de 5 redes, dim 7.410): treinados no dataset
  v19, holdout DPS erro mediano 9,7–13,3% (Spearman 0,986–0,988),
  EHP 6,2–6,9% (Spearman 0,937–0,941). Ainda **não** há pesos v20:
  o próximo treino, de qualquer lado, é no dataset v20 e gera os
  pesos v20.
- Estado completo, tamanhos e hashes SHA-256: `estado/ESTADO-ATUAL.md`.

## Protocolo de quem treina (PC ou Muse, igual pros dois)

1. **Baixar a última versão antes de treinar.** `git pull` no repo e
   baixar pesos+dataset da versão indicada em `estado/ESTADO-ATUAL.md`.
   Conferir o SHA-256 dos arquivos contra o estado. Se o hash não
   bater, parar: a cópia local não é a oficial.
2. **Nunca treinar sobre cópia velha.** Se a versão local for menor que
   a do estado no GitHub, atualizar primeiro. Treino feito sobre
   versão velha não vira versão nova; no máximo vira experimento
   descartável, declarado como tal.
3. **Treinar e medir.** Registrar: dataset usado (versão), código
   (commit), hiperparâmetros, métricas de holdout (erro mediano e
   Spearman de DPS e EHP) e validação das campeãs no PoB nas duas
   réguas (original e padronizada).
4. **Subir versão nova com número.** Dataset novo e pesos novos sobem
   **juntos**, com o mesmo número (ex.: dataset v21 + pesos v21).
   Pesos treinados num dataset levam o número desse dataset.
   Nunca reutilizar número já publicado; nunca sobrescrever arquivo
   de versão antiga.
5. **Atualizar o estado no mesmo movimento:** novo manifesto e
   vocabulário em `estado/`, `estado/ESTADO-ATUAL.md` com versão,
   métricas, tamanhos e SHA-256, e relatório da etapa em
   `relatorios/`. Commit de texto no GitHub; binários como anexo da
   release daquela versão.
6. **Declarar a origem de cada build nova** no manifesto (fonte por
   linha, como já é feito). Só código público e permitido; nada de
   API fechada nem coleta proibida pelos termos do site.

Quem baixar depois pega exatamente essa versão e continua dela.
Se os dois lados treinarem ao mesmo tempo sobre a mesma versão, o
primeiro a publicar vira a versão oficial; o outro retreina ou
rebaseia sobre ela — não publica número concorrente.

## Onde ficam pesos e dataset

O push de texto do Muse aceita só UTF-8 até 16 MiB, sem binário.
Por isso:

- **No GitHub (texto):** código Nim, este protocolo, manifestos,
  vocabulários, estado e relatórios.
- **Binários (pesos .bin, dataset .bin):** anexo de release do repo,
  um anexo por versão (`pesos-receita-vN.bin`,
  `receitas-vN.bin.gz`, manifesto e vocabulário da mesma versão).
  Criar release é decisão do usuário; até lá, o pacote é entregue
  como arquivo baixável e os hashes ficam registrados no estado,
  para qualquer cópia ser conferível.
- Dataset .bin é esparso e comprime muito bem em gzip (v20:
  420 MB → ~6,9 MB); sempre distribuir `.bin.gz`. Pesos não
  comprimem (v19: 37 MB → ~36 MB gzip); distribuir como estão.

## Como usar no PC

1. `git pull` em `D:\projetos\poe2-stockfish-ai`.
2. Baixar o pacote da versão atual (release ou arquivo entregue) e
   descompactar **dentro da pasta da IA** (`montadora\estado\` ou a
   pasta de dados que o Antigravity usa), sem renomear os arquivos:
   os nomes carregam a versão.
3. Conferir SHA-256 contra `estado/ESTADO-ATUAL.md`
   (`Get-FileHash` no PowerShell).
4. Treinar com o treinador do repo
   (`examples/receita_eval_cpu_esparso.nim`, Nim puro) sobre o
   dataset da versão atual e seguir o protocolo acima para publicar
   a próxima.

## Regras que não mudam

- Nim puro em código novo; sem segredo, chave ou dado pessoal em
  arquivo versionado.
- Build honesta, só mais quebrada; número confirmado no PoB; régua
  padronizada declarada junto da original.
- Release e publicação são decisão do usuário.
