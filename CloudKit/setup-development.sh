#!/bin/bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Uso: bash CloudKit/setup-development.sh TEAM_ID CONTAINER_ID" >&2
    exit 1
fi

team_id="$1"
container_id="$2"
script_dir="$(cd "$(dirname "$0")" && pwd)"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

target=(
    --team-id "$team_id"
    --container-id "$container_id"
    --environment development
)

echo "Exportando o esquema de Development de $container_id..."
xcrun cktool export-schema \
    "${target[@]}" \
    --output-file "$work_dir/current.ckdb"

python3 "$script_dir/prepare_schema.py" \
    "$work_dir/current.ckdb" \
    "$work_dir/leaf.ckdb"

echo "Validando tipos, campos e índices com o CloudKit..."
xcrun cktool validate-schema \
    "${target[@]}" \
    --file "$work_dir/leaf.ckdb"

echo "Aplicando o esquema em Development..."
xcrun cktool import-schema \
    "${target[@]}" \
    --file "$work_dir/leaf.ckdb"

echo "Esquema do Leaf aplicado em Development: $container_id"
