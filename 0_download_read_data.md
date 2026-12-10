# 0. Downloading and preparing sequencing data

## Downloading the sequencing data
Raw sequencing reads were downloaded from the NCBI Sequence Read Archive.

The download was performed on Biowulf using [`0a_download_read_data.sh`](0a_download_read_data.sh).

The script was submitted as a Slurm batch job:

```bash
sbatch scripts/0a_download_read_data.sh
```

Raw reads are stored on Biowulf at:

```text 
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/data/raw_reads/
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
for f in data/raw_reads/*.fastq.gz; do
    echo -n "$(basename "$f"): "
    echo $(( $(zcat "$f" | wc -l) / 4 ))
done
```

### Omni-C read counts

| SRA run | R1 reads | R2 reads |
|---|---:|---:|
| SRR29647188 | 201,515,272 | 201,515,272 |
| SRR29647189 | 294,852,162 | 294,852,162 |

The two runs contain a combined total of **496,367,434 read pairs**.

### PacBio HiFi read count

| SRA run | Reads |
|---|---:|
| SRR29647190 | 7,750,914 |

---

## Combining Dovetail Omni-C runs

`SRR29647188` and `SRR29647189` are two sequencing runs from the same Omni-C library and sample. They were combined so that downstream scaffolding can be performed using a single R1 file and a single R2 file.

Commands were run from the project root.

### Combine R1 files

```bash 
cat \
    data/raw_reads/SRR29647188_R1.fastq.gz \
    data/raw_reads/SRR29647189_R1.fastq.gz \
    > data/raw_reads/Gambelia_combined_R1.fastq.gz
```

### Combine R2 files

```bash
cat \
    data/raw_reads/SRR29647188_R2.fastq.gz \
    data/raw_reads/SRR29647189_R2.fastq.gz \
    > data/raw_reads/Gambelia_combined_R2.fastq.gz
```

The resulting files are:

```text 
Gambelia_combined_R1.fastq.gz
Gambelia_combined_R2.fastq.gz
```

Each combined FASTQ file contains **496,367,434 reads**.

---