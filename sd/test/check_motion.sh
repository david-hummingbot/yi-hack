#!/bin/sh
# Each 30s, check for a new video file (created on motion detection)
# and if found, update the /motion endpoint on the HTTP server.

RECORD_DIR="/home/hd1/record"
MOTION_FILE="/home/hd1/test/http/motion"

while true; do
    motion_file=$(find "${RECORD_DIR}" -type f -name "*.mp4" -mmin -1 | tail -1)
    if [ -n "$motion_file" ]; then
        # Write the relative path (e.g. record/2016Y03M08D22H/20M00S.mp4)
        echo "$motion_file" | sed "s|${RECORD_DIR}/||" | sed "s|^|record/|" > "${MOTION_FILE}"
    else
        # Clear the motion file when no recent motion is detected
        printf "" > "${MOTION_FILE}"
    fi
    sleep 30
done
