#! /bin/tcsh -f

set FLYWHEEL_BASE=/flywheel/v0
set INPUT_DIR=$FLYWHEEL_BASE/input/
set OUTPUT_DIR=$FLYWHEEL_BASE/output

set tcsh61706 = (`tcsh --version | grep "6\.17\.06"`)
if ("$tcsh61706" != "") then
  echo ""
  echo "WARNING: tcsh v6.17.06 has an exit code bug! Please update tcsh!"
  echo ""
  # workaround to force expected behavior:
  set anyerror
endif

set PYTHON_SCRIPT_DIR=$FREESURFER_HOME/python/scripts
set MODEL=$FREESURFER_HOME/models/synthsurf_v10_230420.h5

# If no arguments given
# If requesting help
if( $1 == "--help") then
  echo " "
  echo "* SynthSR: to have a higher resolution 1mm MPRAGE for visualization"
  echo " "
  echo "Using this module is very simple: you just provide an input scan, the subject name, the"
  echo "number of threads you want to use, and (optionally) the subjects directory:"
  echo " "
  echo "   synthSR.sh INPUT_SCAN SUBJECT_ID THREADS [SUBJECT_DIR]"
  echo " "
  echo "   (the argument [SUBJECT_DIR] is only necessary if the"
  echo "    environment variable SUBJECTS_DIR has not been set"
  echo "    or if you want to override it)"
  echo " "
  echo "SynthSR: a public AI tool to turn heterogeneous clinical brain scans into high-resolution T1-weighted images for 3D morphometry"
  echo "JE Iglesias, B Billot, Y Balbastre, C Magdamo, S Arnold, S Das, B Edlow, D Alexander, P Golland, B Fischl"
  echo "Science Advances, 9(5), eadd3607 (2023)"
  echo " "
  exit 0
endif

if( $#argv < 3 || $#argv > 4) then
  echo " "
  echo "Usage: "
  echo " "
  echo "   synthsr.sh INPUT_SCAN SUBJECT_ID THREADS [SUBJECT_DIR]"
  echo " "
  echo "Or, for help"
  echo " "
  echo "   synthsr.sh --help"
  echo " "
  exit 1
endif

setenv INPUT_SCAN $1
setenv SNAME $2
setenv THREADS $3

# Error if SUBJECTS_DIR (the environment variable) does not exist
if ($#argv == 3) then
  if (! $?SUBJECTS_DIR)  then
    echo " "
    echo "SUBJECTS_DIR variable does not exist"
    echo "Please define it or provide subjects directory as fourth input"
    echo " "
    exit 1
  endif
endif

# Error if SUBJECTS_DIR (the environemnt variable) is empty
if ($#argv == 3) then
  if ( $SUBJECTS_DIR == "" ) then
    echo " "
    echo "SUBJECTS_DIR variable is empty"
    echo "Please redefine it or provide subjects directory as second input"
    echo " "
    exit 1
  endif
endif

# If SUBJECTS_DIR is provided, just set it
if ($#argv == 4) then
  set SUBJECTS_DIR = `getfullpath  $4`
  setenv SUBJECTS_DIR $SUBJECTS_DIR
endif

# Error if subject directory does not exist
if (! -d $SUBJECTS_DIR ) then
  echo " "
  echo "Subjects directory:"
  echo "   $SUBJECTS_DIR"
  echo "does not exist"
  echo " "
  exit 1
endif

# Make sure that the (T1) hippocampal subfields are not running already for this subject
set IsRunningFile = ${SUBJECTS_DIR}/${SNAME}/scripts/IsRunning.lh+rh
if(-e $IsRunningFile) then
  echo ""
  echo "It appears that recon-all-clinical is already running for this subject,"
  echo "based on the presence of IsRunning.lh+rh"
  echo "It could also be recon-all-clinical was running at one point but died"
  echo "in an unexpected way. If it is the case that there is a process running,"
  echo "you can kill it and start over or just let it run. If the process has"
  echo "died, you should type:"
  echo ""
  echo "rm $IsRunningFile"
  echo ""
  echo "and re-run."
  echo "----------------------------------------------------------"
  cat  $IsRunningFile
  echo "----------------------------------------------------------"
  exit 1;
endif

# If everything is in place, let's do it! First, we create the directories we need
mkdir -p $SUBJECTS_DIR/$SNAME
mkdir -p $SUBJECTS_DIR/$SNAME/label
mkdir -p $SUBJECTS_DIR/$SNAME/mri
mkdir -p $SUBJECTS_DIR/$SNAME/mri/transforms
mkdir -p $SUBJECTS_DIR/$SNAME/scripts
mkdir -p $SUBJECTS_DIR/$SNAME/stats
mkdir -p $SUBJECTS_DIR/$SNAME/surf
mkdir -p $SUBJECTS_DIR/$SNAME/tmp
mkdir -p $SUBJECTS_DIR/$SNAME/touch
mkdir -p $SUBJECTS_DIR/$SNAME/trash

# Next, we create the IsRunning file
echo "------------------------------" > $IsRunningFile
echo "SUBJECT SNAME" >> $IsRunningFile
echo "DATE `date`"     >> $IsRunningFile
echo "USER $user"      >> $IsRunningFile
echo "HOST `hostname`" >> $IsRunningFile
echo "PROCESSID $$ "   >> $IsRunningFile
echo "PROCESSOR `uname -m`" >> $IsRunningFile
echo "OS `uname -s`"       >> $IsRunningFile
uname -a         >> $IsRunningFile
if($?PBS_JOBID) then
  echo "pbsjob $PBS_JOBID"  >> $IsRunningFile
endif

set LogFile = (${SUBJECTS_DIR}/${SNAME}/scripts/synthsr.log)
rm -f $LogFile

echo "------------------------------" > $LogFile
echo "USER $user"      >> $LogFile
echo "HOST `hostname`" >> $LogFile
echo "PROCESSID $$ "   >> $LogFile
echo "PROCESSOR `uname -m`" >> $LogFile
echo "OS `uname -s`"       >> $LogFile
echo "NUMBER OF THREADS $THREADS " >> $LogFile
uname -a         >> $LogFile
if($?PBS_JOBID) then
  echo "pbsjob $PBS_JOBID"  >> $LogFile
endif
echo "------------------------------" >> $LogFile
echo " " >> $LogFile
cat $FREESURFER_HOME/build-stamp.txt  >> $LogFile
echo " " >> $LogFile
echo "setenv SUBJECTS_DIR $SUBJECTS_DIR"  >> $LogFile
echo "cd `pwd`"   >> $LogFile
echo $0 $argv  >> $LogFile
echo ""  >> $LogFile


echo "#--------------------------------------------" \
   |& tee -a $LogFile
 echo "#@# synthsr `date`" \
   |& tee -a $LogFile
echo " " |& tee -a $LogFile

############
# commands #
############

# Initial mri_convert
set cmd="mri_convert $INPUT_SCAN $SUBJECTS_DIR/$SNAME/mri/native.mgz"
$cmd |& tee -a $LogFile
if ($status) then
  echo "Error in mri_convert" |& tee -a $LogFile
  exit 1
endif
echo " " |& tee -a $LogFile

cd $SUBJECTS_DIR/$SNAME/mri


# SynthSR
set cmd="mri_synthsr --i ./native.mgz --o ./synthSR.raw.mgz --threads $THREADS --cpu"
$cmd |& tee -a $LogFile
if ($status) then
  echo "Error in SynthSR" |& tee -a $LogFile
  exit 1
endif
echo " " |& tee -a $LogFile

## Convert SyntSR output to nifti
set cmd="mri_convert --out_orientation RAS ./synthSR.raw.mgz $SUBJECTS_DIR/$SNAME/mri/synthSR.nii.gz"
$cmd |& tee -a $LogFile
if ($status) then
  echo "Error in mri_convert" |& tee -a $LogFile
  exit 1
endif
echo " " |& tee -a $LogFile

#Copy synthSR nii to output folder
set cmd="cp $SUBJECTS_DIR/$SNAME/mri/synthSR.nii.gz $OUTPUT_DIR/synthSR.nii.gz"
$cmd

echo "Copied synthSR.nii.gz to output directory" |& tee -a $LogFile

# All done!
echo "All done!" >> $LogFile
rm -f $IsRunningFile

echo " "
echo "All done!"
echo " "
echo "If you have used results from this software for a publication, please cite:"
echo " "
echo "SynthSR: a public AI tool to turn heterogeneous clinical brain scans into high-resolution T1-weighted images for 3D morphometry"
echo "JE Iglesias, B Billot, Y Balbastre, C Magdamo, S Arnold, S Das, B Edlow, D Alexander, P Golland, B Fischl"
echo "Science Advances, 9(5), eadd3607 (2023)"
echo " "

exit 0