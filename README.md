# *Gambelia wislizenii* Genome Assembly

This repository documents the genome assembly workflow for *Gambelia wislizenii* (long-nosed leopard lizard) using:

- PacBio HiFi long reads for de novo genome assembly
- Dovetail Omni-C paired-end reads for scaffolding
- NIH Biowulf for data storage and analysis
- GitHub for scripts and documentation

> **Note:** Raw sequencing data and other large analysis files are stored on Biowulf and are not committed to this repository.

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

## Project workflow

The overall genome assembly workflow includes:

1. Retrieve publicly available sequencing data
2. Perform quality control of PacBio HiFi and Omni-C reads
3. Estimate genome size and heterozygosity from k-mer distributions
4. Assemble PacBio HiFi long reads
5. Evaluate the initial genome assembly
6. Scaffold the assembly using Dovetail Omni-C data
7. Evaluate the scaffolded assembly
8. Document software, parameters, and outputs for each stage

---

## Repository structure

Analysis scripts are maintained in the `scripts/` directory. Raw sequencing data and large analysis outputs are stored on NIH Biowulf and are not tracked with Git.

```text
Gambelia_wislizenii/
├── README.md
├── .gitignore
├── scripts/
│   ├── download_read_data.sh
│   ├── fastqc.sh
│   ├── seqkit_stats.sh
│   ├── jellyfish.sh
│   ├── hifiasm_assembly.sh
│   └── assembly_stats.sh
├── raw_reads/
├── fastqc_results/
├── multiqc_results/
├── seqkit_results/
├── jellyfish_results/
├── assembly/
│   └── assembly_stats/
└── sbatch_files/
```

---

## Software environment

A custom Conda environment is used to manage software required for read quality control, genome characterization, HiFi genome assembly, assembly manipulation, and assembly quality assessment.

The environment was created on NIH Biowulf using Miniforge/Mamba.

**Environment name:** `hifi_env`

### Setting up Mamba on Biowulf

Mamba/Miniforge can be installed on Biowulf using:

```bash 
mamba_install
```

For this project, Miniforge is installed in:

```text 
/data/sheffermannm/conda
```

If `mamba_install` reports that this directory already exists, Miniforge has already been installed and does not need to be reinstalled.

The Conda installation can be loaded with:

```bash
source /data/sheffermannm/conda/etc/profile.d/conda.sh
```

The initial environment setup used:

```text 
Conda 26.1.1
Mamba 2.5.0
```

### Creating the environment

The `hifi_env` environment can be created with:

```bash 
mamba create -n hifi_env \
    -c conda-forge \
    -c bioconda \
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
    snakemake
```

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

Jellyfish is run using the Biowulf module rather than the Conda environment:

```bash 
module load jellyfish/2.3.1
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

The two Dovetail Omni-C runs represent the same library and sample and are combined for downstream scaffolding.

---

## Downloading the sequencing data

Raw sequencing reads were downloaded from the NCBI Sequence Read Archive.

The download was performed on Biowulf using [`scripts/download_read_data.sh`](scripts/download_read_data.sh).

Because downloading and processing the sequencing data takes several hours, the script was submitted as a Slurm batch job:

```bash
sbatch scripts/download_read_data.sh
```

Raw reads are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/raw_reads/
```

### Downloaded FASTQ files

The resulting compressed FASTQ files are:

```text 
SRR29647188_R1.fastq.gz
SRR29647188_R2.fastq.gz
SRR29647189_R1.fastq.gz
SRR29647189_R2.fastq.gz
SRR29647190.fastq.gz
```

Approximate compressed file sizes:

| File | Size |
|---|---:|
| SRR29647188_R1.fastq.gz | 16 GB |
| SRR29647188_R2.fastq.gz | 16 GB |
| SRR29647189_R1.fastq.gz | 23 GB |
| SRR29647189_R2.fastq.gz | 24 GB |
| SRR29647190.fastq.gz | 70 GB |

---

## Read-count validation

After downloading the sequencing data, the FASTQ files were checked to confirm that they existed and contained the expected number of reads.

Read counts were calculated from the number of lines in each FASTQ file:

```bash 
for f in raw_reads/*.fastq.gz; do
    echo -n "$(basename "$f"): "
    echo $(( $(zcat "$f" | wc -l) / 4 ))
done
```

### Omni-C read counts

| SRA run | R1 reads | R2 reads |
|---|---:|---:|
| SRR29647188 | 201,515,272 | 201,515,272 |
| SRR29647189 | 294,852,162 | 294,852,162 |

Total number of Omni-C read pairs across both runs:

```text 
496,367,434
```

### PacBio HiFi read count

| SRA run | Reads |
|---|---:|
| SRR29647190 | 7,750,914 |

---

## Combining Dovetail Omni-C runs

`SRR29647188` and `SRR29647189` are two sequencing runs from the same Omni-C library and sample. They were combined so that downstream scaffolding can be performed using a single R1 file and a single R2 file.

Because gzip-compressed FASTQ files can be concatenated directly, the two R1 files were combined with:

```bash 
cat \
    raw_reads/SRR29647188_R1.fastq.gz \
    raw_reads/SRR29647189_R1.fastq.gz \
    > raw_reads/Gambelia_combined_R1.fastq.gz
```

The R2 files were combined with:

```bash
cat \
    raw_reads/SRR29647188_R2.fastq.gz \
    raw_reads/SRR29647189_R2.fastq.gz \
    > raw_reads/Gambelia_combined_R2.fastq.gz
```

The resulting files are:

```text 
Gambelia_combined_R1.fastq.gz
Gambelia_combined_R2.fastq.gz
```

Each combined FASTQ file contains:

```text
496,367,434 reads
```
---

## Read quality control

Quality control was performed on the five original FASTQ files prior to downstream analysis:

```text
SRR29647188_R1.fastq.gz
SRR29647188_R2.fastq.gz
SRR29647189_R1.fastq.gz
SRR29647189_R2.fastq.gz
SRR29647190.fastq.gz
```

The four `SRR29647188` and `SRR29647189` files contain paired-end Dovetail Omni-C reads, while `SRR29647190` contains PacBio HiFi reads. The combined Omni-C runs will be used for downstream analysis, but QC was performed on the separate run files to ensure that the data looked good before moving forward. 

### FastQC

Read quality was evaluated using FastQC.

Because of the size of the sequencing datasets, FastQC was run as a Slurm batch job using [`scripts/fastqc.sh`](scripts/fastqc.sh):

```bash 
sbatch scripts/fastqc.sh
```

FastQC results are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/fastqc_results/
```

FastQC was used to evaluate metrics including:

- per-base sequence quality
- per-sequence quality scores
- per-base sequence content
- per-sequence GC content
- per-base N content
- sequence length distribution
- sequence duplication levels
- overrepresented sequences
- adapter content

### MultiQC

FastQC results from all five FASTQ files were summarized using MultiQC:

```bash 
multiqc fastqc_results/ -o multiqc_results/
```

The resulting MultiQC report is stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/multiqc_results/
```

Overall, the four Omni-C FASTQ files showed generally high sequence quality and passed most FastQC checks.

The PacBio HiFi reads also showed high sequence quality but received FastQC flags for per-sequence GC content, sequence length distribution, and adapter content. The variable sequence-length distribution is expected for long-read sequencing and does not by itself indicate poor read quality. The GC-content and adapter-content results require interpretation in the context of PacBio HiFi sequencing.

---

## Sequence statistics

Additional read statistics were calculated using SeqKit.

The analysis was run on Biowulf using [`scripts/seqkit_stats.sh`](scripts/seqkit_stats.sh):

```bash 
sbatch scripts/seqkit_stats.sh
```

Statistics were calculated for all five original FASTQ files using `seqkit stats`.

Results are stored at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/seqkit_results/seqkit_stats.txt
```

### SeqKit summary

| Dataset | Type | Reads | Total bases | Avg read length | N50 | Q20 | Q30 |
|---|---|---:|---:|---:|---:|---:|---:|
| SRR29647188 R1 | Omni-C | 201,515,272 | 30.43 Gb | 151 bp | 151 bp | 95.35% | 89.36% |
| SRR29647188 R2 | Omni-C | 201,515,272 | 30.43 Gb | 151 bp | 151 bp | 94.07% | 86.41% |
| SRR29647189 R1 | Omni-C | 294,852,162 | 44.52 Gb | 151 bp | 151 bp | 95.38% | 89.42% |
| SRR29647189 R2 | Omni-C | 294,852,162 | 44.52 Gb | 151 bp | 151 bp | 94.05% | 86.45% |
| SRR29647190 | PacBio HiFi | 7,750,914 | 101.22 Gb | 13,059.5 bp | 13,378 bp | 98.70% | 97.03% |

The PacBio HiFi dataset contains approximately 101.2 Gb of sequence. Reads have a mean length of approximately 13.1 kb and a read N50 of approximately 13.4 kb. Approximately 97% of bases have a Phred quality score of at least Q30.

---

## K-mer analysis and genome profiling

A 21-mer frequency distribution was generated from the PacBio HiFi reads using Jellyfish for genome characterization with GenomeScope 2.0.

### Jellyfish

The Biowulf installation of Jellyfish 2.3.1 was used:

```bash 
module load jellyfish/2.3.1
```

The analysis was run as a Slurm batch job using [`scripts/jellyfish.sh`](scripts/jellyfish.sh):

```bash
sbatch scripts/jellyfish.sh
```

Canonical 21-mers were counted from the PacBio HiFi reads. Canonical counting treats a k-mer and its reverse complement as the same k-mer.

The resulting Jellyfish database was converted to a k-mer frequency histogram using `jellyfish histo`.

Jellyfish outputs are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/jellyfish_results/
```

### GenomeScope

The resulting k-mer histogram was analyzed using [GenomeScope 2.0](http://genomescope.org/genomescope2.0/).

[View the GenomeScope analysis results](http://genomescope.org/genomescope2.0/analysis.php?code=VNnXUhEIEmGlyOWHS5TU).

GenomeScope models the k-mer frequency distribution to estimate genomic characteristics such as genome size, heterozygosity, and repetitive sequence content.

### Genome size estimate

The current GenomeScope analysis estimated a genome size of approximately:

```text 
2,435,945,215 bp
```

or approximately:

```text 
2.44 Gb
```

---

## Estimated PacBio HiFi sequencing coverage

PacBio HiFi sequencing coverage was estimated as:

```text 
coverage = total HiFi sequence / estimated genome size
```

The PacBio HiFi dataset contains:

```text
101,223,029,042 bp
```

Using the GenomeScope genome-size estimate:

```text 
2,435,945,215 bp
```

the estimated sequencing coverage is:

```text 
101,223,029,042 / 2,435,945,215 = 41.55
```

Therefore, the PacBio HiFi dataset provides approximately:

```text 
41.6× coverage
```

of the estimated genome.

## HiFi genome assembly

A haplotype-resolved genome assembly was generated with Hifiasm using the PacBio HiFi reads together with the paired-end Dovetail Omni-C data.

The assembly used:
```text
PacBio HiFi:
SRR29647190.fastq.gz

Combined Omni-C:
Gambelia_combined_R1.fastq.gz
Gambelia_combined_R2.fastq.gz
```

The analysis was run as a Slurm batch job using [`scripts/hifiasm_assembly.sh`](scripts/hifiasm_assembly.sh):
```bash
sbatch scripts/hifiasm_assembly.sh
```

Hifiasm was run with 64 threads and incorporated the Omni-C paired-end reads using the --h1 and --h2 options:
```bash
hifiasm \
    -o "${WORKDIR}/${PREFIX}.asm" \
    -t "$THREADS" \
    --h1 "$OMNIC1" \
    --h2 "$OMNIC2" \
    "$HIFI"
```

Large intermediate files were generated using node-local /lscratch storage. Final Hifiasm outputs were copied to the project assembly directory after successful completion.

Hifiasm generated haplotype-resolved assembly graphs for haplotypes 1 and 2.

The primary contig GFA files were converted to FASTA using gfatools and sorted from longest to shortest using SeqKit:
```bash
gfatools gfa2fa "$HAP1_GFA" | \
    seqkit sort -l -r \
    > "${WORKDIR}/${PREFIX}.asm.hic.hap1.p_ctg.fa"

gfatools gfa2fa "$HAP2_GFA" | \
    seqkit sort -l -r \
    > "${WORKDIR}/${PREFIX}.asm.hic.hap2.p_ctg.fa"
```

The resulting haplotype FASTA assemblies are:
```text
Gambelia_wislizenii_11-02-2026.asm.hic.hap1.p_ctg.fa
Gambelia_wislizenii_11-02-2026.asm.hic.hap2.p_ctg.fa
```

Assembly outputs are stored on Biowulf at:
```text
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/assembly/
```

## Assembly characterization

Initial assembly statistics were calculated separately for the two haplotype assemblies using:

- `samtools faidx`
- `seqkit stats`
- `assembly-stats`
- BBMap `stats.sh`
- `seqtk telo`

The commands are documented in [`scripts/assembly_stats.sh`](scripts/assembly_stats.sh).

Because these analyses run quickly, the script was run interactively:

```bash
bash scripts/assembly_stats.sh
```

Results are stored at:

```text
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/assembly/assembly_stats/
```

### Assembly summary

| Metric | Haplotype 1 | Haplotype 2 |
|---|---:|---:|
| Assembly size | 2,467,500,441 bp (2.468 Gb) | 2,466,133,601 bp (2.466 Gb) |
| Number of contigs | 127 | 76 |
| Average contig length | 19,429,137 bp (19.43 Mb) | 32,449,126 bp (32.45 Mb) |
| Longest contig | 337,474,785 bp (337.47 Mb) | 378,702,674 bp (378.70 Mb) |
| N50 | 166,473,497 bp (166.47 Mb) | 266,067,244 bp (266.07 Mb) |
| L50 | 5 contigs | 4 contigs |
| N90 | 28,425,706 bp (28.43 Mb) | 29,256,753 bp (29.26 Mb) |
| L90 | 23 contigs | 16 contigs |
| GC content | 42.39% | 42.36% |
| Gaps / N bases | 0 | 0 |
| Contigs >50 kb | 90 | 61 |
| Assembly in contigs >50 kb | 99.95% | 99.98% |

The two haplotype assemblies are very similar in total size, at approximately 2.47 Gb each, and both are close to the approximately 2.44 Gb genome-size estimate obtained from GenomeScope.

Haplotype 2 is more contiguous than haplotype 1 based on several assembly statistics. Haplotype 2 contains fewer contigs (76 versus 127), has a larger N50 (266.1 Mb versus 166.5 Mb), a larger maximum contig (378.7 Mb versus 337.5 Mb), and requires fewer contigs to reach 50% of the total assembly length (L50 = 4 versus 5).

Both assemblies contain no gaps or ambiguous `N` bases.

### FASTA indexing

Each haplotype FASTA was indexed using `samtools faidx`:

```bash
samtools faidx "$HAP1"
samtools faidx "$HAP2"
```

The resulting `.fai` index files are retained alongside their corresponding assembly FASTA files.

### SeqKit

Assembly statistics for both haplotypes were generated with:

```bash
seqkit stats -a "$HAP1" "$HAP2" \
    > "${OUTDIR}/seqkit_assembly_stats.txt"
```

### assembly-stats

Additional contiguity statistics were generated separately for each haplotype:

```bash
assembly-stats "$HAP1" \
    > "${OUTDIR}/hap1_assembly_stats.txt"

assembly-stats "$HAP2" \
    > "${OUTDIR}/hap2_assembly_stats.txt"
```

### BBMap stats.sh

BBMap `stats.sh` was used to independently summarize assembly size, GC content, contig counts, N50/L50, N90/L90, maximum contig length, and gap content:

```bash
stats.sh in="$HAP1" \
    > "${OUTDIR}/hap1_bbmap_stats.txt"

stats.sh in="$HAP2" \
    > "${OUTDIR}/hap2_bbmap_stats.txt"
```

### Telomere screening

Putative telomeric repeat sequences were identified in each haplotype assembly using `seqtk telo`:

```bash
seqtk telo "$HAP1" \
    > "${OUTDIR}/hap1_telomeres.txt"

seqtk telo "$HAP2" \
    > "${OUTDIR}/hap2_telomeres.txt"
```

Telomeric sequence was detected on 29 contigs in haplotype 1 and 25 contigs in haplotype 2.

| Assembly | Contigs with telomeric sequence | Contigs with telomeric sequence at both ends |
|---|---:|---:|
| Haplotype 1 | 29 | 4 |
| Haplotype 2 | 25 | 3 |

Four haplotype 1 contigs and three haplotype 2 contigs contained putative telomeric repeat sequence at both ends. These represent candidate telomere-to-telomere contigs, although additional assembly validation is required before interpreting them as complete chromosomes.

#### Haplotype 1 candidate double-ended contigs

```text
h1tg000016l
h1tg000018l
h1tg000024l
h1tg000030l
```

#### Haplotype 2 candidate double-ended contigs

```text
h2tg000001l
h2tg000017l
h2tg000018l
```