#!/bin/bash

STATE_FILE="/tmp/waybar_clock_state"
START_FILE="/tmp/waybar_clock_start"
TARGET_FILE="/tmp/waybar_clock_target"
ALARM_PID_FILE="/tmp/waybar_alarm_pid"
ALARM_MUTED_FILE="/tmp/waybar_alarm_muted"

get_state() {
    cat "$STATE_FILE" 2>/dev/null || echo "idle"
}

set_state() {
    echo "$1" > "$STATE_FILE"
}

stop_alarm() {
    if [ -f "$ALARM_PID_FILE" ]; then
        kill -9 $(cat "$ALARM_PID_FILE") 2>/dev/null
        rm -f "$ALARM_PID_FILE"
    fi
    pkill -f "paplay.*/alarm-clock-elapsed.oga" 2>/dev/null
}

start_alarm() {
    if [ ! -f "$ALARM_PID_FILE" ] && [ ! -f "$ALARM_MUTED_FILE" ]; then
        (
            while true; do
                paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1 || sleep 2
                sleep 1
            done
        ) >/dev/null 2>&1 &
        echo $! > "$ALARM_PID_FILE"
    fi
}

mute_alarm() {
    stop_alarm
    touch "$ALARM_MUTED_FILE"
}

reset_all() {
    stop_alarm
    rm -f "$STATE_FILE" "$START_FILE" "$TARGET_FILE" "$ALARM_MUTED_FILE"
}

format_time() {
    local total_secs=$1
    local is_negative=$2
    local prefix=""
    
    if [ "$is_negative" = true ]; then
        prefix="-"
    fi

    local h=$((total_secs / 3600))
    local m=$(( (total_secs % 3600) / 60 ))
    local s=$((total_secs % 60))

    if [ "$h" -gt 0 ]; then
        printf "%s%02d:%02d:%02d" "$prefix" "$h" "$m" "$s"
    else
        printf "%s%02d:%02d" "$prefix" "$m" "$s"
    fi
}

case $1 in
    right_click)
        STATE=$(get_state)
        if [ "$STATE" = "timer" ] || [ "$STATE" = "paused_timer" ]; then
            START=$(cat "$START_FILE" 2>/dev/null || echo 0)
            TARGET=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            NOW=$(date +%s)
            REMAINING=$((TARGET - (NOW - START)))
            
            if [ "$REMAINING" -le 0 ] && [ "$STATE" != "paused_timer" ]; then
                # Timer finished, left click mutes alarm
                mute_alarm
            else
                # Timer running or paused, left click resets completely
                reset_all
            fi
        elif [ "$STATE" = "stopwatch" ] || [ "$STATE" = "paused_stopwatch" ]; then
            # Reset stopwatch completely
            reset_all
        fi
        ;;

    left_click)
        STATE=$(get_state)
        # We define NOW here but will update it if we block on YAD
        NOW=$(date +%s)
        if [ "$STATE" = "idle" ]; then
            # Open YAD
            OUTPUT=$(yad --title="Set Timer" --form \
                --field="Hours:NUM" "0!0..24!1" \
                --field="Minutes:NUM" "10!0..59!1" \
                --field="Seconds:NUM" "0!0..59!1" \
                --button="Start:0" --button="Cancel:1" 2>/dev/null)
            
            if [ $? -eq 0 ] && [ -n "$OUTPUT" ]; then
                # Update NOW since yad might have taken a long time
                NOW=$(date +%s)
                H=$(echo "$OUTPUT" | awk -F'|' '{print int($1)}')
                M=$(echo "$OUTPUT" | awk -F'|' '{print int($2)}')
                S=$(echo "$OUTPUT" | awk -F'|' '{print int($3)}')
                TOTAL_SECS=$((H * 3600 + M * 60 + S))

                if [ "$TOTAL_SECS" -eq 0 ]; then
                    set_state "stopwatch"
                    echo "$NOW" > "$START_FILE"
                else
                    set_state "timer"
                    echo "$NOW" > "$START_FILE"
                    echo "$TOTAL_SECS" > "$TARGET_FILE"
                fi
                rm -f "$ALARM_MUTED_FILE"
            fi
        elif [ "$STATE" = "timer" ]; then
            START=$(cat "$START_FILE" 2>/dev/null || echo 0)
            TARGET=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            REMAINING=$((TARGET - (NOW - START)))
            
            if [ "$REMAINING" -le 0 ]; then
                # Timer finished, right click resets everything completely
                reset_all
            else
                # Pause the timer
                set_state "paused_timer"
                echo "$REMAINING" > "$TARGET_FILE" # Target now stores paused remaining time
            fi
        elif [ "$STATE" = "paused_timer" ]; then
            # Unpause timer
            set_state "timer"
            echo "$NOW" > "$START_FILE"
            # Target is already the remaining time, so we just set start to now
        elif [ "$STATE" = "stopwatch" ]; then
            # Pause stopwatch
            START=$(cat "$START_FILE" 2>/dev/null || echo 0)
            ELAPSED=$((NOW - START))
            set_state "paused_stopwatch"
            echo "$ELAPSED" > "$TARGET_FILE" # Target stores paused elapsed time
        elif [ "$STATE" = "paused_stopwatch" ]; then
            # Unpause stopwatch
            ELAPSED=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            set_state "stopwatch"
            echo $((NOW - ELAPSED)) > "$START_FILE"
        fi
        ;;

    update|*)
        STATE=$(get_state)
        NOW=$(date +%s)
        
        if [ "$STATE" = "stopwatch" ]; then
            START=$(cat "$START_FILE" 2>/dev/null || echo "$NOW")
            ELAPSED=$((NOW - START))
            printf '{"text": "󱎫 %s"}\n' "$(format_time $ELAPSED false)"
            
        elif [ "$STATE" = "paused_stopwatch" ]; then
            ELAPSED=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            printf '{"text": "⏸ %s"}\n' "$(format_time $ELAPSED false)"
            
        elif [ "$STATE" = "timer" ]; then
            START=$(cat "$START_FILE" 2>/dev/null || echo "$NOW")
            TARGET=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            REMAINING=$((TARGET - (NOW - START)))

            if [ "$REMAINING" -le 0 ]; then
                start_alarm
                EXTRA=$((REMAINING * -1))
                printf '{"text": "󰂭 %s"}\n' "$(format_time $EXTRA true)"
            else
                printf '{"text": "󱎬 %s"}\n' "$(format_time $REMAINING false)"
            fi
            
        elif [ "$STATE" = "paused_timer" ]; then
            REMAINING=$(cat "$TARGET_FILE" 2>/dev/null || echo 0)
            printf '{"text": "⏸ %s"}\n' "$(format_time $REMAINING false)"
            
        else
            echo '{"text": ""}'
        fi
        ;;
esac
