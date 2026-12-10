# 3. Omni-C mapping and scaffolding

## Omni-C mapping

Combined Dovetail Omni-C reads were mapped independently to each haplotype assembly using bwa-mem3.

The same reads were mapped separately to Hap1 and Hap2 rather than to a combined haplotype reference.

### Inputs

```text
Haplotype assemblies:
analyses/assembly/Gambelia_wislizenii_11-02-2026.asm.hic.hap1.p_ctg.fa
analyses/assembly/Gambelia_wislizenii_11-02-2026.asm.hic.hap2.p_ctg.fa

Combined Omni-C:
data/raw_reads/Gambelia_combined_R1.fastq.gz
data/raw_reads/Gambelia_combined_R2.fastq.gz
```

### Submission

The analysis was run using [`3a_hic_mapping.sh`](3a_hic_mapping.sh):

```bash
sbatch scripts/3a_hic_mapping.sh
```

Mapping outputs are stored on Biowulf at:

```text
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/analyses/scaffolding/hic_mapping/
```

A Slurm array was used to map each haplotype independently:

| Array task | Reference |
|---|---|
| 1 | Haplotype 1 |
| 2 | Haplotype 2 |

Each task requested 48 CPUs, 128 GB memory, and 800 GB of node-local scratch space.

### Mapping and alignment processing

Bwa-mem3 indexes were generated separately for each haplotype. Mapping used 44 threads and the `-5SP` options to adjust split-read handling and disable conventional paired-end pairing and mate rescue.

Alignments were grouped by read name, processed with `samtools fixmate`, and sorted by reference coordinate before duplicate removal.

Duplicate alignments were removed using `samtools markdup`. Unmapped, secondary, and supplementary records were then excluded, and the final BAMs were sorted by read name.

No mapping-quality threshold was applied during BAM preparation.

Large intermediate files were stored in node-local `/lscratch`. Final BAMs and mapping summaries were retained in project storage.

### Outputs

```text
analyses/scaffolding/hic_mapping/
├── hap1/
│   ├── index/
│   ├── hap1.bwa-mem3.hic.bam
│   ├── hap1.raw.flagstat.txt
│   ├── hap1.filtered.flagstat.txt
│   ├── hap1.markdup_stats.txt
│   └── hap1.bam_header.sam
└── hap2/
    ├── index/
    ├── hap2.bwa-mem3.hic.bam
    ├── hap2.raw.flagstat.txt
    ├── hap2.filtered.flagstat.txt
    ├── hap2.markdup_stats.txt
    └── hap2.bam_header.sam
```

---

## Pretext contact-map generation

Processed Omni-C alignments were converted to Pretext contact maps for each haplotype using PretextMap.

### Inputs

```text
analyses/scaffolding/hic_mapping/hap1/hap1.bwa-mem3.hic.bam
analyses/scaffolding/hic_mapping/hap2/hap2.bwa-mem3.hic.bam
```

### Submission

The analysis was run using [`3b_pretext_map.sh`](3b_pretext_map.sh):

```bash
sbatch scripts/3b_pretext_map.sh
```

A Slurm array was used to generate one contact map per haplotype. Each task requested 4 CPUs and 16 GB memory.

### Contact-map generation

BAM alignments were converted to SAM with the header retained and piped into PretextMap.

Contact maps were generated with a minimum mapping quality of 0 using `--mapq 0`.

Contigs were displayed from longest to shortest.

Mapping-quality filtering was applied during contact-map generation and did not modify the source BAMs.

Contact maps are stored on Biowulf at:

```text
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/analyses/scaffolding/pretext/
```
---