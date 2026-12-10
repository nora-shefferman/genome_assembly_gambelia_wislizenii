# *Gambelia wislizenii* Genome Assembly

This repository documents the genome assembly workflow for *Gambelia wislizenii* (long-nosed leopard lizard).

Analyses are performed on the NIH Biowulf computing cluster.

This project uses publicly available sequencing data generated as part of the Vertebrate Genomes Project (VGP) and associated California conservation genetics work.

---

## Project information

**Species:** *Gambelia wislizenii*  
**Common name:** Long-nosed leopard lizard  
**NCBI Taxonomy ID:** 43593  
**BioProject:** [PRJNA1126708](https://www.ncbi.nlm.nih.gov/bioproject/PRJNA1126708)

Project directory on Biowulf:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/
```
---

## Sequencing data

Sequencing data were identified through the NCBI BioProject and Sequence Read Archive (SRA).

Three SRA runs are used for this project:

| SRA run | Sequencing data | Download size | Bases | Purpose |
|---|---|---:|---:|---|
| SRR29647190 | PacBio HiFi | 59.6 GB | 101.2 Gb | De novo genome assembly |
| SRR29647188 | Dovetail Omni-C | 20.1 GB | 60.9 Gb | Genome scaffolding |
| SRR29647189 | Dovetail Omni-C | 29.4 GB | 89.0 Gb | Genome scaffolding |

Download sizes refer to the source data and are distinct from the resulting compressed FASTQ sizes.

The two Dovetail Omni-C runs represent the same library and sample and are combined for downstream scaffolding.

---

## Project workflow

| Stage | Documentation | Scripts |
|---|---|---|
| 0. Download and prepare reads | [Download sequencing data](0_download_read_data.md) | [`0a_download_read_data.sh`](0a_download_read_data.sh) |
| 1. Read QC and genome profiling | [Read quality control](1_QC_reads.md) | [`1a_fastqc.sh`](1a_fastqc.sh), [`1b_seqkit_stats.sh`](1b_seqkit_stats.sh), [`1c_jellyfish.sh`](1c_jellyfish.sh) |
| 2. Assembly and characterization | [Genome assembly](2_assembly.md) | [`2a_hifiasm_assembly.sh`](2a_hifiasm_assembly.sh), [`2b_assembly_stats.sh`](2b_assembly_stats.sh) |
| 3. Omni-C mapping, contact maps, and scaffolding | [Scaffolding workflow](3_scaffolding.md) | [`3a_hic_mapping.sh`](3a_hic_mapping.sh), [`3b_pretext_map.sh`](3b_pretext_map.sh) |

---

## Software environment

A custom Conda environment is used to manage software for read QC, genome assembly, assembly characterization, Omni-C mapping, and contact-map generation.

**Environment name:** `hifi_env`

### Setting up Mamba on Biowulf

For a new installation:

```bash
mamba_install
```

For this project, Miniforge is installed at:

```text 
/data/sheffermannm/conda
```

If `mamba_install` reports that this directory already exists, Miniforge has already been installed and does not need to be reinstalled.

The initial setup used Conda 26.1.1 and Mamba 2.5.0.


### Creating the environment

The following command lists the current intended software set.

```bash 
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate base

mamba create -n hifi_env \
    -c conda-forge \
    -c bioconda \
    --strict-channel-priority \
    hifiasm \
    fastqc \
    multiqc \
    gfatools \
    assembly-stats \
    seqkit \
    seqtk \
    tidk \
    samtools \
    bamtools \
    compleasm \
    ncbi-datasets-cli \
    snakemake \
    bbmap \
    bwa-mem3 \
    pretextmap
```

### Activating the environment
In subsequent Biowulf sessions, activate the environment with:

```bash 
source /data/sheffermannm/conda/etc/profile.d/conda.sh
conda activate hifi_env
```

### Software

| Software | Purpose |
|---|---|
| `hifiasm` | PacBio HiFi genome assembly |
| `fastqc` | Read quality control |
| `multiqc` | Aggregate QC reports |
| `gfatools` | Manipulate and inspect GFA assembly graphs |
| `assembly-stats` | Calculate genome assembly statistics |
| `seqkit` | FASTA/FASTQ manipulation and statistics |
| `seqtk` | FASTA/FASTQ sequence processing |
| `tidk` | Telomere identification and analysis |
| `samtools` | SAM/BAM/CRAM manipulation |
| `bamtools` | BAM file manipulation and statistics |
| `compleasm` | Genome assembly completeness assessment |
| `ncbi-datasets-cli` | Access NCBI Datasets from the command line |
| `snakemake` | Workflow management and automation for reproducible bioinformatics pipelines |
| `bbmap` | Sequence analysis toolkit; provides stats.sh for assembly statistics |
| `bwa-mem3` | Map Omni-C reads to assembly references |
| `pretextmap` | Provides `PretextMap` for contact-map generation |

Jellyfish is run using the Biowulf module rather than the Conda environment:

```bash 
module load jellyfish/2.3.1
```
---