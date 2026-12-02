#!/bin/bash
export PATH=/opt/python/bin:$PATH
# Runs INSIDE the ROCm vLLM container on a Cosmos MI300A node.
export HF_HOME=/hf HF_HUB_OFFLINE=1 HIP_VISIBLE_DEVICES=0
OUT=/out/sweep; mkdir -p $OUT
M=Qwen/Qwen2.5-1.5B-Instruct
{ hostname; python3 -c "import torch,vllm;print('torch',torch.__version__,'hip',torch.version.hip,'vllm',vllm.__version__,'gpu',torch.cuda.is_available(), torch.cuda.get_device_name(0) if torch.cuda.is_available() else '')"; } > /out/env.txt 2>&1
cat /out/env.txt
grep -q "gpu True" /out/env.txt || { echo NOGPU; exit 3; }
vllm serve $M --compilation-config '{"cudagraph_capture_sizes":[1,2,4,8,16,32,64],"max_cudagraph_capture_size":64}' --dtype float16 --max-model-len 2048 --port 8000 > /out/server.log 2>&1 &
SP=$!
READY=0
for i in $(seq 1 360); do
  python3 -c "import urllib.request;urllib.request.urlopen('http://localhost:8000/v1/models',timeout=3)" 2>/dev/null && { READY=1; break; }
  sleep 5
done
[ $READY = 1 ] || { echo SERVER-NOT-READY; tail -30 /out/server.log; kill $SP; exit 4; }
echo "server ready $(date -u +%T)"
run() { # conc inlen prompts tag
  vllm bench serve --backend vllm --model $M --dataset-name random \
    --random-input-len $2 --random-output-len 128 --num-prompts $3 --max-concurrency $1 \
    --ignore-eos --seed 0 --percentile-metrics ttft,tpot,itl,e2el --metric-percentiles 99 \
    --save-result --result-dir $OUT --result-filename $4.json > $OUT/$4.log 2>&1
}
run 4 128 30 warmup
for L in 128 1024; do for C in 1 4 16 32 64; do [ -f $OUT/warm_C${C}_in${L}.json ] || run $C $L $(( 2*C > 16 ? 2*C : 16 )) warm_C${C}_in${L}; done; done
echo "start $(date -u +%FT%TZ)" > $OUT/progress.txt
for L in 128 1024; do for C in 1 4 16 32 64; do
  N=$(( 4*C > 100 ? 4*C : 100 ))
  for R in 1; do
    T=C${C}_in${L}_rep${R}
    [ -f $OUT/$T.json ] && continue; run $C $L $N $T
    echo "$T $(rocm-smi --showtemp --showpower 2>/dev/null | grep -E 'Temperature|Power' | tr '\n' ' ')" >> $OUT/gpu.log
    echo "$T done $(date -u +%T)" >> $OUT/progress.txt
  done
done; done
python3 - <<'PY'
import json,glob,re
rows=[]
for f in sorted(glob.glob("/out/sweep/C*_in*_rep*.json")):
    m=re.search(r"C(\d+)_in(\d+)_rep(\d+)",f); d=json.load(open(f))
    g=lambda k:d.get(k,"")
    rows.append([m[1],m[2],m[3],g("num_prompts"),g("completed"),g("output_throughput"),g("mean_ttft_ms"),g("p99_ttft_ms"),g("p99_e2el_ms"),g("duration")])
h=["concurrency","input_len","rep","num_prompts","completed","output_tok_s","mean_ttft_ms","p99_ttft_ms","p99_e2el_ms","duration_s"]
with open("/out/sweep/summary.tsv","w") as o:
    o.write("\t".join(h)+"\n")
    for r in sorted(rows,key=lambda r:(int(r[1]),int(r[0]),int(r[2]))): o.write("\t".join(str(x) for x in r)+"\n")
print("summary written:",len(rows),"runs")
PY
echo ALLDONE >> $OUT/progress.txt
kill $SP
