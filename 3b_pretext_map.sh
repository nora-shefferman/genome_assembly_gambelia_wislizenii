#!/bin/bash
#SBATCH --job-name=gambelia_pretext
#SBATCH --array=1-2
#SBATCH --cpus-per-task=4
#SBATCH --mem=16g
#SBATCH --time=12:00:00
#SBATCH --output=sbatch_files/gambelia_pretext_%A_%a.out
#SBATCH --error=sbatch_files/gambelia_pretext_%A_%a.err
#SBATCH --mail-type=FAIL,END

# Convert each haplotype's mapped Omni-C BAM into a Pretext contact map.
# This script does not scaffold or modify the assembly FASTA files.

set -euo pipefail

# Activate hifi_env environment
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate hifi_env

# Define variables
PROJECT="/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii"
OUTDIR="${PROJECT}/scaffolding/pretext"

# Select haplotype
case "$SLURM_ARRAY_TASK_ID" in
    1|2)
        HAPNAME="hap${SLURM_ARRAY_TASK_ID}"
        ;;
    *)
        echo "ERROR: Unexpected array task: $SLURM_ARRAY_TASK_ID" >&2
        exit 1
        ;;
esac

BAM="${PROJECT}/scaffolding/hic_mapping/${HAPNAME}/${HAPNAME}.bwa-mem3.hic.bam"
MAP="${OUTDIR}/${HAPNAME}.pretext"

# Go to project directory and create output directory
cd "$PROJECT"
mkdir -p "$OUTDIR"

# Verify input and software
if [[ ! -s "$BAM" ]]; then
    echo "ERROR: BAM missing or empty: $BAM" >&2
    exit 1
fi

command -v samtools
command -v PretextMap

samtools quickcheck -v "$BAM"

# Print job information
echo "Job started: $(date)"
echo "Running on: $(hostname)"
echo "Job ID: $SLURM_JOB_ID"
echo "Array task: $SLURM_ARRAY_TASK_ID"
echo "Haplotype: $HAPNAME"
echo "Input BAM: $BAM"
echo "Output map: $MAP"

# Generate contact map
# -h retains the SAM header containing contig names and lengths.
# --mapq 10 excludes contacts below the selected mapping-quality threshold.
# Use standard resolution for the initial inspection.
echo
echo "Generating Pretext contact map: $(date)"

samtools view -h "$BAM" \
    | PretextMap \
        -o "$MAP" \
        --sortby length \
        --sortorder descend \
        --mapq 0 \
        --mapqLayers 0,10

# Check results
if [[ ! -s "$MAP" ]]; then
    echo "ERROR: Pretext map missing or empty: $MAP" >&2
    exit 1
fi

echo
echo "Final contact map:"
ls -lh "$MAP"

echo
echo "Job finished: $(date)"