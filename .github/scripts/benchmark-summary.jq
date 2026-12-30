# Summarizes benchmark results from results/{base,head}-<round>.json as a
# markdown table. Each round runs base and head back to back on the same
# runner, so the per-round head/base ratio is the least noisy comparison.
# Usage: jq -rn -f benchmark-summary.jq results/*.json

def r3: . * 1000 | round / 1000;
def mean: add / length;
def sd: mean as $m | if length > 1 then (map(. - $m | . * .) | add / (length - 1) | sqrt) else 0 end;
def median: sort | if length % 2 == 1 then .[length / 2 | floor]
                   else (.[length / 2 - 1] + .[length / 2]) / 2 end;
def fmt: if length == 0 then "-"
         else "\(map(.score) | mean | r3) +- \(map(.score) | sd | r3) \(.[0].unit)" end;
[ inputs as $doc
  | (input_filename | capture("(?<side>base|head)-(?<round>[0-9]+)\\.json$")) as $f
  | $doc[]
  | { side: $f.side, round: ($f.round | tonumber),
      name: (.benchmark | split(".") | .[-2:] | join(".")),
      score: .primaryMetric.score, unit: .primaryMetric.scoreUnit } ]
| "| Benchmark | Base | Head | Head/Base median [min, max] |",
  "|---|---:|---:|---:|",
  ( group_by(.name)[]
    | map(select(.side == "base")) as $b
    | map(select(.side == "head")) as $h
    | [ $b[] as $x | $h[] | select(.round == $x.round and $x.score > 0)
        | .score / $x.score ] as $ratios
    | "| \(.[0].name) | \($b | fmt) | \($h | fmt) | "
      + (if ($ratios | length) > 0
         then "\($ratios | median | . * 100 | round / 100)x [\($ratios | min | . * 100 | round / 100), \($ratios | max | . * 100 | round / 100)]"
         else "-" end)
      + " |" )
