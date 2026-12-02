export PATH=$HOME/pgenv/bin:$PATH
cd $HOME/bird_pg
D=/tmp/cjso_pg_$SLURM_JOB_ID; mkdir -p $D/sock $D/out $HOME/bird_pg/cosmos
hostname; lscpu | grep -E "Model name|^CPU\(s\)|Thread|Core"; free -g | head -2; df -h /tmp | tail -1
initdb -D $D/data -A trust > /dev/null
pg_ctl -D $D/data -o "-p 5433 -k $D/sock -c listen_addresses=''" -l $D/server.log -w start
createuser -h $D/sock -p 5433 xiaolongli
createdb -h $D/sock -p 5433 BIRD
gunzip -c BIRD_dev.sql.gz | psql -q -h $D/sock -p 5433 -d BIRD > $D/load.log 2>&1
echo "load errors: $(grep -c ERROR $D/load.log)"
psql -h $D/sock -p 5433 -d BIRD -Atc "select count(*) from information_schema.tables where table_schema='public'"
N=cosmos-MI300A
P="python bird_pg.py --root $HOME/bird_pg/MINIDEV --host $D/sock --port 5433"
$P --workers 4 --repeats 1 --timeout 5 --node $N --out $D/out/warmup > $D/out/warmup.log 2>&1
for W in 1 4 8 16 32 64; do $P --workers $W --repeats 3 --timeout 5 --node $N --out $D/out/results > $D/out/pg_w$W.log 2>&1; echo "w$W done"; cp -r $D/out/* $HOME/bird_pg/cosmos/; done
lscpu > $HOME/bird_pg/cosmos/lscpu.txt; echo JOBDONE > $HOME/bird_pg/cosmos/done.flag
pg_ctl -D $D/data stop
