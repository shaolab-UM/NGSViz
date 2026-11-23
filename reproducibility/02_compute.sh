#!/usr/bin/env bash
set -euo pipefail

mode=${1:?validate or run}
request_dir=${2:?request directory}
[[ $mode == validate || $mode == run ]]
shopt -s nullglob
requests=("$request_dir"/*.request.json)
(( ${#requests[@]} > 0 )) || { echo "No requests in $request_dir" >&2; exit 1; }

json_value() {
  python3 -c 'import json,sys; value=json.load(open(sys.argv[1]));
for key in sys.argv[2].split("."): value=value[key]
print(value)' "$1" "$2"
}

native() {
  local config java jar
  config=$(json_value "$2" system_config)
  java=$(json_value "$config" toolParas.java_path)
  jar="$(json_value "$config" toolParas.tool_path)/$(json_value "$config" toolParas.tool_name)"
  "$java" -jar "$jar" "$1" --request "$2"
}

for request in "${requests[@]}"; do
  native validate-compute "$request"
  if [[ $mode == run ]]; then
    output=$(json_value "$request" output_dir)
    [[ ! -e $output ]] || { echo "Output exists: $output" >&2; exit 1; }
  fi
done

if [[ $mode == run ]]; then
  for request in "${requests[@]}"; do
    output=$(json_value "$request" output_dir)
    native run-compute "$request"
    [[ $(json_value "$output/compute_manifest.json" status) == completed ]]
  done
fi
