# Reproducibility on the Oxford ARC HTC Cluster

This repository is the **Planetary Health Informatics Lab's** shared playbook for reproducing experiments on the University of Oxford **Advanced Research Computing (ARC)** facility — specifically the **HTC (High-Throughput Computing)** cluster. It documents the exact steps used by the lab on ARC; the workflow generalises to any SLURM-managed HPC environment with minor edits to paths and partition names.

It is referenced from our paper-specific READMEs in [`phi-research/papers`](https://github.com/phi-research/papers) so a single source of truth captures the cluster workflow once.

> **References**
> - Oxford ARC user guide: <https://arc-user-guide.readthedocs.io/>
> - ARC Introduction (Oxford SSO required): [Introduction to ARC — Research & Innovation intranet](https://unioxfordnexus.sharepoint.com/sites/OxIntranet-research-innovation/SitePages/ARC-Introduction-to-ARC.aspx)
> - Login host: `arc-login.arc.ox.ac.uk` (single entry point for both ARC and HTC clusters)
> - Lab account on ARC: `orms1036`

---

## 0. Connect to ARC

```bash
ssh -X orms1036@arc-login.arc.ox.ac.uk
# password: <your ARC password>
```

The `-X` flag enables X11 forwarding so that any plotting windows produced by interactive jobs render on your local machine. From the login node you can submit jobs to either the **ARC** or **HTC** cluster via SLURM.

> **Do not run heavy work on the login node.** The login host is shared; run experiments by submitting a SLURM job (Section 3) or by requesting an interactive session with `srun --pty …`.

---

## 1. Environment Setup

All code targets **Python 3.11** with PyTorch, NumPy, Pandas, scikit-learn, Matplotlib, Seaborn, and SciPy. Create a dedicated Conda environment in your project space:

```bash
conda create --prefix /path/to/env python=3.11 -y
source activate /path/to/env
pip install torch numpy pandas scikit-learn matplotlib seaborn scipy
```

A pinned spec is provided in [`requirements.txt`](requirements.txt).

> **Tip:** keep the env on the cluster's project / scratch filesystem (e.g. `$DATA` or `$SCRATCH`), not in `/home/orms1036` — home quotas are small and Conda envs can be 5–10 GB.

---

## 2. Data Preparation

Upload your code and datasets from your local machine to your home on ARC:

```bash
scp -r data/ orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/data/
scp m_lstm_v2.py        orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/
scp m_transformer_v1.py orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/
```

For larger datasets, prefer `rsync -avz --progress …` so partial transfers can resume.

---

## 3. SLURM Batch Script

Save [`run.sh`](run.sh) into `/home/orms1036/` on the cluster (edit the `cd`, `--output`, and `--error` paths if your scripts live elsewhere):

```bash
#!/bin/bash
#SBATCH --job-name=malaria_lstm
#SBATCH --time=02:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --partition=short
#SBATCH --gres=gpu:h100:1
#SBATCH --mem=32G
#SBATCH --output=/home/orms1036/output_%j.out
#SBATCH --error=/home/orms1036/output_%j.err

cd /home/orms1036

# Run LSTM model
/path/to/env/bin/python m_lstm_v2.py

# Run Transformer model
/path/to/env/bin/python m_transformer_v1.py
```

### Submit the job

```bash
sbatch run.sh
```

### Monitor

```bash
squeue -u orms1036                 # current jobs
squeue --start -u orms1036         # estimated start time
sacct -u orms1036 --format=JobID,JobName,State,Elapsed,MaxRSS  # post-mortem
```

---

## 4. Retrieve Results

Once the job has finished, pull the outputs back to your local machine:

```bash
scp -r orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/outputs ./results/
```

The `output_<jobid>.out` / `output_<jobid>.err` files contain the captured stdout / stderr.

---

## 5. Hardware

All headline experiments were run on a single **NVIDIA H100** GPU node of the Oxford HTC cluster:

| Resource     | Allocation                       |
|--------------|----------------------------------|
| Partition    | `short` (≤ 12 h jobs)            |
| GPU          | 1 × NVIDIA H100 (`--gres=gpu:h100:1`) |
| CPU          | 1 task / 1 node                  |
| Memory       | 32 GB                            |
| Walltime     | 2 h reservation; 2–5 min actual training (early stopping) |

For longer runs, switch `--partition=short` to `--partition=long` and raise `--time` accordingly. For multi-GPU jobs, use `--gres=gpu:h100:N` and configure your training script for distributed data parallel (`torch.distributed`).

---

## Troubleshooting

| Symptom                                | Likely cause / fix |
|----------------------------------------|--------------------|
| `CUDA out of memory`                   | Reduce batch size, or request a larger GPU partition. |
| Job pends forever in `PD` state        | `squeue --start -u orms1036` to see ETA; `--partition=short` is heavily contested in the daytime. |
| `ImportError: torch` inside the job    | The job can't see your conda env — call the python binary by absolute path (`/path/to/env/bin/python`), don't rely on `source activate` inside the script. |
| `Disk quota exceeded` on `$HOME`       | Move env / outputs to `$DATA` or `$SCRATCH`. |
| `scp` is too slow for large datasets   | Use `rsync -avz --progress` (resumable) or stage via `globus`. |
| `ssh: Permission denied`               | Check you're using the lab account (`orms1036`) and the correct host (`arc-login.arc.ox.ac.uk`, not `htc-login`). |

---

## Citation / Acknowledgement

Please acknowledge ARC in publications that use these scripts:

> _"This research used the Advanced Research Computing facilities at the University of Oxford ([https://www.arc.ox.ac.uk/](https://www.arc.ox.ac.uk/)). DOI: 10.5281/zenodo.22558."_

---

## Contact

- **Lab:** [Planetary Health Informatics Lab](https://www.ndorms.ox.ac.uk/research/research-groups/planetary-health-informatics-1), NDORMS, University of Oxford
- **Head of Lab:** [Dr Sara Khalid](https://www.ndorms.ox.ac.uk/team/sara-khalid)
- **GitHub:** [@phi-research](https://github.com/phi-research)
