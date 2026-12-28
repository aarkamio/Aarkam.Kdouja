# Samples this WSL machine's kernel counters once a second for an hour: real telemetry for the 1.3.9 compression gate.
# Output: one line per point, "series<TAB>unix_ms<TAB>value".
set -u
OUT=${OUT:-./telemetry-raw.tsv}
: > "$OUT"
end=$(( $(date +%s) + ${SECONDS_TO_RUN:-3600} ))
while [ "$(date +%s)" -lt "$end" ]; do
  t=$(date +%s%3N)
  {
    awk -v t="$t" '/^cpu/ { for (i = 2; i <= NF; i++) printf "stat.%s.f%d\t%s\t%s\n", $1, i - 1, t, $i }' /proc/stat
    awk -v t="$t" '{ gsub(":", "", $1); printf "meminfo.%s\t%s\t%s\n", $1, t, $2 }' /proc/meminfo
    awk -v t="$t" '{ printf "vmstat.%s\t%s\t%s\n", $1, t, $2 }' /proc/vmstat
    awk -v t="$t" 'NR > 2 { gsub(":", "", $1); for (i = 2; i <= NF; i++) printf "net.%s.f%d\t%s\t%s\n", $1, i - 1, t, $i }' /proc/net/dev
    awk -v t="$t" '$3 !~ /^loop|^ram/ { for (i = 4; i <= 14; i++) printf "disk.%s.f%d\t%s\t%s\n", $3, i - 3, t, $i }' /proc/diskstats
    awk -v t="$t" '{ printf "load.1m\t%s\t%s\nload.5m\t%s\t%s\nload.15m\t%s\t%s\n", t, $1, t, $2, t, $3 }' /proc/loadavg
  } >> "$OUT"
  sleep 1
done
echo DONE > "$OUT.done"
