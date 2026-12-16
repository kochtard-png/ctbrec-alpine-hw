#!/usr/bin/with-contenv sh
# Keep the original upstream health check and its failure behaviour.
set +x
sh -x /app/healthcheck-upstream.sh || exit $?

[ "${CPU_WATCHDOG_ENABLED:-false}" = true ] || exit 0
export LC_ALL=C
umask 077
state=/tmp/ctbrec-cpu-watchdog.state
threshold=${CPU_WATCHDOG_THRESHOLD:-66}
duration=${CPU_WATCHDOG_DURATION:-300}

# Fail open on unreadable metrics or invalid configuration: the HTTP check
# still works, but never restart a container based on missing CPU data.
if ! sample=$(awk -v state="$state" -v threshold="$threshold" -v duration="$duration" \
    -f /app/cpu-watchdog.awk /sys/fs/cgroup/cpu.stat /proc/uptime /proc/stat /proc/1/stat); then
    rm -f "$state"
    echo "CPU watchdog: unavailable (check cgroup v2 and configuration)" >&2
    exit 0
fi

# The sampler emits seven whitespace-separated numeric fields.
read -r start cpus uptime usage high percent unhealthy <<SAMPLE
$sample
SAMPLE
tmp=$(mktemp "${state}.XXXXXX") || exit 0
trap 'rm -f "$tmp"' EXIT
if ! printf '%s %s %s %s %s\n' "$start" "$cpus" "$uptime" "$usage" "$high" > "$tmp" ||
    ! mv -f "$tmp" "$state"; then
    rm -f "$state"
    echo "CPU watchdog: unable to save sample" >&2
    exit 0
fi
if [ "$unhealthy" = 1 ]; then
    echo "CPU watchdog: ${percent}% of host CPU for ${high}s above ${threshold}% threshold" >&2
    exit 1
fi
echo "CPU watchdog: ${percent}% host CPU; ${high}s above ${threshold}% threshold (-1 = baseline)"
exit 0
