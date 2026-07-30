#!/usr/bin/env python
"""The run script."""
import logging
import os
import sys

# import flywheel functions
from flywheel_gear_toolkit import GearToolkitContext
from app.command_line import exec_command
from app.parser import parse_config
from shared.utils.curate_output import demo
from utils.join_data import housekeeping


# Add top-level package directory to sys.path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
# Verify sys.path
print("sys.path:", sys.path)

# The gear is split up into 2 main components. The run.py file which is executed
# when the container runs. The run.py file then imports the rest of the gear as a
# module.

log = logging.getLogger(__name__)

def main(context: GearToolkitContext) -> None:
    # """Parses config and runs."""
    subject_label, session_label, input_label, input_parent,type_parent = parse_config(context)
    
    log.info("running main.sh...")
    command = "/flywheel/v0/app/main.sh"
    # Add the input path and age to the command
    command = f"{command} {subject_label} {session_label} {input_label}"
    exec_command(command,shell=True,cont_output=True)

    #Upload output nifti file to the acquisition
    output_path = f"/flywheel/v0/output/synthSR.nii.gz"

    #Rename the output file to include subject, session, and input labels
    os.rename(output_path, f"/flywheel/v0/output/{input_label}_synthSR.nii.gz")

    #Get the acquisition context
    if type_parent == "acquisition":
        acq_label = input_parent.label.replace(" ", "_") 
        input_parent.upload_file(f"/flywheel/v0/output/{input_label}_synthSR.nii.gz")
        log.info(f"Uploaded output nifti to acquisition {acq_label}.")
    else:
        #Rename the container... It should have the input_parent gear name and version
        fw = gear_context.client
        
        gear_name = gear_context.manifest['name']
        gear_version = gear_context.manifest['version']
        
        analysis = fw.get_analysis(gear_context.destination["id"])
        analysis_label = analysis.label
        new_analysis_label = analysis_label.replace(gear_name,"_".join([gear_name, gear_version, input_parent.gear_info.name, input_parent.gear_info.version]))
        analysis.update({'label':new_analysis_label})

# Only execute if file is run as main, not when imported by another module
if __name__ == "__main__":  # pragma: no cover
    # Get access to gear config, inputs, and sdk client if enabled.
    with GearToolkitContext() as gear_context:

        # Initialize logging, set logging level based on `debug` configuration
        # key in gear config.
        gear_context.init_logging()
        gear_name = gear_context.manifest['name']
        gear_version = gear_context.manifest['version']
        print(gear_name,gear_version)
        # Pass the gear context into main function defined above.
        main(gear_context)
