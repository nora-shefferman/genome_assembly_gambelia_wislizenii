#!/bin/bash
#SBATCH --job-name=gambelia_hic_map
#SBATCH --array=1-2
#SBATCH --cpus-per-task=48
#SBATCH --mem=128g
#SBATCH --time=72:00:00
#SBATCH --gres=lscratch:800
#SBATCH --output=scripts/sbatch_files/gambelia_hic_map_%A_%a.out
#SBATCH --error=scripts/sbatch_files/gambelia_hic_map_%A_%a.err
#SBATCH --mail-type=FAIL,END

# This script maps combined Omni-C reads independently to each haplotype assembly using bwa-mem3, removes duplicate alignments, filters unmapped, secondary, and supplementary records, 
# and saves name-sorted BAM files for downstream contact-map generation and scaffolding.

set -euo pipefail

# Activate hifi_env environment
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate hifi_env

# Define variables
PROJECT="/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii"
ASSEMBLY="${PROJECT}/analyses/assembly"
OUTBASE="${PROJECT}/analyses/scaffolding/hic_mapping"
PREFIX="Gambelia_wislizenii_11-02-2026"

OMNIC1="${PROJECT}/data/raw_reads/Gambelia_combined_R1.fastq.gz"
OMNIC2="${PROJECT}/data/raw_reads/Gambelia_combined_R2.fastq.gz"

THREADS="$SLURM_CPUS_PER_TASK"

# Leave some CPUs available for BAM conversion during mapping
MAP_THREADS=$(( THREADS - 4 ))

# Samtools commands run concurrently in the processing pipeline.
# Keep their combined CPU and memory requirements within the allocation.
ST_THREADS=4
SORT_MEM="2G"

# Select haplotype using the Slurm array task
# Task 1 maps to Hap1; task 2 maps to Hap2
case "$SLURM_ARRAY_TASK_ID" in
    1|2)
        HAPNAME="hap${SLURM_ARRAY_TASK_ID}"
        ;;
    *)
        echo "ERROR: Unexpected array task: $SLURM_ARRAY_TASK_ID" >&2
        exit 1
        ;;
esac

FASTA="${ASSEMBLY}/${PREFIX}.asm.hic.${HAPNAME}.p_ctg.fa"

OUTDIR="${OUTBASE}/${HAPNAME}"
INDEXDIR="${OUTDIR}/index"
WORKDIR="/lscratch/${SLURM_JOB_ID}"

IDX="${INDEXDIR}/${HAPNAME}.fa"
RAW_BAM="${WORKDIR}/${HAPNAME}.raw.bam"
FINAL_BAM="${OUTDIR}/${HAPNAME}.bwa-mem3.hic.bam"

# Create output and scratch directories
mkdir -p "$OUTDIR"
mkdir -p "$INDEXDIR"
mkdir -p "$WORKDIR"

# Go to project directory
cd "$PROJECT"

# Verify input files exist and are not empty
for FILE in "$FASTA" "$OMNIC1" "$OMNIC2"; do
    if [[ ! -s "$FILE" ]]; then
        echo "ERROR: Input file missing or empty: $FILE" >&2
        exit 1
    fi
done

# Print job information
echo "Job started: $(date)"
echo "Running on: $(hostname)"
echo "Job ID: $SLURM_JOB_ID"
echo "Array task: $SLURM_ARRAY_TASK_ID"
echo "Haplotype: $HAPNAME"
echo "Allocated CPUs: $THREADS"
echo "Mapping threads: $MAP_THREADS"
echo "Assembly: $FASTA"
echo "Omni-C R1: $OMNIC1"
echo "Omni-C R2: $OMNIC2"
echo "Output directory: $OUTDIR"
echo "Scratch directory: $WORKDIR"

echo
echo "Conda environment: $CONDA_DEFAULT_ENV"

echo
echo "bwa-mem3 version:"
bwa-mem3 version

echo
echo "Samtools version:"
samtools --version

# Create a symbolic link to the reference assembly
# Index files are stored separately from the original assembly
ln -sfn "$FASTA" "$IDX"

# Build the bwa-mem3 index
# Rebuild explicitly rather than relying on a .fai or completion marker.
# Do not run two jobs for the same haplotype/output directory concurrently.
echo
echo "Building bwa-mem3 index: $(date)"

bwa-mem3 index "$IDX"
samtools faidx "$IDX"

echo "Indexing finished: $(date)"

# Map Omni-C reads
#   -5  use the 5'-most alignment as primary for split reads
#   -S  skip mate rescue
#   -P  skip conventional paired-end pairing
#
# The same Omni-C reads are mapped independently to each haplotype.
echo
echo "Starting Omni-C mapping: $(date)"

bwa-mem3 mem \
    -5SP \
    -t "$MAP_THREADS" \
    "$IDX" \
    "$OMNIC1" \
    "$OMNIC2" \
    | samtools view \
        -@ 2 \
        -b \
        -1 \
        -o "$RAW_BAM" \
        -

samtools quickcheck -v "$RAW_BAM"

echo "Mapping finished: $(date)"

# Save mapping statistics before duplicate removal and filtering
# These retain the original mapped/unmapped alignment counts.
echo
echo "Generating raw mapping statistics..."

samtools flagstat \
    -@ "$ST_THREADS" \
    "$RAW_BAM" \
    > "${OUTDIR}/${HAPNAME}.raw.flagstat.txt"

# Process alignments
#   1. Collate records by read name for fixmate
#   2. Add mate information and mate-score tags
#   3. Sort by reference coordinate
#   4. Remove duplicate alignments
#   5. Remove unmapped, secondary, and supplementary alignments
#   6. Sort the final BAM by read name
#
# -F 0x904 removes:
#   0x004 = unmapped
#   0x100 = secondary
#   0x800 = supplementary
#
# No MAPQ threshold is applied at this stage.
echo
echo "Processing alignments: $(date)"

samtools collate \
    -@ "$ST_THREADS" \
    -O \
    -u \
    "$RAW_BAM" \
    "${WORKDIR}/${HAPNAME}.collate" \
    | samtools fixmate \
        -@ "$ST_THREADS" \
        -m \
        -u \
        - \
        - \
    | samtools sort \
        -@ "$ST_THREADS" \
        -m "$SORT_MEM" \
        -u \
        -T "${WORKDIR}/${HAPNAME}.coord" \
        - \
    | samtools markdup \
        -@ "$ST_THREADS" \
        -r \
        -s \
        -f "${OUTDIR}/${HAPNAME}.markdup_stats.txt" \
        -T "${WORKDIR}/${HAPNAME}.markdup" \
        -u \
        - \
        - \
    | samtools view \
        -u \
        -F 0x904 \
        - \
    | samtools sort \
        -n \
        -@ "$ST_THREADS" \
        -m "$SORT_MEM" \
        -T "${WORKDIR}/${HAPNAME}.name" \
        -O BAM \
        -o "${FINAL_BAM}.tmp" \
        -

# Check the temporary BAM before giving it the final filename
# quickcheck checks basic file integrity, not sorting or every record.
samtools quickcheck -v "${FINAL_BAM}.tmp"

mv "${FINAL_BAM}.tmp" "$FINAL_BAM"

echo "Alignment processing finished: $(date)"

# Generate final alignment statistics
echo
echo "Generating final BAM statistics..."

samtools flagstat \
    -@ "$ST_THREADS" \
    "$FINAL_BAM" \
    > "${OUTDIR}/${HAPNAME}.filtered.flagstat.txt"

# Save the header to document reference sequences and sort order
samtools view -H "$FINAL_BAM" \
    > "${OUTDIR}/${HAPNAME}.bam_header.sam"

# Check results
echo
echo "Final BAM:"
ls -lh "$FINAL_BAM"

echo
echo "Raw mapping statistics:"
cat "${OUTDIR}/${HAPNAME}.raw.flagstat.txt"

echo
echo "Duplicate-removal statistics:"
cat "${OUTDIR}/${HAPNAME}.markdup_stats.txt"

echo
echo "Filtered alignment statistics:"
cat "${OUTDIR}/${HAPNAME}.filtered.flagstat.txt"

echo
echo "Job finished: $(date)"