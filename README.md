# metrics.nix

CLI outputs for each [sqshq/sampler](https://github.com/sqshq/sampler) component without writing YAML.

## runchart

```sh
nix run .#runchart -- --title "Latency" --scale 2 \
  --item "GOOGLE=curl -o /dev/null -s -w '%{time_total}' https://www.google.com" \
  --item "BING=curl -o /dev/null -s -w '%{time_total}' https://www.bing.com"
```

## sparkline

```sh
nix run .#sparkline -- --title "CPU" --scale 0 "ps -A -o %cpu | awk '{s+=\$1} END {print s}'"
```

## barchart

```sh
nix run .#barchart -- --title "Counts" \
  --item "A=echo 10" \
  --item "B=echo 25"
```

## gauge

```sh
nix run .#gauge -- --title "Minute" --cur "date +%S" --max "echo 60" --min "echo 0"
```

## textbox

```sh
nix run .#textbox -- --title "Docker" "docker stats --no-stream"
```

## asciibox

```sh
nix run .#asciibox -- --title "UTC" --font 3d "env TZ=UTC date +%r"
```
