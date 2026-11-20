#!/usr/bin/env bash
# Poll LaunchDarkly approval requests until at least one stops awaiting review.
# Usage: poll.sh <MAX_SECONDS> <ID> [<ID>...]
#
# One ID is read with the get endpoint. Two or more are read with one list call
# per tick: the requests their requestor created whose change is still pending.
# A watched ID missing from that list is read once with the get endpoint to
# find out why.
#
# Env: LD_BASE_URI (default https://app.ld.catamorphic.com), INTERVAL seconds
# between ticks (default 120), SETTLE seconds to wait after the first change so
# a reviewer working through a batch is reported once (default 45).
#
# Output, one line per watched request:
#   REVIEWED <approved|declined> <id> <resource>  reviewed, change not applied
#   DONE <status> <reviewStatus> <id> <resource>  change completed, scheduled
#                                                 or failed
#   WAITING <id> <resource>                       still awaiting review
# followed by "REMAINING <seconds>" until the deadline.
#
# Exit codes: 0 = at least one request stopped awaiting review, 2 = the API
# failed 10 ticks in a row, 3 = deadline reached with every request still
# awaiting review, 4 = bad input (unknown ID, or IDs from different requestors).
set -u

if [ $# -lt 2 ]; then
  echo "usage: poll.sh <MAX_SECONDS> <ID> [<ID>...]" >&2
  exit 4
fi
MAX_SECONDS=$1
shift
IDS=("$@")
BASE=${LD_BASE_URI:-https://app.ld.catamorphic.com}
INTERVAL=${INTERVAL:-120}
SETTLE=${SETTLE:-45}
MAX_FAILED_TICKS=10
PAGE=200
DEADLINE=$(( $(date +%s) + MAX_SECONDS ))
ROW='[._id, .status, .reviewStatus, (.resourceId | sub(";[^:]*"; "")), .requestorId] | @tsv'
REQUESTOR=""
ROWS=""

# Prints one row for the request. Returns 4 if it does not exist, 1 on any
# other failure.
get_one() {
  local r
  r=$(ldcli approval-requests get --base-uri "$BASE" --id "$1" -o json 2>&1)
  jq -er "$ROW" <<<"$r" 2>/dev/null && return 0
  [ "$(jq -r '.code? // empty' <<<"$r" 2>/dev/null)" = not_found ] && return 4
  return 1
}

# Prints one row per request REQUESTOR created whose change is still pending.
list_pending() {
  local offset=0 page total
  while true; do
    page=$(ldcli approval-requests list --base-uri "$BASE" -o json \
      --filter "requestorId equals $REQUESTOR,status anyOf [\"pending\"]" \
      --limit "$PAGE" --offset "$offset" 2>/dev/null) || return 1
    total=$(jq -er '.totalCount' <<<"$page" 2>/dev/null) || return 1
    jq -r ".items[] | $ROW" <<<"$page" || return 1
    offset=$((offset + PAGE))
    [ "$offset" -ge "$total" ] && return 0
  done
}

# Sets ROWS to one row per watched ID. Returns 1 on a transient failure and 4
# on bad input, leaving ROWS as it was.
scan() {
  local rows="" row rc id listed
  if [ ${#IDS[@]} -eq 1 ]; then
    row=$(get_one "${IDS[0]}")
    rc=$?
    [ "$rc" -eq 4 ] && echo "UNKNOWN ${IDS[0]}"
    [ "$rc" -ne 0 ] && return "$rc"
    ROWS=$row
    return 0
  fi
  if [ -z "$REQUESTOR" ]; then
    row=$(get_one "${IDS[0]}")
    rc=$?
    [ "$rc" -eq 4 ] && echo "UNKNOWN ${IDS[0]}"
    [ "$rc" -ne 0 ] && return "$rc"
    REQUESTOR=$(cut -f5 <<<"$row")
  fi
  listed=$(list_pending) || return 1
  for id in "${IDS[@]}"; do
    row=$(awk -F'\t' -v id="$id" '$1 == id' <<<"$listed")
    if [ -z "$row" ]; then
      row=$(get_one "$id")
      rc=$?
      [ "$rc" -eq 4 ] && echo "UNKNOWN $id"
      [ "$rc" -ne 0 ] && return "$rc"
      if [ "$(cut -f5 <<<"$row")" != "$REQUESTOR" ]; then
        echo "DIFFERENT_REQUESTOR $id was not created by the requestor of ${IDS[0]}; poll it separately"
        return 4
      fi
    fi
    rows+="$row"$'\n'
  done
  ROWS=$rows
}

report() {
  local id st rs res _
  while IFS=$'\t' read -r id st rs res _; do
    [ -n "$id" ] || continue
    case "$st/$rs" in
      pending/pending) echo "WAITING $id $res" ;;
      pending/*) echo "REVIEWED $rs $id $res" ;;
      *) echo "DONE $st $rs $id $res" ;;
    esac
  done <<<"$ROWS"
  local remaining=$(( DEADLINE - $(date +%s) ))
  echo "REMAINING $(( remaining > 0 ? remaining : 0 ))"
}

something_changed() {
  awk -F'\t' '$1 != "" && !($2 == "pending" && $3 == "pending") { found = 1 } END { exit !found }' <<<"$ROWS"
}

failed_ticks=0
while true; do
  scan
  rc=$?
  [ "$rc" -eq 4 ] && exit 4
  if [ "$rc" -eq 0 ]; then
    failed_ticks=0
    if something_changed; then
      sleep "$SETTLE"
      scan
      report
      exit 0
    fi
  else
    failed_ticks=$((failed_ticks + 1))
    if [ "$failed_ticks" -ge "$MAX_FAILED_TICKS" ]; then
      echo "POLL_FAILING could not read the approval requests $failed_ticks ticks in a row"
      exit 2
    fi
  fi
  if [ "$(date +%s)" -ge "$DEADLINE" ]; then
    echo "DEADLINE reached with no request reviewed"
    report
    exit 3
  fi
  sleep "$INTERVAL"
done
