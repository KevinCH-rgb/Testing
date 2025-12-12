#!/bin/bash test

set -e

# Check for optional version argument
version_arg="$1"
if [[ -n "$version_arg" ]]; then
    echo "Creating release version: $version_arg"
    version_name="Deep-CRT-MRSI-$version_arg"
    dest_folder="$version_arg"
else
    echo "Creating development version"
    version_name="Deep-CRT-MRSI-dev"
    dest_folder="dev"
fi

if [[ -n $(git status --porcelain) ]]; then
    echo "Uncommitted changes exist"
    exit 1
fi

output_path=/mnt/d/ICE/virtualShare/compiled/MRSI/deepMRSI/

script_path=$(dirname "$(realpath "$0")")
package=medcom/MriCustomer/ice/fire/share/code

git_commit=$(git show | awk '{print substr($2,1,5); exit}')

# create git tag for release version
if [[ -n "$version_arg" ]]; then
    git tag "$version_name"
fi

# replace Deep-CRT-MRSI-dev in dev/deepmrsi.py with appropriate version
if [[ -n "$version_arg" ]]; then
    sed -i "s/Deep-CRT-MRSI-dev/$version_name/g" "${script_path}/python-ismrmrd-server/DEEP_CRT_MRSI/dev/deepmrsi.py"
else
    sed -i "s/Deep-CRT-MRSI-dev/Deep-CRT-MRSI-dev-$git_commit/g" "${script_path}/python-ismrmrd-server/DEEP_CRT_MRSI/dev/deepmrsi.py"
fi

# Store original directory
original_dir=$(pwd)

mkdir -p "$output_path"
cd "$output_path" || exit

rm -rf medcom
mkdir -p ./${package}/DEEP_CRT_MRSI/$dest_folder
shopt -s globstar
rsync -av --exclude='__pycache__' "${script_path}/python-ismrmrd-server/DEEP_CRT_MRSI/dev/" "${package}/DEEP_CRT_MRSI/$dest_folder/"

# zip the folder with the name of the date, remove the zip file if already exists
if [[ -n "$version_arg" ]]; then
    name="deepMRSI_$version_arg.zip"
else
    name="deepMRSI_$(date +%Y%m%d)_$git_commit.zip"
fi

rm -f "$name"
zip -r "$name" medcom
rm -rf medcom

# Return to original directory for git operations
cd "$original_dir" || exit

# checkout git state to undo changes made by sed
git checkout -- "${script_path}/python-ismrmrd-server/DEEP_CRT_MRSI/dev/deepmrsi.py"

# Print location and name of the zip file
echo "Package created in: $output_path"
echo "Package name: $name"
