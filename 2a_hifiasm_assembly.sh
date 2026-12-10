#!/bin/bash
#SBATCH --job-name=gambelia_hifiasm
#SBATCH --cpus-per-task=64
#SBATCH --mem=400g
#SBATCH --time=48:00:00
#SBATCH --gres=lscratch:900
#SBATCH --output=scripts/sbatch_files/gambelia_hifiasm_%j.out
#SBATCH --error=scripts/sbatch_files/gambelia_hifiasm_%j.err
#SBATCH --mail-type=ALL

set -euo pipefail

# Activate hifi_env environment
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate hifi_env

# Define variables
PROJECT="/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii"
OUTDIR="${PROJECT}/analyses/assembly"
WORKDIR="/lscratch/${SLURM_JOB_ID}"     # Use lscratch for large jobs
PREFIX="Gambelia_wislizenii_11-02-2026"
HIFI="${PROJECT}/data/raw_reads/SRR29647190.fastq.gz"
OMNIC1="${PROJECT}/data/raw_reads/Gambelia_combined_R1.fastq.gz"
OMNIC2="${PROJECT}/data/raw_reads/Gambelia_combined_R2.fastq.gz"
THREADS="$SLURM_CPUS_PER_TASK"

# Create output and scratch directories
mkdir -p "$OUTDIR"
mkdir -p "$WORKDIR" 

# Print job information
echo "Job started: $(date)"
echo "Running on: $(hostname)"
echo "Job ID: $SLURM_JOB_ID"
echo "Threads: $THREADS"
echo "Output directory: $OUTDIR"
echo "Scratch directory: $WORKDIR"
echo "HiFi reads: $HIFI"
echo "Omni-C R1: $OMNIC1"
echo "Omni-C R2: $OMNIC2"
echo "Hifiasm version:"
hifiasm --version
echo "gfatools version:"
gfatools version || true
echo "SeqKit version:"
seqkit version

# Go to project directory
cd "$PROJECT"

# Verify input FASTQ files exist
for FILE in "$HIFI" "$OMNIC1" "$OMNIC2"; do
    if [[ ! -f "$FILE" ]]; then
        echo "ERROR: Input file not found: $FILE" >&2
        exit 1
    fi
done

echo
echo "All input FASTQ files found."

# Run hifiasm using PacBio HiFi reads and Omni-C paired-end reads
#   -o output prefix
#   -t number of threads
#   --h1 Omni-C read 1
#   --h2 Omni-C read 2

echo
echo "Starting Hifiasm assembly: $(date)"

hifiasm -o "${WORKDIR}/${PREFIX}.asm" -t"$THREADS" --h1 "$OMNIC1" --h2 "$OMNIC2" "$HIFI"

echo
echo "Hifiasm assembly finished: $(date)"

# Check that the expected haplotype GFA files were produced
HAP1_GFA="${WORKDIR}/${PREFIX}.asm.hic.hap1.p_ctg.gfa"
HAP2_GFA="${WORKDIR}/${PREFIX}.asm.hic.hap2.p_ctg.gfa"

if [[ ! -s "$HAP1_GFA" ]]; then
    echo "ERROR: Haplotype 1 GFA was not created or is empty." >&2
    exit 1
fi

if [[ ! -s "$HAP2_GFA" ]]; then
    echo "ERROR: Haplotype 2 GFA was not created or is empty." >&2
    exit 1
fi

# Convert haplotype assemblies to FASTA and sort contigs from longest to shortest

echo
echo "Converting haplotype assemblies to FASTA: $(date)"

gfatools gfa2fa "$HAP1_GFA" | seqkit sort -l -r > "${WORKDIR}/${PREFIX}.asm.hic.hap1.p_ctg.fa"
gfatools gfa2fa "$HAP2_GFA" | seqkit sort -l -r > "${WORKDIR}/${PREFIX}.asm.hic.hap2.p_ctg.fa"

echo "FASTA conversion finished: $(date)"

# Copy Hifiasm outputs from node-local scratch to project storage
echo
echo "Copying assembly files to: $OUTDIR"

cp "${WORKDIR}/${PREFIX}.asm"* "$OUTDIR/"

# Check final results
echo
echo "Final assembly files:"
ls -lh "${OUTDIR}/${PREFIX}.asm"*

echo
echo "Haplotype 1 assembly statistics:"
seqkit stats -a "${OUTDIR}/${PREFIX}.asm.hic.hap1.p_ctg.fa"

echo
echo "Haplotype 2 assembly statistics:"
seqkit stats -a "${OUTDIR}/${PREFIX}.asm.hic.hap2.p_ctg.fa"

echo
echo "Job finished: $(date)"