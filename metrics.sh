#!/usr/bin/env bash
set -euo pipefail

component="${1:-}"
shift || true

usage() {
  case "$component" in
    runchart)
      cat <<EOF
Usage: runchart [options] --item LABEL=CMD [--item LABEL=CMD ...]

Options:
  --title TITLE       Component title (default: runchart)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --scale N           Decimal places (default: 1)
  --theme THEME       dark or light (default: dark)
  --no-legend         Disable legend
  --no-details        Disable legend details
  --item LABEL=CMD    Item label and sample command (repeatable)
  --color N           8-bit color for the previous --item
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    sparkline)
      cat <<EOF
Usage: sparkline [options] <sample-cmd>

Options:
  --title TITLE       Component title (default: sparkline)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --scale N           Decimal places (default: 1)
  --theme THEME       dark or light (default: dark)
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    barchart)
      cat <<EOF
Usage: barchart [options] --item LABEL=CMD [--item LABEL=CMD ...]

Options:
  --title TITLE       Component title (default: barchart)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --scale N           Decimal places (default: 1)
  --theme THEME       dark or light (default: dark)
  --item LABEL=CMD    Item label and sample command (repeatable)
  --color N           8-bit color for the previous --item
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    gauge)
      cat <<EOF
Usage: gauge [options] --cur CMD --max CMD [--min CMD]

Options:
  --title TITLE       Component title (default: gauge)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --scale N           Decimal places (default: 1)
  --theme THEME       dark or light (default: dark)
  --color N           8-bit color number
  --percent-only      Show percentage only
  --cur CMD           Sample command for current value
  --max CMD           Sample command for max value
  --min CMD           Sample command for min value (default: echo 0)
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    textbox)
      cat <<EOF
Usage: textbox [options] <sample-cmd>

Options:
  --title TITLE       Component title (default: textbox)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --theme THEME       dark or light (default: dark)
  --color N           8-bit color number
  --no-border         Hide border
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    asciibox)
      cat <<EOF
Usage: asciibox [options] <sample-cmd>

Options:
  --title TITLE       Component title (default: asciibox)
  --rate-ms MS        Sampling rate in ms (default: 1000)
  --theme THEME       dark or light (default: dark)
  --font FONT         2d or 3d (default: 2d)
  --color N           8-bit color number
  --no-border         Hide border
  --pty               Enable PTY mode
  --init CMD          Init command
  --transform CMD     Transform command
  -h, --help          Show this help
EOF
      ;;
    *)
      echo "Unknown component: $component" >&2
      echo "Expected: runchart, sparkline, barchart, gauge, textbox, asciibox" >&2
      exit 1
      ;;
  esac
}

title="$component"
rate_ms=1000
scale=1
theme="dark"
color=""
border=true
percent_only=false
legend_enabled=true
legend_details=true
font="2d"
pty=false
init_cmd=""
transform_cmd=""
cur_cmd=""
max_cmd=""
min_cmd="echo 0"
sample_cmd=""
items='[]'

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --title)
      title="$2"; shift 2 ;;
    --rate-ms)
      rate_ms="$2"; shift 2 ;;
    --scale)
      scale="$2"; shift 2 ;;
    --theme)
      theme="$2"; shift 2 ;;
    --font)
      font="$2"; shift 2 ;;
    --color)
      if [ "$component" = "runchart" ] || [ "$component" = "barchart" ]; then
        items="$(jq -c --argjson c "$2" '.[-1].color = $c' <<< "$items")"
      else
        color="$2"
      fi
      shift 2 ;;
    --no-border)
      border=false; shift ;;
    --percent-only)
      percent_only=true; shift ;;
    --no-legend)
      legend_enabled=false; shift ;;
    --no-details)
      legend_details=false; shift ;;
    --pty)
      pty=true; shift ;;
    --init)
      init_cmd="$2"; shift 2 ;;
    --transform)
      transform_cmd="$2"; shift 2 ;;
    --cur)
      cur_cmd="$2"; shift 2 ;;
    --max)
      max_cmd="$2"; shift 2 ;;
    --min)
      min_cmd="$2"; shift 2 ;;
    --item)
      label="${2%%=*}"
      cmd="${2#*=}"
      items="$(jq -c --arg l "$label" --arg s "$cmd" '. + [{label: $l, sample: $s}]' <<< "$items")"
      shift 2 ;;
    --)
      shift
      sample_cmd="$*"
      break ;;
    -*)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1 ;;
    *)
      if [ -z "$sample_cmd" ]; then
        sample_cmd="$1"
      else
        sample_cmd="$sample_cmd $1"
      fi
      shift ;;
  esac
done

case "$component" in
  runchart)
    if [ "$(jq 'length' <<< "$items")" -eq 0 ]; then
      echo "Error: at least one --item LABEL=CMD is required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --argjson scale "$scale" \
      --argjson legend_enabled "$legend_enabled" \
      --argjson legend_details "$legend_details" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      --argjson items "$items" \
      '{
        theme: $theme,
        runcharts: [{
          title: $title,
          "rate-ms": $rate,
          scale: $scale,
          legend: { enabled: $legend_enabled, details: $legend_details },
          items: ($items | map(
            . + (if $pty then {pty: true} else {} end)
              + (if $init != "" then {init: $init} else {} end)
              + (if $transform != "" then {transform: $transform} else {} end)
          ))
        }]
      }')"
    ;;
  barchart)
    if [ "$(jq 'length' <<< "$items")" -eq 0 ]; then
      echo "Error: at least one --item LABEL=CMD is required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --argjson scale "$scale" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      --argjson items "$items" \
      '{
        theme: $theme,
        barcharts: [{
          title: $title,
          "rate-ms": $rate,
          scale: $scale,
          items: ($items | map(
            . + (if $pty then {pty: true} else {} end)
              + (if $init != "" then {init: $init} else {} end)
              + (if $transform != "" then {transform: $transform} else {} end)
          ))
        }]
      }')"
    ;;
  sparkline)
    if [ -z "$sample_cmd" ]; then
      echo "Error: sample command required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --argjson scale "$scale" \
      --arg sample "$sample_cmd" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      '{
        theme: $theme,
        sparklines: [({
          title: $title,
          "rate-ms": $rate,
          scale: $scale,
          sample: $sample
        } + (if $pty then {pty: true} else {} end)
          + (if $init != "" then {init: $init} else {} end)
          + (if $transform != "" then {transform: $transform} else {} end))]
      }')"
    ;;
  gauge)
    if [ -z "$cur_cmd" ] || [ -z "$max_cmd" ]; then
      echo "Error: --cur and --max are required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --argjson scale "$scale" \
      --argjson percent_only "$percent_only" \
      --arg color "$color" \
      --arg cur "$cur_cmd" \
      --arg max "$max_cmd" \
      --arg min "$min_cmd" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      '{
        theme: $theme,
        gauges: [({
          title: $title,
          "rate-ms": $rate,
          scale: $scale,
          "percent-only": $percent_only,
          cur: ({sample: $cur} + (if $pty then {pty: true} else {} end) + (if $init != "" then {init: $init} else {} end) + (if $transform != "" then {transform: $transform} else {} end)),
          max: {sample: $max},
          min: {sample: $min}
        } + (if $color != "" then {color: ($color | tonumber)} else {} end))]
      }')"
    ;;
  textbox)
    if [ -z "$sample_cmd" ]; then
      echo "Error: sample command required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --argjson border "$border" \
      --arg color "$color" \
      --arg sample "$sample_cmd" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      '{
        theme: $theme,
        textboxes: [({
          title: $title,
          "rate-ms": $rate,
          border: $border,
          sample: $sample
        } + (if $color != "" then {color: ($color | tonumber)} else {} end)
          + (if $pty then {pty: true} else {} end)
          + (if $init != "" then {init: $init} else {} end)
          + (if $transform != "" then {transform: $transform} else {} end))]
      }')"
    ;;
  asciibox)
    if [ -z "$sample_cmd" ]; then
      echo "Error: sample command required" >&2
      exit 1
    fi
    cfg="$(jq -n \
      --arg theme "$theme" \
      --arg title "$title" \
      --argjson rate "$rate_ms" \
      --arg font "$font" \
      --argjson border "$border" \
      --arg color "$color" \
      --arg sample "$sample_cmd" \
      --argjson pty "$pty" \
      --arg init "$init_cmd" \
      --arg transform "$transform_cmd" \
      '{
        theme: $theme,
        asciiboxes: [({
          title: $title,
          "rate-ms": $rate,
          font: $font,
          border: $border,
          sample: $sample
        } + (if $color != "" then {color: ($color | tonumber)} else {} end)
          + (if $pty then {pty: true} else {} end)
          + (if $init != "" then {init: $init} else {} end)
          + (if $transform != "" then {transform: $transform} else {} end))]
      }')"
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac

tmp="$(mktemp --suffix=.yml)"
trap 'rm -f "$tmp"' EXIT
printf '%s\n' "$cfg" > "$tmp"
sampler --config "$tmp"
