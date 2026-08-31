#!/bin/bash
#SBATCH --job-name=merge_all_group
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=30G
#SBATCH --time=4:00:00
#SBATCH --output=merge_all_group_%j.log
#SBATCH --error=merge_all_group_%j.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"
image="/home/dumbr174/my_images/tigrlab_fmriprep_ciftify_v1.3.2-2.3.3-2019-08-16-bf3f7a4da448.simg"

########################################################################
# 1. vmPFC (frontal) group merge
########################################################################
out_dir="$base_path/merged_vm_data"
mkdir -p "$out_dir"

echo "=== Merging vmPFC (frontal) ME data ==="
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-merge "$out_dir/ME_R2_vm_merged.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm01/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm02/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm03/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm04/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm05/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm07/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm08/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm09/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm10/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm11/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm12/frontal_data/ME_R2_frontal_masked.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm13/frontal_data/ME_R2_frontal_masked.dscalar.nii"

echo "Averaging vmPFC (frontal) ME data across subjects..."
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-reduce "$out_dir/ME_R2_vm_merged.dscalar.nii" MEAN "$out_dir/ME_R2_frontal_group_mean.dscalar.nii"

########################################################################
# 2. Subcortex group merge (whole-brain R2, includes subcortex)
########################################################################
out_dir="$base_path/merged_subcortex_data"
mkdir -p "$out_dir"

echo "=== Merging subcortex ME data ==="
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-merge "$out_dir/ME_R2_subcortex_merged.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm01/sub-pfm01_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm02/sub-pfm02_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm03/sub-pfm03_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm04/sub-pfm04_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm05/sub-pfm05_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm07/sub-pfm07_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm08/sub-pfm08_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm09/sub-pfm09_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm10/sub-pfm10_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm11/sub-pfm11_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm12/sub-pfm12_me_R2.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm13/sub-pfm14_me_R2.dscalar.nii"

echo "Averaging subcortex ME data across subjects..."
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-reduce "$out_dir/ME_R2_subcortex_merged.dscalar.nii" MEAN "$out_dir/ME_R2_subcortex_group_mean.dscalar.nii"

########################################################################
# 3. Cortex group merge
########################################################################
out_dir="$base_path/merged_cortex_data"
mkdir -p "$out_dir"

echo "=== Merging cortex ME data ==="
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-merge "$out_dir/ME_R2_cortex_merged.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm01/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm02/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm03/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm04/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm05/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm07/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm08/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm09/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm10/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm11/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm12/visualization_files/ME_R2_cortex_only.dscalar.nii" \
  -cifti "$base_path/reliability_maps/me/sub-pfm13/visualization_files/ME_R2_cortex_only.dscalar.nii"

echo "Averaging cortex ME data across subjects..."
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -cifti-reduce "$out_dir/ME_R2_cortex_merged.dscalar.nii" MEAN "$out_dir/ME_R2_cortex_group_mean.dscalar.nii"

########################################################################
# 4. Amygdala group merge (volumetric)
########################################################################
out_dir="$base_path/merged_amyg_data"
mkdir -p "$out_dir"

echo "=== Merging amygdala ME data ==="
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -volume-merge "$out_dir/ME_R2_amyg_merged.nii" \
  -volume "$base_path/reliability_maps/me/sub-pfm01/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm02/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm03/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm04/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm05/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm07/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm08/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm09/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm10/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm11/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm12/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz" \
  -volume "$base_path/reliability_maps/me/sub-pfm13/amygdala_data/ME_R2_AMYGDALA_bilateral.nii.gz"

echo "Averaging amygdala ME data across subjects..."
singularity exec --cleanenv -B "$base_path":"$base_path" "$image" \
  wb_command -volume-reduce "$out_dir/ME_R2_amyg_merged.nii" MEAN "$out_dir/ME_R2_amyg_group_mean.nii"

echo "=== All merges complete ==="