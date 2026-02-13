#!/bin/bash

LATENCY_THRESHOLD=100
TIMEOUT=3
TOP_N=20

echo "Filtering alive DERP servers with latency < ${LATENCY_THRESHOLD}ms..." >&2

jq -c '.' derp-shenzhen-list.json | while read -r line; do
    ip=$(echo "$line" | jq -r '.ip')
    port=$(echo "$line" | jq -r '.port')
    
    echo "Testing $ip:$port..." >&2
    
    # Measure TCP connection time with nc
    result=$( (time nc -zv -w "$TIMEOUT" "$ip" "$port") 2>&1 )
    
    if echo "$result" | ag "succeeded" >/dev/null; then
        latency=$(echo "$result" | ag "^real" | ag -o "0m[0-9]+\.[0-9]+" | ag -o "[0-9]+\.[0-9]+")
        
        if [ -n "$latency" ]; then
            latency_ms=$(echo "$latency * 1000" | bc | cut -d. -f1)
            echo "  Latency: ${latency_ms}ms" >&2
            if [ "$latency_ms" -lt "$LATENCY_THRESHOLD" ]; then
                echo "  ✓ PASS" >&2
                echo "$line" | jq -c ". + {latency_ms: $latency_ms}"
            else
                echo "  ✗ Too slow" >&2
            fi
        else
            echo "  ✗ No latency data" >&2
        fi
    else
        echo "  ✗ Port closed/timeout" >&2
    fi
done | jq -s "sort_by(.latency_ms) | .[:$TOP_N] | map(del(.latency_ms))"
