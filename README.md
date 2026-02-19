# Snowfly Genome Annotation Pipeline

This repository contains the scripts used to generate the genome annotation for *Chionea* sp. as described in *Chionea et al*. The pipeline takes a raw genome assembly and RNA-seq reads as input, and produces a final gene annotation in GFF3 format. Below is a description of each step, the tools involved, and the expected inputs and outputs.

---

## Dependencies (detailed versioning included in Supplemental Tables)

- STAR
- SAMtools
- BlobTools
- BLAST+ (blastn, blastx, blastp)
- seqtk
- RepeatModeler / RepeatMasker
- BRAKER3 (via Singularity)
- AGAT
- Stringtie, Strawberry, Scallop
- Portcullis
- TransDecoder
- Mikado

---

## Pipeline Overview

### Step 1: Align RNA-seq reads to the genome — `align.sh`
RNA-seq reads from five tissues (female abdomen, male abdomen, antennae, head, thorax) are aligned to the genome assembly using **STAR**. The STAR index is built once from the genome FASTA. Alignments are output as coordinate-sorted BAM files and indexed with SAMtools. STAR is run with options recommended for downstream use with Stringtie (`--outSAMstrandField intronMotif`, `--outFilterIntronMotifs RemoveNoncanonical`). The maximum intron size is set to 50,000 bp.

**Output:** `snowfly_*_Aligned.sortedByCoord.out.bam` for each tissue.

---

### Step 2: Clean the assembly with BlobTools — `blobtools.sh`
**BlobTools** is used to identify and remove non-arthropod contamination from the assembly. This requires: (1) a BLAST search of the assembly against the NCBI `nt` database for taxonomic assignment, and (2) a merged, coverage-indexed BAM file from Step 1. Scaffolds not assigned to Arthropoda (or with no BLAST hit) are removed using `seqtk`.

**Output:** `Chionea_cleaned_v2.fasta` — a cleaned assembly.

---

### Step 3: Realign to the cleaned assembly
If scaffolds were removed in Step 2, re-run `align.sh` with the cleaned assembly as the reference to generate updated BAM files for downstream steps.

---

### Step 4: Repeat identification and masking — `repeatmodeler.sh`, `repeatmasker.sh`
**RepeatModeler** builds a de novo repeat library from the cleaned assembly. The library is split into known and unknown elements. **RepeatMasker** is then run in four sequential rounds, each taking the output of the previous as input:
1. Simple/low-complexity repeats
2. Diptera repeats from Repbase
3. Known elements from the RepeatModeler library
4. Unknown elements from the RepeatModeler library

All repeat annotations are combined and used to softmask the genome (lowercase masking), which is required by BRAKER.

**Output:** `Chionea_cleaned_v2.softmasked.fasta`

---

### Step 5: Gene prediction with BRAKER3 — `braker.sh`
**BRAKER3** is run using the softmasked genome, the five tissue BAM files from Step 3, and a Diptera protein library from OrthoDB as evidence. BRAKER trains Augustus and produces gene predictions. The output GTF is converted to GFF3 format using AGAT for compatibility with Mikado.

**Output:** `braker.gff`

---

### Step 6: Transcriptome assembly — `transcriptomes.sh`
Three transcriptome assemblers are run on each of the five tissue BAM files to maximize transcript diversity:
- **Stringtie** (multithreaded, `--conservative` mode)
- **Strawberry** (multithreaded)
- **Scallop** (single-threaded)

This yields 15 GTF files (5 tissues × 3 tools), which are listed in `config.txt` for Mikado.

**Output:** 15 GTF files across `stringtie/`, `strawberry/`, and `scallop/` directories.

---

### Step 7: Annotation merging with Mikado — `mikado.sh`, `config.txt`
**Mikado** integrates all transcript assemblies and BRAKER predictions to select the best gene models at each locus. The pipeline involves:
1. **Portcullis** — identifies high-confidence splice junctions from BAM files
2. **Mikado configure** — sets up the run using `config.txt`, a Diptera Swissprot protein database, the genome, and junction evidence
3. **Mikado prepare** — merges all input GTFs into a unified transcript set
4. **BLAST** — aligns prepared transcripts against the Swissprot protein database
5. **TransDecoder** — predicts ORFs within transcripts, aided by blastp homology
6. **Mikado serialise** — loads all evidence into a database
7. **Mikado pick** — selects the optimal transcript model at each locus

**Output:** Final genome annotation in GFF3 format.

---

## Notes
- SLURM directives in each `.sh` file are configured for the Quest HPC cluster at Northwestern University. Adjust account names, partitions, and resource requests as needed for your system.
- Absolute file paths in the scripts point to cluster-specific locations and will need to be updated.
- See inline comments in each script for additional usage notes and parameter justifications.