"""Parser module to parse gear config.json."""

from typing import Tuple
import os
import re
from flywheel_gear_toolkit import GearToolkitContext
import logging

log = logging.getLogger(__name__)
def parse_config(context):
    """Parse the config and other options from the context, both gear and app options.

    Returns:
        gear_inputs
        gear_options: options for the gear
        app_options: options to pass to the app
    """

    # Get the input file id
    input_container = context.client.get_analysis(context.destination["id"])
    input_obj = context.get_input("input")
    # api_key = context.get_gear_api_key()
    fw = context.client
    if input_obj["hierarchy"]["type"] != "acquisition":
        raise ValueError("Input must be an acquisition-level file.")
    
    acq_id = input_obj["hierarchy"]["id"]
    acq = fw.get(acq_id)
    log.info(f"acq label:  {acq.label}")
    

    # Get the subject id from the session id
    # & extract the subject container
    subject_id = input_container.parents['subject']
    subject_container = context.client.get(subject_id)
    subject = subject_container.reload()
    print(f"subject label:  {subject.label}")
    subject_label = subject.label

    # Get the session id from the input file id
    # & extract the session container
    session_id = input_container.parents['session']
    session_container = context.client.get(session_id)
    session = session_container.reload()
    session_label = session.label
    session_label = session_label.replace(" ", "_")
    print(f"session label:  {session.label}")
    

    # -------------------  Get Acquisition label -------------------  #

    # Specify the directory you want to list files from
    directory_path = '/flywheel/v0/input/input'
    # List all files in the specified directory
    for filename in os.listdir(directory_path):
        if os.path.isfile(os.path.join(directory_path, filename)):
            filename_without_extension = filename.split('.')[0]
            no_white_spaces = filename_without_extension.replace(" ", "")
            # no_white_spaces = filename.replace(" ", "")
            cleaned_string = re.sub(r'[^a-zA-Z0-9]', '_', no_white_spaces)
            input_label = cleaned_string.rstrip('_') # remove trailing underscore

    log.info(f"Input label: {input_label}")

    # gear_inputs, 
    return subject_label, session_label, input_label, acq