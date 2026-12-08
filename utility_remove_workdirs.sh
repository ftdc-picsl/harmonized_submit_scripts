#!/usr/bin/bash 


function help_usage {
echo "USAGE: bash ./utility_remove_workdirs.sh -d <dir_to_check>  optional: <-c csv_to_read> <-w>"
echo "When ANTs fails and saves progress in a workdir, ANTs will not re-run with the workdir in the output folder."
echo "Run this utitility to remove workdirs so ANTs can run."
echo "---"
echo "<dir_to_check> is the filepath of ANTs output directory that will be searched for workdirs."
echo "The script will remove all workdirs found under the ANTs output directory."
echo "---"
echo "optional <csv_to_read> a csv of sub,ses if you have specific subjects/sessions to remove workdirs for or want to keep specific workdirs."
echo "---"
echo "optional <-w> flag must be passed to actually delete files. The script defaults to printing a list of found workdirs."
echo "---"
}


while getopts ":c:d:hw" opt; do
    case "${opt}" in
        c) csv_to_read=$OPTARG ;;
        d) dir_to_check=$OPTARG ;;
        h) help_usage 
        exit 0 ;; 
        w) wet_run=1 ;;
        :) echo "Option -${OPTARG} requires an argument."  
        exit 1 ;;
        \?) echo "Invalid option: -${OPTARG}." 
        exit 1 ;;
    esac
done

if [[ $csv_to_read ]] ; then
    echo "Using csv ${csv_to_read} to find specific workdirs"
    found_workdirs=()
    while read line ; do 
        sub=$( echo $line | cut -f 1 -d , )
        ## for longANTs, remove at subject level; for xANTs, remove at session level
        if [[ ${line} =~ "," ]] ; then 
            ses=$( echo $line | cut -f 2 -d , )
            dir_from_csv="${dir_to_check}/sub-${sub}/ses-${ses}/anat"
        else
            dir_from_csv="${dir_to_check}/sub-${sub}"
        fi 
        ## find any workdirs under appropriate directory & concate to array
        readarray -t this_line < <(find "${dir_from_csv}" -name "*workdir*" -type d -printf '%h\n' 2>/dev/null)
        found_workdirs+=( "${this_line[@]}" )
    done < $csv_to_read 
else 
    readarray -t found_workdirs < <(find "${dir_to_check}" -name "*workdir*" -type d -printf '%h\n' 2>/dev/null)
fi

## List directories found, delete if doing wet run
if [ ${#found_workdirs[@]} -eq 0 ]; then
    echo "No workdirs found."
    exit 0
else
    echo "found ${#found_workdirs[@]} workdirs under ${dir_to_check}:"
    for dir in "${found_workdirs[@]}" ; do 
        echo "   ${dir}"
    done

    if [[ ! $wet_run ]] ; then
        echo "re-run your command with -w to proceed with deleting these directories."
    else
        for dir in "${found_workdirs[@]}" ; do 
            rm -rv ${dir}
        done
    fi 
fi

