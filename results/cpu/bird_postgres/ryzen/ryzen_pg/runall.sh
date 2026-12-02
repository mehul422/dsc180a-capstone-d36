export PATH=$HOME/pgenv/bin:$PATH
N=amd-halo-Ryzen
P="./venv/bin/python bird_pg.py --root $HOME/bird_pg/MINIDEV --host $HOME/pgsock --port 5433"
$P --workers 4 --repeats 1 --timeout 5 --node $N --out results_warmup > warmup.log 2>&1
for W in 1 4 8 16 32; do
  $P --workers $W --repeats 3 --timeout 5 --node $N > pg_w$W.log 2>&1
done
echo ALLDONE > done.flag
