#!/bin/sh
# Delete video files older than 15 days and remove any resulting empty directories.
# To run automatically, add to crontab (create /var/spool/cron/crontabs/ if it doesn't exist):
#   0 0 * * * /home/hd1/test/scripts/delete_old_videos.sh
#
# Example crontab entry (runs daily at midnight):
#   0 0 * * * /home/hd1/test/scripts/delete_old_videos.sh

dir="/home/hd1/record/"
days=15
dt=$(date +%y%m%d)

du -sh "${dir}" > "${dir}Delete_${dt}.log"

# Delete files older than $days days (files only, avoids rm-into-deleted-dir errors)
find "${dir}" -type f -mtime +${days} -exec rm -f {} \;

# Remove any directories that are now empty (but not the root record dir itself)
find "${dir}" -mindepth 1 -type d -empty -exec rmdir {} \;

du -sh "${dir}" >> "${dir}Delete_${dt}.log"
