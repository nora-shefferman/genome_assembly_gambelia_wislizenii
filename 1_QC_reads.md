# 1. Read quality control and genome profiling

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

Read quality was evaluated using [`1a_fastqc.sh`](1a_fastqc.sh):

```bash 
sbatch scripts/1a_fastqc.sh
```

FastQC results are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/data/quality_control/fastqc_results/
```

FastQC evaluated per-base and per-sequence quality, base composition, GC distribution, N content, sequence lengths, duplication, overrepresented sequences, and adapter content.

### MultiQC

FastQC results from all five FASTQ files were summarized using MultiQC:

```bash 
multiqc data/quality_control/fastqc_results/ -o data/quality_control/multiqc_results/
```

The resulting MultiQC report is stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/data/quality_control/multiqc_results/
```

The four Omni-C FASTQ files showed generally high sequence quality and passed most FastQC checks.

The PacBio HiFi reads also showed high sequence quality but received FastQC flags for per-sequence GC content, sequence length distribution, and adapter content. The variable sequence-length distribution is expected for long-read sequencing and does not by itself indicate poor read quality. The GC-content and adapter-content results require interpretation in the context of PacBio HiFi sequencing.

---

## Sequence statistics

Additional read statistics were calculated using SeqKit.

The analysis was run on Biowulf using [`1b_seqkit_stats.sh`](1b_seqkit_stats.sh):

```bash 
sbatch scripts/1b_seqkit_stats.sh
```

Statistics were calculated for all five original FASTQ files using `seqkit stats`.

Results are stored at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/data/quality_control/seqkit_results/seqkit_stats.txt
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

The Biowulf module of Jellyfish 2.3.1 was used:

```bash 
module load jellyfish/2.3.1
```

The analysis was run using [`1c_jellyfish.sh`](1c_jellyfish.sh):

```bash
sbatch scripts/1c_jellyfish.sh
```

Canonical 21-mers were counted from the PacBio HiFi reads. Canonical counting treats a k-mer and its reverse complement as the same k-mer.

The resulting Jellyfish database was converted to a k-mer frequency histogram using `jellyfish histo`.

Jellyfish outputs are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/data/quality_control/jellyfish_results/
```

### GenomeScope

The resulting k-mer histogram was analyzed using [GenomeScope 2.0](http://genomescope.org/genomescope2.0/).

[View the GenomeScope analysis results](http://genomescope.org/genomescope2.0/analysis.php?code=VNnXUhEIEmGlyOWHS5TU).

GenomeScope models the k-mer frequency distribution to estimate genomic characteristics such as genome size, heterozygosity, and repetitive sequence content.

The recorded genome-size estimate was:

```text
2,435,945,215 bp ≈ 2.44 Gb
```
---

## Estimated PacBio HiFi sequencing coverage

Coverage was estimated by dividing total HiFi bases by the GenomeScope genome-size estimate:

```text
coverage = total HiFi bases / estimated genome size

101,223,029,042 / 2,435,945,215 ≈ 41.55
```

The dataset therefore provides approximately **41.6× coverage relative to the estimated genome size**.