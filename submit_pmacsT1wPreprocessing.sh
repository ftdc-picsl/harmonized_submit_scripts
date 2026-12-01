#!/bin/bash

pre_submit_script="/project/ftdc_pipeline/ftdc-picsl/pmacsT1wPreprocessing-0.7.0/bin/submit_preproc.sh" 
#version changed on 2025-10-28 to 0.6.0
# version changed from 0.6.0 to 0.6.3 to get helpful log note
# 0.7.0 is backwards compatible and includes acquisition selection options

if [[ $# -lt 3 ]] ; then 
	echo "USAGE: ./submit_pmacsT1Preprocessing.sh <sub,seslist.txt,csv> <session or participant> <config>"
	echo "uses hd-bet to make a brain mask and then neck trim the T1w image" 
	echo " 		<sub,ses.csv> requires a subID,sesID per line if session"  
	echo " 		<sub.txt> requires a subID per line if participant"
	echo "		<config> is the config file used to define the base directories for bids_in, T1Preprocessing output: t1pre_dir, (and ANTsNetCT output: antsnetct_dir)"
	echo "      <config> may also include bids_filter and preproc_acq_preference definitions if needed."
	echo "" 
	echo "this script submits data in list to $pre_submit_script "
	exit 1
fi

sublist=$1
listtype=$2
config=$3
if [[ $# -eq 4 ]] ; then 
	nthread=$4
else
	nthread=4
fi

if [[ $listtype != "session" && $listtype != "participant" ]] ; then
	echo "list type must be 'session' or 'participant'"
	exit 1
fi	

source ${config}

## use bids filter if defined in config file
if [[ $bids_filter ]] ; then 
	bidsfilter_arg="-b ${bids_filter}"
else
	bidsfilter_arg=""
fi

## Use acquisition preference ranking if defined in config file
if [[ $preproc_acq_preference ]] ; then 
	acq_pref_arg="-p ${preproc_acq_preference}"
else
	acq_pref_arg=""
fi

cmd="${pre_submit_script} -i ${bids_in} -o ${t1pre_dir} ${bidsfilter_arg} ${acq_pref_arg} -n ${nthread} ${sublist} ${listtype}" # --trim-neck is default now
echo $cmd
$cmd
