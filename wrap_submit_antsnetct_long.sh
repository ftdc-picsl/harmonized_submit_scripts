#!/bin/bash
submit_script_joke="/project/ftdc_pipeline/ftdc-picsl/pmacsAntsnetct-0.X.X/bin/submit_antsnetct_batch.sh"
submit_script="/project/ftdc_pipeline/ftdc-picsl/pmacsAntsnetct-0.4.4/bin/submit_antsnetct_batch.sh"

if [[ $# -lt 2 ]]; then
   echo "USAGE: wrap_submit_antsnetct_long.sh <sub.txt> <config> <optional:queue>"
   echo "   wraps $submit_script for FTDC-ADRC harmonized ANTsNetCT Longitudinal pipeline"
   echo "---" 
   echo "   each subject gets submitted" 
   echo "   assumes cross-sectional ANTsnetct has run successfully"
   echo "  " 
   echo "   config specifies antsnetct_version, antsnetct_dir, and longantsnetct_dir"
   echo "---"
   echo "   if queue specified, jobs are submitted to it. Default: ftdc_normal"
   echo "---"
   echo "Notes: "
   echo " If any output for a subject exists in longantsnetct_dir, a longANTs job on that subject will fail. "
   echo " This script automatically moves and archives existing output for each subject, unless the sessions in antsnetct_dir match the existing output. "
   echo " -uses ADNINormalAgingANTs as template (TEMPLATEFLOW_HOME set inside submit_antsnetct.sh)"
   echo " -uses --sst-transform=syn option"
   echo " "
   exit 1
fi

sublist=$1
config=$2

queue="ftdc_normal"
if [[ $# -eq 3 ]]; then
    queue=$3
fi

source $config

echo ""
echo " -cross sectional ANTs output from ${antsnetct_dir}"  
echo ""
echo " -using antsnetct version ${antsnetct_version} "
echo ""
echo " -output goes to ${longantsnetct_dir}" 
echo ""

### If output exists for a subject, move and archive existing ouptut data 
oldlongants="${longantsnetct_dir}/code/previous_runs"
current_date=$( date +'%Y%m%d')
thisdate_oldlong="${oldlongants}/archived_on_${current_date}"
if [[ ! -d $thisdate_oldlong ]] ; then 
    mkdir -p $thisdate_oldlong
fi
archive_list="${thisdate_oldlong}/sub_ses_archived_on_${current_date}.csv"
cat $sublist | while read line ; do
    sub=$( echo $line ) 
    subdir="${longantsnetct_dir}/sub-${sub}"
    if [[ -d $subdir ]] ; then 

        ## sessions in cross-sectional ANTs dir being submitted for longANTs run
        submitting_ses=$( find "${antsnetct_dir}/sub-${sub}"/ses-* -maxdepth 0 -type d 2>/dev/null | xargs -I{} basename {} \
                            | sed 's/ses-//' | sort -u | paste -sd "," )
        ## sessions in existing longANTs output
        existing_ses=$( find "${subdir}"/ses-* -maxdepth 0 -type d 2>/dev/null | xargs -I{} basename {} \
                            | sed 's/ses-//' | sort -u | paste -sd "," )

        if [[ $submitting_ses == $existing_ses ]] ; then 
            echo sessions for $sub are the same, do not archive. ANTs job will end early since output exists.
        else
            echo Ants directory has different sessions than existing longANTs output, archiving subject $sub to $thisdate_oldlong
            IFS=',' read -ra ses_array <<< "$existing_ses"
            for ses in "${ses_array[@]}"; do
                echo "$sub,$ses"
            done >> $archive_list
            mv $subdir $thisdate_oldlong
            bsub -o "${thisdate_oldlong}/tar_${sub}_%J.txt" -q bsc_short tar cvfz "${thisdate_oldlong}/sub-${sub}.tar.gz" "${thisdate_oldlong}/sub-${sub}" --remove-files
        fi
    fi
done


    ${submit_script} -b "bsub -Ne -q $queue -M 24GB -cwd . " \
        -m 16000 \
        -n 4 \
        -i "${antsnetct_dir}" \
        -o "${longantsnetct_dir}" \
        -v $antsnetct_version \
        antsnetct \
        $sublist \
        -- \
        --longitudinal \
        --sst-transform syn \
        --template-name ADNINormalAgingANTs
