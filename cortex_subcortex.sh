#!/bin/bash
#SBATCH --job-name=cifti_region_averages
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=256G
#SBATCH --time=6:00:00
#SBATCH --output=cifti_region_averages_%A_%a.log
#SBATCH --error=cifti_region_averages_%A_%a.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz
#SBATCH --array=0-11  # 12 subjects

# Define subject list
declare -a subjects=(
  "pfm01"
  "pfm02"
  "pfm03"
  "pfm04"
  "pfm05"
  "pfm07"
  "pfm08"
  "pfm09"
  "pfm10"
  "pfm11"
  "pfm12"
  "pfm13"
)

subject=${subjects[$SLURM_ARRAY_TASK_ID]}
base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"

# Input Fisher Z-transformed reliability map (assuming this already exists)
input_me="$base_path/reliability_maps/me/sub-${subject}/sub-${subject}_me_fisher_z.dscalar.nii"

# Output directory for ROI files
out_me="$base_path/reliability_maps/me/sub-${subject}"

image="/home/dumbr174/my_images/tigrlab_fmriprep_ciftify_v1.3.2-2.3.3-2019-08-16-bf3f7a4da448.simg"

# The /projects filesystem is intermittently invisible on compute nodes, so the
# file can appear "missing" transiently even after it has been fully written.
# Retry a few times before giving up.
max_tries=6
wait_s=15
found=0
for try in $(seq 1 $max_tries); do
  if [ -f "$input_me" ]; then
    found=1
    break
  fi
  echo "[try $try/$max_tries] ME input not visible yet, waiting ${wait_s}s..."
  sleep $wait_s
done

# DIAGNOSTICS: if still not found, gather everything possible to work out why,
# rather than just reporting "not found" again.
if [ $found -ne 1 ]; then
  echo "=== DIAGNOSTIC INFO for sub-${subject} ==="
  echo "Node this job is running on: $(hostname)"
  echo "User/group context: $(id)"
  echo "--- Kerberos ticket status (klist) ---"
  klist 2>&1
  echo "--- KRB5CCNAME environment variable ---"
  echo "KRB5CCNAME=${KRB5CCNAME:-<not set>}"
  echo "Literal path being tested (wrapped in brackets to catch stray whitespace):"
  echo "[${input_me}]"
  echo "Path length: ${#input_me} characters"
  echo "--- ls -la on the exact path ---"
  ls -la "$input_me" 2>&1
  echo "--- ls -la on the parent directory ---"
  ls -la "$(dirname "$input_me")" 2>&1
  echo "--- stat on the exact path ---"
  stat "$input_me" 2>&1
  echo "--- Can we read the file? (head -c 10, as bytes) ---"
  head -c 10 "$input_me" 2>&1 | xxd
  echo "--- df -h on the filesystem (is it mounted/responsive?) ---"
  df -h "$(dirname "$input_me")" 2>&1
  echo "=== END DIAGNOSTIC INFO ==="
fi

# Process ME reliability map
if [ $found -eq 1 ]; then
  echo "Processing ME Fisher Z reliability map for sub-${subject}..."

  # Extract cortical data (left and right hemispheres)
  singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-separate "$input_me" COLUMN \
    -metric CORTEX_LEFT "${out_me}/temp_cortex_left.func.gii" \
    -metric CORTEX_RIGHT "${out_me}/temp_cortex_right.func.gii"

  # Create a combined cortical CIFTI file
  singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-create-dense-scalar "${out_me}/cortex_combined.dscalar.nii" \
    -left-metric "${out_me}/temp_cortex_left.func.gii" \
    -right-metric "${out_me}/temp_cortex_right.func.gii"

  # Calculate cortex average directly (no ROI needed!)
  ME_CORTEX_MEAN=$(singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-stats "${out_me}/cortex_combined.dscalar.nii" -reduce MEAN)

  echo "ME cortex mean Fisher z-transformed r: ${ME_CORTEX_MEAN}"

  # For subcortical structures
  singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    wb_command -cifti-separate "$input_me" COLUMN -volume-all "${out_me}/subcortical_vol.nii.gz"

  # Calculate stats on the volume
  ME_SUBCORTICAL_MEAN=$(singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
    fslstats "${out_me}/subcortical_vol.nii.gz" -M)

  echo "ME subcortical mean Fisher z-transformed r: ${ME_SUBCORTICAL_MEAN}"

  # Clean up temporary files
  rm -f "${out_me}/temp_cortex_left.func.gii" "${out_me}/temp_cortex_right.func.gii"

else
  echo "WARNING: ME Fisher Z reliability map not found after $max_tries tries: $input_me"
  echo "(if this persists across reruns, the file may genuinely be missing - check upstream steps)"
fi

echo "All regional reliability averaging done for sub-${subject}"