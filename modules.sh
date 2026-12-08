#!/bin/sh

# Use /tmp by default since shim root filesystems are usually read-only
DOWNLOAD_DIR="/tmp"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Auto-detect if curl needs -k (bypass expired certs common in older shims)
if curl -sLo /dev/null https://mrchromebox.tech 2>/dev/null; then
    CURL_CMD="curl"
else
    CURL_CMD="curl -k"
fi

# ==========================================
# 1. MENU ITEMS (Add more items here)
# Format: Display Name|TYPE|Target|Extra Argument
#
# Types:
#   DOWNLOAD -> Target: URL | Extra: Output filename (optional)
#   SCRIPT   -> Target: Path to .sh file | Extra: Script arguments (optional)
#   CMD      -> Target: Shell command | Extra: Leave blank
# ==========================================
MENU_ITEMS="
Mrchromebox Firmware Util|CMD|$CURL_CMD -LO https://mrchromebox.tech/firmware-util.sh && sh firmware-util.sh -k|
Emudhroll|SCRIPT|/root/noarch/modules/emudhroll.sh|
"

# Handle download
download_file() {
    url="$1"
    filename="$2"

    printf "\nDownloading from: %s\n" "$url"

    if [ -n "$filename" ]; then
        $CURL_CMD -fL -# -o "${DOWNLOAD_DIR}/${filename}" "$url"
    else
        (cd "$DOWNLOAD_DIR" && $CURL_CMD -fL -# -O "$url")
    fi

    if [ $? -eq 0 ]; then
        echo "Success! File saved to $DOWNLOAD_DIR."
    else
        echo "Error: Download failed. have you connected to wifi?"
    fi
}

# Handle local script execution
run_script() {
    script_path="$1"
    args="$2"

    if [ ! -f "$script_path" ]; then
        printf "\nError: Script not found at '%s'\n" "$script_path"
        return 1
    fi

    printf "\nRunning script: %s %s\n" "$script_path" "$args"
    # Use sh instead of bash for maximum shim compatibility
    sh "$script_path" $args
}

# Handle shell command execution
run_command() {
    cmd="$1"
    printf "\nExecuting: %s\n" "$cmd"
    eval "$cmd"
}

# Menu loop
while true; do
    echo "____  _   ___  ____  __ __  __ _____ ____      "
    echo "/ ___|| | | \ \/ /  \/  |  \/  |___ /|  _ \  _  "
    echo "\___ \| |_| |\  /| |\/| | |\/| | |_ \| |_) || |_"
    echo " ___) |  _  |/  \| |  | | |  | |___) |  _ <_   _|"
    echo "|____/|_| |_/_/\_\_|  |_|_|  |_|____/|_| \_\|_| " 


    count=0
    # Parse newline-separated MENU_ITEMS safely in POSIX sh
    IFS='
'
    for line in $MENU_ITEMS; do
        [ -z "$line" ] && continue
        count=$((count + 1))
        name=$(printf "%s" "$line" | cut -d'|' -f1)
        printf "%d) %s\n" "$count" "$name"
    done
    unset IFS

    custom_url_opt=$((count + 1))
    custom_cmd_opt=$((count + 2))
    exit_opt=$((count + 3))

    printf "%d) Enter a custom URL\n" "$custom_url_opt"
    printf "%d) Run a custom shell command\n" "$custom_cmd_opt"
    printf "%d) Exit\n" "$exit_opt"
    echo "------------------------------"
    printf "Select an option [1-%d]: " "$exit_opt"
    read -r choice

    # Validate that input is a positive integer (POSIX compliant)
    case "$choice" in
        ''|*[!0-9]*)
            echo "please follow instructions"
            continue
            ;;
    esac

    # Handle Built-in Menu Items
    if [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ]; then
        current=0
        selected_line=""
        IFS='
'
        for line in $MENU_ITEMS; do
            [ -z "$line" ] && continue
            current=$((current + 1))
            if [ "$current" -eq "$choice" ]; then
                selected_line="$line"
                break
            fi
        done
        unset IFS

        type=$(printf "%s" "$selected_line" | cut -d'|' -f2)
        target=$(printf "%s" "$selected_line" | cut -d'|' -f3)
        extra=$(printf "%s" "$selected_line" | cut -d'|' -f4)

        case "$type" in
            DOWNLOAD) download_file "$target" "$extra" ;;
            SCRIPT)   run_script "$target" "$extra" ;;
            CMD)      run_command "$target" ;;
            *)        echo "Error: Unknown action type '$type'" ;;
        esac

    # Handle Custom URL
    elif [ "$choice" -eq "$custom_url_opt" ]; then
        printf "Enter URL: "
        read -r custom_url
        if [ -z "$custom_url" ]; then
            echo "obviously it can't be empty."
            continue
        fi
        printf "Save as filename (leave blank to keep original name): "
        read -r custom_name
        download_file "$custom_url" "$custom_name"

    # Handle Custom Command
    elif [ "$choice" -eq "$custom_cmd_opt" ]; then
        printf "Enter shell command: "
        read -r custom_cmd
        if [ -z "$custom_cmd" ]; then
            echo "obviously it can't be empty."
            continue
        fi
        run_command "$custom_cmd"

    # Handle Exit
    elif [ "$choice" -eq "$exit_opt" ]; then
        echo "Goodbye!"
        break
    else
        echo "invalid. choose between 1 and $exit_opt."
    fi
done


