# Etapa 18 — comando da evolução

Julgadora nova: ensemble esparso CPU treinado no v19 (dim 7410),
vocab v19, manifesto v19 (sementes externas dentro).

```sh
cd ~/workspace/torchnim/colab
/tmp/montadora_etapa18 \
  --manifesto=kaggle-input/receitas-v19.manifesto.txt \
  --vocab=kaggle-input/receitas-v19.vocab.json \
  --pesos=etapa18/pesos-receita-v19.bin \
  --ancoras=montadora-etapa5-ancoras/ancoras.json \
  --tree=$HOME/workspace/poe2-stockfish-linux/pob2/src/TreeData/1_0/tree.json \
  --suportes=etapa10/suportes-compativeis.json \
  --calibracao=montadora-etapa8-mapelites/calibracao-pessimismo.json \
  --out=montadora-etapa18-mapelites/rodada-final \
  --total=40000 --inicial=1000 --lote=100 --seed=3 \
  --cota-ancora=36 --pen-edicao=0.0025 --max-edicoes=16 \
  --piso-dps-tank=20000
```

Validação PoB (original) + medição nas duas réguas + dataset v20
(dirs-v19 + xmls da etapa 18 com rotulos-pob.txt).
