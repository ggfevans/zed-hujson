#!/usr/bin/env bash
# Audit Zed queries against the grammar revision pinned in extension.toml.
#
# Steps:
#   1. Parse [grammars.hujson] -> repository + rev from extension.toml.
#   2. Shallow-clone the grammar repo at that rev (cached under target/).
#   3. Confirm every node referenced in languages/hujson/*.scm exists in the
#      cloned src/node-types.json.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QUERIES_DIR="$ROOT/languages/hujson"
CACHE_DIR="$ROOT/target/grammar-cache"
EXTENSION_TOML="$ROOT/extension.toml"

if [ ! -d "$QUERIES_DIR" ]; then
  echo "no languages/hujson directory; nothing to check"
  exit 0
fi

shopt -s nullglob
query_files=("$QUERIES_DIR"/*.scm)

if [ ${#query_files[@]} -eq 0 ]; then
  echo "no .scm files in $QUERIES_DIR; nothing to check"
  exit 0
fi

# Parse [grammars.hujson] repository + rev from extension.toml.
# Awk pulls the values out of the [grammars.hujson] block; sed strips quotes.
REPO=$(awk '/^\[grammars\.hujson\]/{f=1;next} /^\[/{f=0} f && /^repository[ \t]*=/{print; exit}' "$EXTENSION_TOML" \
       | sed -E 's/.*=[[:space:]]*"([^"]+)".*/\1/')
REV=$(awk '/^\[grammars\.hujson\]/{f=1;next} /^\[/{f=0} f && /^(commit|rev)[ \t]*=/{print; exit}' "$EXTENSION_TOML" \
       | sed -E 's/.*=[[:space:]]*"([^"]+)".*/\1/')

if [ -z "$REPO" ] || [ -z "$REV" ]; then
  echo "ERROR: could not parse [grammars.hujson] repository/rev from $EXTENSION_TOML" >&2
  exit 1
fi

GRAMMAR_DIR="$CACHE_DIR/$REV"
NODE_TYPES="$GRAMMAR_DIR/src/node-types.json"

if [ ! -f "$NODE_TYPES" ]; then
  echo "fetching grammar $REPO @ $REV"
  rm -rf "$GRAMMAR_DIR"
  mkdir -p "$GRAMMAR_DIR"
  git clone --quiet --filter=blob:none "$REPO" "$GRAMMAR_DIR"
  (cd "$GRAMMAR_DIR" && git checkout --quiet "$REV")
fi

if [ ! -f "$NODE_TYPES" ]; then
  echo "ERROR: $NODE_TYPES still missing after clone" >&2
  exit 1
fi

# Audit every (node_name) capture against node-types.json. Uppercase names are
# included so a typo like (ERORR) is caught; tree-sitter's built-in ERROR and
# MISSING nodes are not in node-types.json, so they are skipped.
# Strip `;` line comments first so prose like "(used by ...)" is not audited.
# Quoted strings (with escapes) are removed whole, so a `;` inside one such as
# (#eq? @x ";") does not cut off the rest of the line, and text inside a string
# is never mistaken for a node name. Each file is read whole (-0777) so a string
# continued over an escaped line break keeps its state; `[^\n]*` keeps comment
# removal to the end of its own line. Any quote left over is unbalanced: it
# would swallow later node names, so the file is rejected instead.
strip_query() {
  perl -0777 -pe 's/"(?:[^"\\]|\\.)*"|(;[^\n]*)/defined $1 ? q() : q( )/gse' "$1"
}

fail=0
stripped=""
for f in "${query_files[@]}"; do
  cleaned=$(strip_query "$f")
  # A pattern match, not `printf | grep -q`: under pipefail an early-exiting
  # grep can SIGPIPE printf on large input and turn a hit into a miss.
  if [[ "$cleaned" == *'"'* ]]; then
    echo "UNBALANCED quote in ${f#"$ROOT"/}: a string is not closed" >&2
    fail=1
  fi
  stripped+="$cleaned"$'\n'
done

nodes=$(printf '%s' "$stripped" \
        | grep -oE '\([A-Za-z_][A-Za-z0-9_]*' | sed 's/^(//' | sort -u \
        | { grep -vxE 'ERROR|MISSING' || true; })

# Named node types declared at the top level of node-types.json. Matching any
# quoted string instead would accept field names such as "value". JSON::PP is
# a core Perl module, so this adds no dependency.
valid_nodes=$(perl -MJSON::PP -0777 -ne \
  'print "$_->{type}\n" for grep { $_->{named} } @{ decode_json($_) }' "$NODE_TYPES")

for n in $nodes; do
  if ! grep -qxF -- "$n" <<<"$valid_nodes"; then
    echo "MISSING node in node-types.json: $n" >&2
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  exit 1
fi

echo "queries OK (${#query_files[@]} files, $(echo "$nodes" | wc -w | tr -d ' ') unique nodes, grammar @ ${REV:0:8})"
