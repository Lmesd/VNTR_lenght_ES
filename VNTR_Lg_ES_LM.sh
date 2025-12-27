#!/bin/bash

# ==============================================================================
# ADAPTATION DU SCRIPT MUKAMEL POUR MUC1 (Estimation de longueur)
# Auteur: Assistant (basé sur Mukamel et al., Science 2021)
# ==============================================================================

# 1. CONFIGURATION
# ----------------
# Chemin vers votre génome de référence (obligatoire pour les CRAM)
REF_GENOME="/chemin/vers/votre/genome_hg38.fa"

# Coordonnées MUC1 (Build hg38 - À VÉRIFIER si vous êtes en hg19)
# VNTR (Région cible)
REGION_VNTR="chr1:155160963-155162030"

# Régions de Contrôle (Exons flanquants stables pour normaliser)
# On prend une zone juste avant et juste après le VNTR pour avoir la couverture locale
REGION_CONTROL="chr1:155158000-155159000" 

# Fichier de sortie
OUTPUT_FILE="muc1_vntr_results.txt"
echo -e "SampleID\tReads_VNTR\tReads_Control\tRatio_Length_Score" > $OUTPUT_FILE

# 2. FONCTION DE COMPTAGE (La logique exacte de Mukamel)
# ------------------------------------------------------
count_reads() {
    local BAM=$1
    local REGION=$2
    
    # Les flags utilisés par Mukamel (83,99,147,163 = Proper Pair mapped)
    # J'ai gardé la logique exacte de votre snippet awk
    samtools view -T $REF_GENOME $BAM $REGION \
    | awk '$2==83 || $2==99 || $2==147 || $2==163 || $2==81 || $2==97 || $2==145 || $2==161 {ctr++} END {if (ctr=="") print 0; else print ctr}'
}

# 3. BOUCLE SUR VOS FICHIERS
# --------------------------
# Remplacez *.cram par *.bam si nécessaire
for FILE in /chemin/vers/vos/donnees/*.cram; do
    
    # Extraction du nom de l'échantillon (basename)
    SAMPLE_ID=$(basename "$FILE" .cram)
    
    echo "Traitement de $SAMPLE_ID..."

    # A. Compter les lectures dans le VNTR (Le numérateur)
    COUNT_VNTR=$(count_reads "$FILE" "$REGION_VNTR")

    # B. Compter les lectures dans le Contrôle (Le dénominateur)
    COUNT_CONTROL=$(count_reads "$FILE" "$REGION_CONTROL")

    # C. Calcul du Ratio (Estimation de la longueur)
    # Si le contrôle est 0, on évite la division par zéro
    if [ "$COUNT_CONTROL" -gt 0 ]; then
        # Calcul avec bc pour les décimales
        # Le ratio est multiplié par un facteur arbitraire (ex: 100) pour la lisibilité
        RATIO=$(echo "scale=4; ($COUNT_VNTR / $COUNT_CONTROL)" | bc)
    else
        RATIO="NA"
    fi

    # Sauvegarde
    echo -e "$SAMPLE_ID\t$COUNT_VNTR\t$COUNT_CONTROL\t$RATIO" >> $OUTPUT_FILE

done

echo "Terminé. Résultats dans $OUTPUT_FILE"