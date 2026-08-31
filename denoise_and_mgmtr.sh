#!/bin/bash
#SBATCH --job-name=combined_denoise_mgtr
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=256G
#SBATCH --time=36:00:00
#SBATCH --output=combined_denoise_mgtr_%A_%a.log
#SBATCH --error=combined_denoise_mgtr_%A_%a.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz
#SBATCH --array=0-23  # 12 participants x 2 sessions

export PATH=$PATH:/home/dumbr174/.local/bin
module load apptainer/FSL/6.0.7

declare -a combinations=(
  "pfm01 a" "pfm01 b" "pfm02 a" "pfm02 b" "pfm03 a" "pfm03 b"
  "pfm04 a" "pfm04 b" "pfm05 a" "pfm05 b" "pfm07 a" "pfm07 b"
  "pfm08 a" "pfm08 b" "pfm09 a" "pfm09 b" "pfm10 a" "pfm10 b"
  "pfm11 a" "pfm11 b" "pfm12 a" "pfm12 b" "pfm13 a" "pfm13 b"
)

combination=(${combinations[$SLURM_ARRAY_TASK_ID]})
subject=${combination[0]}
session=${combination[1]}

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"

preproc_t1w="$base_path/fmriprep/sub-${subject}/ses-${session}/func/sub-${subject}_ses-${session}_task-rest_run-001_space-T1w_desc-preproc_bold.nii.gz"
mixing_tsv="$base_path/tedana/sub-${subject}/ses-${session}/desc-ICA_mixing.tsv"
comp_table="$base_path/tedana/sub-${subject}/ses-${session}/desc-ICA_status_table.tsv"
gm_probseg="$base_path/fmriprep/sub-${subject}/ses-${session}/anat/sub-${subject}_ses-${session}_run-001_label-GM_probseg.nii.gz"

output_dir="$base_path/completed_preprocessing/multiecho/sub-${subject}/ses-${session}"
mkdir -p "$output_dir"
work_dir="$output_dir/temp_combined_$$"
mkdir -p "$work_dir"
out_file="$output_dir/sub-${subject}_ses-${session}_task-rest_space-T1w_desc-medenoisedmgtr_bold.nii.gz"

echo "=== Combined tedana + MGTR (fsl_regfilt -a, aggressive) for sub-${subject} ses-${session} ==="

# Step 1: extract mean GM signal from the raw (pre-denoising) data
echo "Resampling GM probability map to match BOLD dimensions..."
apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif \
    flirt -in "$gm_probseg" -ref "$preproc_t1w" -out "$work_dir/GM_probseg_resampled.nii.gz" -applyxfm -usesqform

echo "Creating gray matter mask (20% threshold)..."
apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif \
    fslmaths "$work_dir/GM_probseg_resampled.nii.gz" -thr 0.2 -bin "$work_dir/GM_mask.nii.gz"

echo "Extracting mean gray matter signal from raw preproc data..."
apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif \
    fslmeants -i "$preproc_t1w" -m "$work_dir/GM_mask.nii.gz" -o "$work_dir/mean_GM_signal.txt"

# Step 2: extract rejected component indices from the standard tedana status table
echo "Extracting rejected components (0-indexed)..."
rejected_0idx=$(awk -F'\t' 'NR>1 && $NF=="rejected" {gsub(/ICA_/, "", $1); gsub(/^0+/, "", $1); if ($1=="") $1=0; print $1}' "$comp_table")

# Step 3: build one combined design matrix -- full tedana mixing matrix + GM column
echo "Building combined design matrix..."
tail -n +2 "$mixing_tsv" > "$work_dir/mixing_noheader.tsv"
n_components=$(awk '{print NF; exit}' "$work_dir/mixing_noheader.tsv")

paste "$work_dir/mixing_noheader.tsv" "$work_dir/mean_GM_signal.txt" > "$work_dir/combined_design.tsv"
gm_column_index=$((n_components + 1))
echo "Total tedana components: $n_components. GM signal appended as column $gm_column_index."

# Check the combined design matrix was actually built correctly: it should
# have exactly n_components+1 columns (mixing matrix columns + GM signal),
# and the same number of rows as the original mixing matrix (one per volume).
combined_cols=$(awk '{print NF; exit}' "$work_dir/combined_design.tsv")
combined_rows=$(awk 'END{print NR}' "$work_dir/combined_design.tsv")
mixing_rows=$(awk 'END{print NR}' "$work_dir/mixing_noheader.tsv")
echo "CHECK: combined design matrix has $combined_rows rows, $combined_cols columns (expected: $mixing_rows rows, $gm_column_index columns)"
if [[ "$combined_cols" -ne "$gm_column_index" || "$combined_rows" -ne "$mixing_rows" ]]; then
    echo "ERROR: combined design matrix malformed (paste may have failed or misaligned). Aborting." >&2
    rm -rf "$work_dir"
    exit 1
fi

filter_1idx=$(echo "$rejected_0idx" | awk '{printf (NR>1?",":"") "%d", $1+1}')
if [[ -n "$filter_1idx" ]]; then
    filter_1idx="${filter_1idx},${gm_column_index}"
else
    filter_1idx="${gm_column_index}"
fi
echo "Rejected (0-indexed): $(echo "$rejected_0idx" | tr '\n' ',' | sed 's/,$//')"
echo "Combined -f list (rejected tedana components + GM column, 1-indexed): $filter_1idx"

# Step 4: run fsl_regfilt once, on the raw preproc data, with the combined
# design matrix. -a = aggressive (full instead of partial regression).
echo "Running combined fsl_regfilt -a (aggressive, simultaneous)..."
apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif \
    fsl_regfilt \
        -i "$preproc_t1w" \
        -d "$work_dir/combined_design.tsv" \
        -f "$filter_1idx" \
        -a \
        -o "$out_file"

# Save mean GM signal for QC
cp "$work_dir/mean_GM_signal.txt" "$output_dir/sub-${subject}_ses-${session}_desc-meanGM_timeseries.txt"

rm -rf "$work_dir"
echo "Output: $out_file"
echo "=== complete: sub-${subject} ses-${session} ==="