# Benchmark results

Put each CSV under `results/<cpu|gpu>/<benchmark>/<hardware>/<run_id>/results.csv`.
Use the type of hardware being measured. A CPU STREAM run on a GPU node still
belongs under `results/cpu/`.

Examples:

- `results/cpu/stream/amd-ryzen-ai-max-395/<run_id>/results.csv`
- `results/gpu/cutlass/nvidia-a100-sxm4-80gb/<run_id>/results.csv`
- `results/gpu/cutlass/nvidia-a100-pcie-40gb/<run_id>/results.csv`

Use a stable, lowercase hardware model for the directory name and record the
exact machine or Kubernetes node in the CSV. This keeps repeated runs on
different nodes with the same hardware together and keeps GPU variants easy
to compare. Use the original run ID from the benchmark runner to keep each
attempt distinct.

For new exports, include `run_id`, UTC `timestamp`, `hostname`,
`benchmark_version`, and `run_status` on each row. Use the actual compute node
as `hostname` when known. Keep the measured metric, unit, and relevant
benchmark parameters with each result. If the runner emits run metadata, it
can go alongside the CSV as `metadata.json`.
