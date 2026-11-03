#!/bin/bash

# Intel analog and HDMI/DP audio are exclusive profiles of one card, so only one is a sink at a time.
INTEL_CARD=alsa_card.pci-0000_00_1f.3
INTEL_ANALOG=alsa_output.pci-0000_00_1f.3.analog-stereo
INTEL_HDMI=alsa_output.pci-0000_00_1f.3.hdmi-stereo

list_sinks() {
    pactl list short sinks | awk '{print $2}'
}

# Switch the Intel card profile and wait for its sink to appear
set_intel_output() {
    pactl set-card-profile "$INTEL_CARD" "output:$1+input:analog-stereo"
    for _ in {1..20}; do
        list_sinks | grep -qx "$2" && return
        sleep 0.1
    done
    echo "Sink $2 did not appear."
    exit 1
}

# Get the current default sink
CURRENT_SINK=$(pactl info | grep 'Default Sink:' | awk '{print $3}')

# Order: analog -> monitor -> other sinks (e.g. bluetooth) -> analog
if [[ "$CURRENT_SINK" == "$INTEL_ANALOG" ]]; then
    set_intel_output hdmi-stereo "$INTEL_HDMI"
    NEXT_SINK=$INTEL_HDMI
else
    if [[ "$CURRENT_SINK" == "$INTEL_HDMI" ]]; then
        set_intel_output analog-stereo "$INTEL_ANALOG"
        CURRENT_SINK=$INTEL_ANALOG
    fi

    # Get the list of sinks
    SINKS=($(list_sinks))

    # Check if there are any sinks
    if [ ${#SINKS[@]} -eq 0 ]; then
        echo "No sinks found."
        exit 1
    fi

    # Find the index of the current sink in the SINKS array
    CURRENT_INDEX=-1
    for i in "${!SINKS[@]}"; do
        if [[ "${SINKS[$i]}" == "$CURRENT_SINK" ]]; then
            CURRENT_INDEX=$i
            break
        fi
    done

    # Calculate the index of the next sink
    if [ $CURRENT_INDEX -eq -1 ]; then
        NEXT_INDEX=0
    else
        NEXT_INDEX=$(( (CURRENT_INDEX + 1) % ${#SINKS[@]} ))
    fi

    NEXT_SINK=${SINKS[$NEXT_INDEX]}
fi

# Set the next sink as the default
pactl set-default-sink "$NEXT_SINK"

# Move all playing streams to the next sink
for stream in $(pactl list short sink-inputs | awk '{print $1}'); do
    pactl move-sink-input "$stream" "$NEXT_SINK"
done

echo "Switched to sink: $NEXT_SINK"
