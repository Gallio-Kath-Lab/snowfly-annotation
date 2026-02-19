#!/bin/bash
#SBATCH -A p31669
#SBATCH -p normal
#SBATCH --job-name="snowfly repeatmodel"
#SBATCH -N 1
#SBATCH --ntasks-per-node=52
#SBATCH -t 48:00:00
#SBATCH --mem=80G
#SBATCH --output=repeatmodeler.log
#SBATCH --mail-user=rsuhendra@u.northwestern.edu
#SBATCH --mail-type=BEGIN,END,FAIL

cd $SLURM_SUBMIT_DIR

module purge all
source activate augusco

# RepeatModeler identifies repetitive elements de novo from the genome assembly
# and outputs a consensus repeat library (snowfly-families.fa).

# Build RepeatModeler Database
BuildDatabase -name snowfly -engine ncbi /projects/b1020/Richard/snowfly/data/Chionea.hifiasm.batch2.15x.v210311.-l3-s0.5.asm.p_ctg_HiC.fasta

# Run RepeatModeler
RepeatModeler -database snowfly -threads 52 -LTRStruct
# -LTRStruct enables LTR retrotransposon structural identification, 
# which improves detection of LTR elements beyond the default RepeatScout method.


# The "chiAle1" prefix added to fasta headers is a standard genome assembly 
# identifier for Chionea alpina, useful for tracking repeat origin in downstream analyses.
cat snowfly-families.fa | seqkit fx2tab | awk '{ print "chiAle1_"$0 }' | seqkit tab2fx > snowfly-families.prefix.fa

# Splitting into known/unknown allows RepeatMasker to be run separately
# on each, giving finer control and better logging of what was masked.
cat snowfly-families.prefix.fa | seqkit fx2tab | grep -v "Unknown" | seqkit tab2fx > snowfly-families.prefix.fa.known

cat snowfly-families.prefix.fa | seqkit fx2tab | grep "Unknown" | seqkit tab2fx > snowfly-families.prefix.fa.unknown