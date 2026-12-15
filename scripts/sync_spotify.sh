#!/bin/bash

SECONDS=0
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"

# Protection against double execution
LOCKFILE="/tmp/spotify_sync.lock"
exec 200>"$LOCKFILE"
flock -n 200 || exit 1

cd /home/ariet/archive/SPOTIFY || exit 1
echo "=== Sync started: $(date) ===" > sync.log

SUMMARY=""
i=1

while IFS= read -r url; do
  [ -z "$url" ] && continue
  echo "--- Playlist $i ---" >> sync.log

  spotdl sync "$url" \
    --save-file "sync_${i}.spotdl" \
    --output "{list-name}/{artists} - {title}.{output-ext}" \
    --m3u "temp.m3u8" \
    --audio youtube-music youtube \
    --format mp3 --bitrate 320k \
    --threads 4 \
    --overwrite skip > /tmp/spotdl_current.log 2>&1

  cat /tmp/spotdl_current.log >> sync.log

  # Parse playlist name and total tracks from spotdl output
  FOUND_LINE=$(grep -m 1 "^Found [0-9]* songs in " /tmp/spotdl_current.log)
  if [ -n "$FOUND_LINE" ]; then
    TOTAL=$(echo "$FOUND_LINE" | sed -E 's/^Found ([0-9]+) songs in .*/\1/')
    PL_NAME=$(echo "$FOUND_LINE" | sed -E 's/^Found [0-9]+ songs in (.*) \(Playlist\).*/\1/' | tr -d '\r' | sed 's/[[:space:]]*$//')

    # Check if network/API errors happened during this playlist
    if grep -qE "Failed to complete request|ConnectionError|ReadTimeout" /tmp/spotdl_current.log; then
      NET_ERR=1
    else
      NET_ERR=0
    fi

    # Mirror only if no network errors and temp.m3u8 is valid
    if [ "$NET_ERR" -eq 0 ] && [ -s "temp.m3u8" ] && [ -d "$PL_NAME" ]; then
      sed '/^#/!s|^[^/]*/||' temp.m3u8 | tr -d '\r' > "${PL_NAME}/${PL_NAME}.m3u8"

      if [ "$(grep -cv '^#' "${PL_NAME}/${PL_NAME}.m3u8")" -gt 0 ]; then
        while IFS= read -r -d '' mp3; do
          fname=$(basename "$mp3")
          if [[ "$fname" == "[M] "* ]]; then
            echo "$fname" >> "${PL_NAME}/${PL_NAME}.m3u8"
            continue
          fi
          if ! grep -Fxq "$fname" "${PL_NAME}/${PL_NAME}.m3u8"; then
            rm -f "$mp3"
          fi
        done < <(find "$PL_NAME" -maxdepth 1 -type f -name "*.mp3" -print0)
      fi
    fi

    rm -f temp.m3u8
    LOCAL=$(find "$PL_NAME" -maxdepth 1 -type f -name "*.mp3" 2>/dev/null | wc -l)

    if [ "$NET_ERR" -eq 1 ]; then
      SUMMARY+="${PL_NAME} (${LOCAL}/${TOTAL}) ⚠️"$'\n'
    else
      SUMMARY+="${PL_NAME} (${LOCAL}/${TOTAL})"$'\n'
    fi
  else
    SUMMARY+="Playlist #${i} (failed to fetch)"$'\n'
    rm -f temp.m3u8
  fi

  sleep 10
  ((i++))
done < playlists.txt

rm -f /tmp/spotdl_current.log
echo "=== Sync finished: $(date) ===" >> sync.log



# Collecting stats & problematic tracks
DOWNLOADED=$(grep -c "Downloaded " sync.log)
DURATION="$((SECONDS / 60))m $((SECONDS % 60))s"
MANUAL_FILES=$(find . -type f -name "\[M\] *.mp3" -printf "%f\n")

FILTERED_ERRORS=""
while IFS= read -r line; do
  [ -z "$line" ] && continue
  if [[ "$line" == *"for song: "* ]]; then
    song_part="${line#*for song: }"
    title=$(echo "${song_part#* - }" | tr -d '\r' | sed 's/[[:space:]]*$//')
    if [ -n "$title" ] && echo "$MANUAL_FILES" | grep -Fqi "$title"; then
      continue
    fi
  fi
  FILTERED_ERRORS+="${line}"$'\n'
done < <(grep -E "LookupError|AudioProviderError|generated an exception" sync.log)

ERR_COUNT=$(echo -n "$FILTERED_ERRORS" | grep -c .)
ERRORS=$(echo -n "$FILTERED_ERRORS" | head -n 30)



# Message 1: Clean dashboard with playlist stats
MSG1="🎵 Spotify Sync finished (${DURATION})

✅ New tracks: ${DOWNLOADED}
❌ Errors: ${ERR_COUNT}

${SUMMARY}"

tg-notify "$MSG1"



# Message 2: Problematic tracks (only if errors exist)
if [ "$ERR_COUNT" -gt 0 ]; then
  MSG2="⚠️ Unable to download (showing up to 30 of ${ERR_COUNT}):

${ERRORS}"
  tg-notify "$MSG2"
fi



/usr/local/bin/sfx play sync-successful
