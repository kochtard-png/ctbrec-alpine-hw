# ctbrec-alpine-hw
CTBRec Alpine with hardware encoding support and automated upstream builds

## Optional CPU watchdog

The image keeps the upstream HTTP health check. To additionally detect sustained excessive CPU usage, set these environment variables on each container:

| Variable | Default | Meaning |
| --- | --- | --- |
| `CPU_WATCHDOG_ENABLED` | `false` | Set to `true` to enable CPU monitoring |
| `CPU_WATCHDOG_THRESHOLD` | `66` | Percentage of total host logical CPU capacity (not Docker's per-core CPU percentage) |
| `CPU_WATCHDOG_DURATION` | `300` | Consecutive seconds at or above the threshold |

On a 20-logical-CPU host, 66% corresponds to approximately 1320% in `docker stats`. The threshold applies separately to each container.

The check uses Linux cgroup v2 CPU accounting and the host CPU count from `/proc/stat`. Each existing health check samples CPU usage without sleeping. Keep the inherited 20-second health-check interval: intervals longer than 45 seconds reset the high-CPU streak. A lower reading, container restart or counter reset also resets the streak. Missing CPU metrics or invalid settings leave the original HTTP health check in control and emit a diagnostic.

Once the threshold has been sustained for the configured duration, the health check fails. Docker marks the container unhealthy according to its existing retry settings. An external auto-heal service (such as Arcane) can then restart the container; Docker health checks do not restart containers themselves. Set a restart limit in that service to prevent restart loops.

No additional privileges, mounts, host scripts or containers are needed on cgroup v2 hosts.

### Tests

Run `sh watchdog/tests/test-watchdog.sh` from the repository root to test the CPU sampler using simulated counters and a 20-CPU host.
