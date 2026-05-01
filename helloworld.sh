#!/bin/bash
#SBATCH --job-name=helloworld
#SBATCH --partition=devel
#SBATCH --time=00:02:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --mem=1G
#SBATCH --output=/home/orms1036/helloworld_%j.out
#SBATCH --error=/home/orms1036/helloworld_%j.err

set -euo pipefail

echo "Hello, world!"
echo "--------------------------------"
echo "Job ID         : ${SLURM_JOB_ID:-unset}"
echo "Job name       : ${SLURM_JOB_NAME:-unset}"
echo "Partition      : ${SLURM_JOB_PARTITION:-unset}"
echo "Node list      : ${SLURM_JOB_NODELIST:-unset}"
echo "Working dir    : $(pwd)"
echo "Started at     : $(date -Is)"
echo "Hostname       : $(hostname)"
echo "Whoami         : $(whoami)"
echo "--------------------------------"
sleep 5
echo "Finished at    : $(date -Is)"
