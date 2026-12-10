#!/bin/bash

# This script will run samtools faidx, seqkit stats, assembly-stats, stats.sh, and seqtk telo to characterize the state of the Gambelia wislizenii.

set -euo pipefail

# Activate hifi_env environment
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate hifi_env

# Define variables
PROJECT="/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii"
ASSEMBLY="${PROJECT}/analyses/assembly"
OUTDIR="${ASSEMBLY}/assembly_stats"
PREFIX="Gambelia_wislizenii_11-02-2026"
HAP1="${ASSEMBLY}/${PREFIX}.asm.hic.hap1.p_ctg.fa"
HAP2="${ASSEMBLY}/${PREFIX}.asm.hic.hap2.p_ctg.fa"

# Create output directory
mkdir -p "$OUTDIR"

# Go to project directory
cd "$PROJECT"

# Verify input assemblies exist
for FILE in "$HAP1" "$HAP2"; do
    if [[ ! -f "$FILE" ]]; then
        echo "ERROR: Assembly not found: $FILE" >&2
        exit 1
    fi
done

# Start running assembly stats
echo "Assembly statistics started: $(date)"
echo

# 1) samtools faidx
echo "Running samtools faidx..."

samtools faidx "$HAP1"
samtools faidx "$HAP2"


# 2) seqkit stats
echo "Running SeqKit stats..."

seqkit stats -a "$HAP1" "$HAP2" \
    > "${OUTDIR}/seqkit_assembly_stats.txt"


# 3) assembly-stats
echo "Running assembly-stats..."

assembly-stats "$HAP1" \
    > "${OUTDIR}/hap1_assembly_stats.txt"

assembly-stats "$HAP2" \
    > "${OUTDIR}/hap2_assembly_stats.txt"


# 4) stats.sh
echo "Running BBMap stats.sh..."

stats.sh in="$HAP1" \
    > "${OUTDIR}/hap1_bbmap_stats.txt"

stats.sh in="$HAP2" \
    > "${OUTDIR}/hap2_bbmap_stats.txt"


# 5) seqtk telo
# Search assembly contigs for telomeric repeat sequences
echo "Running seqtk telo..."

seqtk telo "$HAP1" \
    > "${OUTDIR}/hap1_telomeres.txt"

seqtk telo "$HAP2" \
    > "${OUTDIR}/hap2_telomeres.txt"


# Print results
echo
echo "========================================"
echo "SeqKit statistics"
echo "========================================"
cat "${OUTDIR}/seqkit_assembly_stats.txt"

echo
echo "========================================"
echo "Haplotype 1 assembly-stats"
echo "========================================"
cat "${OUTDIR}/hap1_assembly_stats.txt"

echo
echo "========================================"
echo "Haplotype 2 assembly-stats"
echo "========================================"
cat "${OUTDIR}/hap2_assembly_stats.txt"

echo
echo "========================================"
echo "Haplotype 1 BBMap stats"
echo "========================================"
cat "${OUTDIR}/hap1_bbmap_stats.txt"

echo
echo "========================================"
echo "Haplotype 2 BBMap stats"
echo "========================================"
cat "${OUTDIR}/hap2_bbmap_stats.txt"

echo
echo "========================================"
echo "Haplotype 1 telomere results"
echo "========================================"
cat "${OUTDIR}/hap1_telomeres.txt"

echo
echo "========================================"
echo "Haplotype 2 telomere results"
echo "========================================"
cat "${OUTDIR}/hap2_telomeres.txt"

echo
echo "Assembly statistics finished: $(date)"