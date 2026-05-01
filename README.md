# Reproducibility on the Oxford ARC HTC Cluster

This repository is the **Planetary Health Informatics Lab's** shared playbook for reproducing experiments on the University of Oxford **Advanced Research Computing (ARC)** facility — specifically the **HTC (High-Throughput Computing)** cluster. It documents the exact steps used by the lab on ARC; the workflow generalises to any SLURM-managed HPC environment with minor edits to paths and partition names.

It is referenced from our paper-specific READMEs in [`phi-research/papers`](https://github.com/phi-research/papers) so a single source of truth captures the cluster workflow once.

> **References**
> - Oxford ARC user guide: <https://arc-user-guide.readthedocs.io/>
> - Oxford ARC software guide: <https://arc-software-guide.readthedocs.io/>
> - ARC module list: <https://arc-module-list.readthedocs.io/>
> - "Getting Started with ARC" (Hilary Term 2026) slide deck: [`slides/ARC-Getting_Started_With_ARC-2026_Hilary.pdf`](slides/ARC-Getting_Started_With_ARC-2026_Hilary.pdf)
> - ARC Introduction (Oxford SSO required): [Introduction to ARC — Research & Innovation intranet](https://unioxfordnexus.sharepoint.com/sites/OxIntranet-research-innovation/SitePages/ARC-Introduction-to-ARC.aspx)
> - Login host: `arc-login.arc.ox.ac.uk` (single entry point for both ARC and HTC clusters)
> - Lab account on ARC: `orms1036`
> - Support: <support@arc.ox.ac.uk>

---

## 0. Connect to ARC

```bash
ssh -X orms1036@arc-login.arc.ox.ac.uk
# password: <your ARC password>
```

The `-X` flag enables X11 forwarding so that any plotting windows produced by interactive jobs render on your local machine. From the login node you can submit jobs to either the **ARC** or **HTC** cluster via SLURM.

> **Do not run heavy work on the login node.** The login host is shared; run experiments by submitting a SLURM job (Section 3) or by requesting an interactive session with `srun --pty …`.

---

## 1. First test — Hello World

Before running anything heavy, prove the cluster path works end-to-end with a 5-second job on the `devel` partition (10-min cap, intended for exactly this kind of smoke test). The script is in this repo: [`helloworld.sh`](helloworld.sh).

### a. Copy it onto ARC

From your **local** machine:

```bash
scp helloworld.sh orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/
```

### b. Submit it

After `ssh -X orms1036@arc-login.arc.ox.ac.uk`:

```bash
cd /home/orms1036
sbatch helloworld.sh
# -> "Submitted batch job 12345"
```

### c. Watch it run

```bash
squeue -u orms1036                  # PD = pending, R = running, CG = completing
sacct -j 12345 --format=JobID,State,Elapsed,ExitCode   # post-mortem
```

### d. Read the output

When the job finishes (a few seconds) two files appear in `/home/orms1036/`:

```bash
cat helloworld_12345.out
cat helloworld_12345.err            # should be empty
```

A successful run looks roughly like:

```text
Hello, world!
--------------------------------
Job ID         : 12345
Job name       : helloworld
Partition      : devel
Node list      : htc-g039
Working dir    : /home/orms1036
Started at     : 2026-05-01T14:32:11+01:00
Hostname       : htc-g039.arc.ox.ac.uk
Whoami         : orms1036
--------------------------------
Finished at    : 2026-05-01T14:32:16+01:00
```

If you see that, your account, file paths, and SLURM submission all work — you're ready to run the real script in Section 3.

---

## 2. Environment Setup

All code targets **Python 3.11** with PyTorch, NumPy, Pandas, scikit-learn, Matplotlib, Seaborn, and SciPy. ARC ships a central Anaconda3 module — load it on an interactive node, then create a private Conda env under `$DATA` (the 5 TiB project space, not your 15 GiB `$HOME`):

```bash
# Grab an interactive node first — building envs on the login node is discouraged
srun -p interactive --pty /bin/bash

module load Anaconda3
export CONPREFIX=$DATA/phi-env
conda create --prefix $CONPREFIX python=3.11 -y
source activate $CONPREFIX
pip install -r requirements.txt           # or: pip install torch numpy pandas ...
```

For GPU work also load CUDA:

```bash
module spider CUDA
module load CUDA/<version>                # pick one matching your torch wheel
```

A pinned spec is provided in [`requirements.txt`](requirements.txt). Storage primer (from the ARC slides):

| Variable    | Path                              | Use for                                       | Quota         |
|-------------|-----------------------------------|-----------------------------------------------|---------------|
| `$HOME`     | `/home/orms1036`                  | Login shells, tiny scripts                    | 15 GiB        |
| `$DATA`     | `/data/<project>/<username>`      | Conda envs, datasets, project outputs         | 5 TiB shared  |
| `$SCRATCH`  | shared file-system (job-visible)  | Multi-node temp data                          | per-job       |
| `$TMPDIR`   | local to the compute node         | Single-node temp data                         | per-job       |

Check with `myquota` (storage) and `mybalance` (compute credits).

> **Tip:** keep the env on `$DATA`, **not** in `/home/orms1036` — home quotas are small and Conda envs can be 5–10 GB.

---

## 3. Data Preparation

Upload your code and datasets from your local machine to your home on ARC:

```bash
scp -r data/ orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/data/
scp m_lstm_v2.py        orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/
scp m_transformer_v1.py orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/
```

For larger datasets, prefer `rsync -avz --progress …` so partial transfers can resume.

---

## 4. SLURM Batch Script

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

## 5. Retrieve Results

Once the job has finished, pull the outputs back to your local machine:

```bash
scp -r orms1036@arc-login.arc.ox.ac.uk:/home/orms1036/outputs ./results/
```

The `output_<jobid>.out` / `output_<jobid>.err` files contain the captured stdout / stderr.

---

## 6. Hardware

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
