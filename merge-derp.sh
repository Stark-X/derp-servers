#!/bin/bash

FILTERED_RESULTS="filtered-derp.json"
EXISTING_CONFIG="existing-derp.json"
OUTPUT_FILE="merged-derp.json"

# Save filtered results
./filter-derp.sh > "$FILTERED_RESULTS" 2>/dev/null

# Merge: create separate region for each DERP server with unique node names
jq --slurpfile filtered "$FILTERED_RESULTS" '
  .derpMap.Regions += (
    $filtered[0] | to_entries | map({
      key: (900 + .key + 1 | tostring),
      value: {
        RegionID: (900 + .key + 1),
        RegionCode: ("Aliyun-cn-sz-" + (.key + 1 | tostring)),
        RegionName: ("深圳-" + (.key + 1 | tostring)),
        Nodes: [{
          Name: (900 + .key + 1 | tostring),
          RegionID: (900 + .key + 1),
          HostName: .value.ip,
          DERPPort: (.value.port | tonumber),
          InsecureForTests: true
        }]
      }
    }) | from_entries
  )
' "$EXISTING_CONFIG" > "$OUTPUT_FILE"

echo "Merged configuration saved to $OUTPUT_FILE"
