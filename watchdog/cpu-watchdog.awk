# Inputs: cgroup v2 cpu.stat, /proc/uptime, /proc/stat, /proc/1/stat.
# Output: PID 1 start ticks, host CPUs, uptime, usage usec, high seconds,
#         sample CPU percent (-1 for a new baseline), unhealthy flag.
function number(s) { return s ~ /^[0-9]+([.][0-9]+)?$/ }
BEGIN {
    if (!number(threshold) || threshold <= 0 || threshold > 100 ||
        !number(duration) || duration <= 0) {
        invalid = 1
        exit 2
    }
}
FILENAME == ARGV[1] && $1 == "usage_usec" { usage = $2 }
FILENAME == ARGV[2] && FNR == 1 { uptime = $1 }
FILENAME == ARGV[3] && $1 ~ /^cpu[0-9]+$/ { cpus++ }
FILENAME == ARGV[4] && FNR == 1 {
    # Strip PID and parenthesised command (which can contain spaces).
    line = $0
    sub(/^.*\) /, "", line)
    split(line, fields, " ")
    start = fields[20]
}
END {
    if (invalid || !number(usage) || !number(uptime) ||
        !number(start) || cpus < 1) exit 2

    high = 0
    percent = -1
    if ((getline previous < state) == 1) {
        n = split(previous, p, " ")
        elapsed = uptime - p[3]
        # Reject old process state, changed CPU count, invalid counters,
        # and gaps too large to infer sustained load at a 20s check interval.
        if (n == 5 && number(p[1]) && number(p[2]) && number(p[3]) &&
            number(p[4]) && number(p[5]) &&
            p[1] == start && p[2] == cpus &&
            elapsed > 0 && elapsed <= 45 && usage >= p[4]) {
            percent = 100 * (usage - p[4]) / (elapsed * 1000000 * cpus)
            if (percent >= threshold) high = p[5] + elapsed
        }
    }
    close(state)
    printf "%.0f %d %.2f %.0f %.2f %.2f %d\n", start, cpus, uptime, usage, high, percent, (high >= duration)
}
