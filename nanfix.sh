#!/bin/bash
#SBATCH --job-name=cifti_clean_dconn
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=256G
#SBATCH --time=4:00:00
#SBATCH --output=cifti_clean_dconn_%A_%a.log
#SBATCH --error=cifti_clean_dconn_%A_%a.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz
#SBATCH --array=0-23  # 12 participants x 2 sessions

# Define all subject/session combinations
declare -a combinations=(
  "pfm01 a"
  "pfm01 b"
  "pfm02 a"
  "pfm02 b"
  "pfm03 a"
  "pfm03 b"
  "pfm04 a"
  "pfm04 b"
  "pfm05 a"
  "pfm05 b"
  "pfm07 a"
  "pfm07 b"
  "pfm08 a"
  "pfm08 b"
  "pfm09 a"
  "pfm09 b"
  "pfm10 a"
  "pfm10 b"
  "pfm11 a"
  "pfm11 b"
  "pfm12 a"
  "pfm12 b"
  "pfm13 a"
  "pfm13 b"
)

# Get the current combination from the SLURM array index
combination=(${combinations[$SLURM_ARRAY_TASK_ID]})
subject=${combination[0]}
session=${combination[1]}

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"
image="/home/dumbr174/my_images/tigrlab_fmriprep_ciftify_v1.3.2-2.3.3-2019-08-16-bf3f7a4da448.simg"

echo "Cleaning dconn files for sub-${subject} ses-${session}..."

# Clean ME dconn file (censored)
me_input="$base_path/functional_connectivity/me/sub-${subject}_ses-${session}/sub-${subject}_ses-${session}_me_smoothed_normalized_FC.dconn.nii"
me_output="$base_path/functional_connectivity/me/sub-${subject}_ses-${session}/sub-${subject}_ses-${session}_me_smoothed_normalized_FC_clean.dconn.nii"

# The /projects filesystem is intermittently invisible on compute nodes, so the
# file can appear "missing" transiently even after it has been fully written.
# Retry a few times before giving up (same issue documented in fd_tmask.sh).
max_tries=6
wait_s=15
found=0
for try in $(seq 1 $max_tries); do
  if [ -f "$me_input" ]; then
    found=1
    break
  fi
  echo "  [try $try/$max_tries] ME input not visible yet, waiting ${wait_s}s..."
  sleep $wait_s
done

if [ $found -eq 1 ]; then
  echo "  Cleaning ME dconn file..."
  singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-math "x" "$me_output" -fixnan 0 -var x "$me_input"

  # Verify cleaning worked
  echo "  Verifying ME cleaning..."
  mean_check=$(singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-stats "$me_output" -reduce MEAN 2>&1)

  if [[ "$mean_check" == *"-nan"* ]]; then
    echo "  WARNING: ME cleaning failed, still contains NaN values"
  else
    echo "  ME cleaning successful"
  fi
else
  echo "  WARNING: ME input file not found after $max_tries tries: $me_input"
  echo "  (if this persists across reruns, the file may genuinely be missing - check cifti_correlation.sh output)"
fi

echo "Cleaning completed for sub-${subject} ses-${session}"