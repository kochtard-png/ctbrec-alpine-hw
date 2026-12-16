#!/bin/sh
set -eu
export LC_ALL=C
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
state="$tmp/state"
n=0
while [ "$n" -lt 20 ]; do
    echo "cpu$n 0 0 0 0" >> "$tmp/stat"
    n=$((n + 1))
done

sample() {
    printf 'usage_usec %s\n' "$2" > "$tmp/cpu"
    printf '%s 0\n' "$1" > "$tmp/uptime"
    # PID stat fields 3 through 21, then field 22 (starttime).
    printf '1 (test process) S 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 %s\n' "${3:-1234}" > "$tmp/pid"
    output=$(awk -v state="$state" -v threshold=66 -v duration=300 \
        -f cpu-watchdog.awk "$tmp/cpu" "$tmp/uptime" "$tmp/stat" "$tmp/pid")
    set -- $output
    printf '%s %s %s %s %s\n' "$1" "$2" "$3" "$4" "$5" > "$state"
    high=$5
    percent=$6
    unhealthy=$7
}

sample 1000 1000000
[ "$percent" = -1.00 ]
[ "$unhealthy" = 0 ]
# 13.2 CPU-seconds per second = 66% of a 20-CPU host.
t=1000
u=1000000
i=0
while [ "$i" -lt 15 ]; do
    t=$((t+20))
    u=$((u+264000000))
    sample "$t" "$u"
    i=$((i+1))
    [ "$percent" = 66.00 ]
    if [ "$i" -lt 15 ]; then [ "$unhealthy" = 0 ]; fi
done
[ "$high" = 300.00 ]
[ "$unhealthy" = 1 ]
# Another high sample stays unhealthy.
sample 1320 "$((u+264000000))"
[ "$unhealthy" = 1 ]
# A low sample clears the streak.
sample 1340 "$((u+264000000+1000000))"
[ "$high" = 0.00 ]
[ "$unhealthy" = 0 ]
# A gap, restarted PID 1, and reset counter each create new baselines.
sample 1400 5000000000
[ "$percent" = -1.00 ]
sample 1420 5264000000 5678
[ "$percent" = -1.00 ]
sample 1440 100 5678
[ "$percent" = -1.00 ]
# Missing usage counter and invalid settings must not return a sample.
printf 'user_usec 100\n' > "$tmp/cpu"
if awk -v state="$state" -v threshold=66 -v duration=300 \
    -f cpu-watchdog.awk "$tmp/cpu" "$tmp/uptime" "$tmp/stat" "$tmp/pid"; then exit 1; fi
if awk -v state="$state" -v threshold=invalid -v duration=300 \
    -f cpu-watchdog.awk "$tmp/cpu" "$tmp/uptime" "$tmp/stat" "$tmp/pid"; then exit 1; fi
echo "CPU watchdog tests passed"
