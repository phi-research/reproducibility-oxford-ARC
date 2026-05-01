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

set -euo pipefail

cd /home/orms1036

# Run LSTM model
/path/to/env/bin/python m_lstm_v2.py

# Run Transformer model
/path/to/env/bin/python m_transformer_v1.py
