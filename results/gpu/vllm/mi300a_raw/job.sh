#!/bin/bash
#SBATCH -J llm_sweep
#SBATCH -N 1
#SBATCH --exclusive
#SBATCH -t 02:00:00
#SBATCH -o llm_%j.out
module load singularitypro
mkdir -p $HOME/cosmos_llm
IMG=$HOME/vllm_sandbox
B="--bind $HOME/hf_cache:/hf --bind $HOME/cosmos_llm:/out"
echo "attempt 1: devices only"
singularity exec --cleanenv $B $IMG bash /out/inner.sh
RC=$?
if [ $RC = 3 ]; then
  echo "attempt 2: --rocm"
  singularity exec --cleanenv --rocm $B $IMG bash /out/inner.sh
fi
