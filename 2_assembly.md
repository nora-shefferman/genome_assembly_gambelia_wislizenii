# 2. HiFi genome assembly and characterization 

## HiFi genome assembly
A haplotype-resolved genome assembly was generated with Hifiasm using the PacBio HiFi reads together with the paired-end Dovetail Omni-C data.

### Inputs

```text
PacBio HiFi:
data/raw_reads/SRR29647190.fastq.gz

Combined Omni-C:
data/raw_reads/Gambelia_combined_R1.fastq.gz
data/raw_reads/Gambelia_combined_R2.fastq.gz
```

### Submission

The analysis was run using [`2a_hifiasm_assembly.sh`](2a_hifiasm_assembly.sh):

```bash
sbatch scripts/2a_hifiasm_assembly.sh
```

Hifiasm used 64 threads and incorporated the Omni-C paired-end reads using the --h1 and --h2 options.

Large intermediate files were generated in node-local `/lscratch`. Outputs were copied to permanent project storage after successful completion.

### GFA-to-FASTA conversion

Haplotype primary-contig graphs were converted to FASTA and sorted from longest to shortest:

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
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/analyses/assembly/
```

These are the pre-scaffolding contig assemblies used for subsequent Omni-C mapping.

## Assembly characterization

Both haplotypes were characterized using `samtools faidx`, `seqkit stats`, `assembly-stats`, BBMap `stats.sh`, and `seqtk telo`.

The commands are documented in [`2b_assembly_stats.sh`](2b_assembly_stats.sh).

The script was run interactively:

```bash
bash scripts/2b_assembly_stats.sh
```

Results are stored at:

```text
/data/Wilson_Lab/projects/Group_Genome_Assembly/Gambelia_wislizenii/analyses/assembly/assembly_stats/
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

Both haplotypes are approximately 2.47 Gb, close to the recorded GenomeScope estimate of 2.44 Gb.

Haplotype 2 is more contiguous by these metrics: it has fewer contigs, a larger N50, and a larger longest contig. These statistics describe contiguity; they do not by themselves establish sequence accuracy, completeness, or correct haplotype phasing.

Both assemblies contain no gaps or ambiguous `N` bases.

### Assembly statistics

`samtools faidx` generated FASTA indexes, which are retained alongside their corresponding assembly FASTA files.

`seqkit stats`, `assembly-stats`, and BBMap `stats.sh` summarized assembly size, contig counts, contig lengths, N50/L50, GC content, and gap content. Results were consolidated in the assembly summary above.


### Telomere screening

`seqtk telo` was used to identify putative telomeric regions in each haplotype assembly.

| Metric | Haplotype 1 | Haplotype 2 |
|---|---:|---:|
| Reported telomeric regions | 33 | 28 |
| Contigs with reported telomeric sequence | 29 | 25 |
| Contigs with separate terminal calls at both ends | 4 | 3 |

These counts describe detected regions and contigs, not individual telomeric repeat units.

#### Contigs with separate terminal calls at both ends

Haplotype 1:

```text
h1tg000016l
h1tg000018l
h1tg000024l
h1tg000030l
```

Haplotype 2:

```text
h2tg000001l
h2tg000017l
h2tg000018l
```

These contigs are candidates for further evaluation as telomere-to-telomere contigs, not confirmed complete chromosomes.

---