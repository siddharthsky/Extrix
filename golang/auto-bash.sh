#!/bin/bash

TARGET_FILE="$PREFIX/etc/bash.bashrc"

cat << 'EOF' > "$TARGET_FILE"
# Command history tweaks:
shopt -s histappend
shopt -s histverify
export HISTCONTROL=ignoreboth

# Default command line prompt.
PROMPT_DIRTRIM=2
[[ "$PS1" == '\s-\v\$ ' ]] && PS1='\[\e[0;32m\]\w\[\e[0m\] \[\e[0;97m\]\$\[\e[0m\] '

# Handles nonexistent commands.
if [ -x "/data/data/com.termux/files/usr/libexec/termux/command-not-found" ]; then
	command_not_found_handle() {
		"/data/data/com.termux/files/usr"/libexec/termux/command-not-found "$1"
	}
fi

[ -r /data/data/com.termux/files/usr/share/bash-completion/bash_completion ] && . /data/data/com.termux/files/usr/share/bash-completion/bash_completion

#######################################################
# ---------------- CONFIG ----------------
BASE_RAW="https://raw.githubusercontent.com/siddharthsky/Extrix/refs/heads/main/golang"

INIT_FILE="$HOME/.init_run.sh"
UTIL_FILE="$HOME/.skyutilz.sh"

# ---------------- UI ----------------
echo ""
echo -e "\e[1;32m┌───────────────────────────────┐\e[0m"
echo -e "\e[1;36m           CTx ENGINEXD           \e[0m"
echo -e "\e[1;32m└───────────────────────────────┘\e[0m"
echo ""

# ---------------- CORE ----------------
download_if_changed() {
    local file="$1"
    local url="$2"
    local tmp_file="${file}.tmp"

    curl -fsSL --connect-timeout 3 --max-time 15 "$url" -o "$tmp_file" 2>/dev/null || {
        rm -f "$tmp_file"
        return 1
    }

    if [[ -f "$file" ]]; then
        if cmp -s "$file" "$tmp_file"; then
            rm -f "$tmp_file"
            return 0
        fi
    fi

    echo -e "\e[1;33m[#] Updating: $(basename "$file")\e[0m"
    mv "$tmp_file" "$file"
    chmod 755 "$file"
}

run_script() {
    local script="$1"
    [[ -f "$script" ]] && bash "$script"
}

# ---------------- INIT ----------------
rm -f "$HOME/.launch"

# ---------------- ACTIONS ----------------

# 1. RUN INSTANTLY FROM LOCAL FILE (0ms delay!)
if [[ -f "$INIT_FILE" ]]; then
    bash "$INIT_FILE"
fi

# 2. UPDATE IN BACKGROUND (Non-blocking & prints message if updated)
(
    download_if_changed "$UTIL_FILE" "$BASE_RAW/skyutilz.sh"
    download_if_changed "$INIT_FILE" "$BASE_RAW/init_run.sh"

    if [[ ! -f "$INIT_FILE" && -f "$HOME/.init_run.sh" ]]; then
        bash "$HOME/.init_run.sh"
    fi
) &
EOF

echo "[✓] bash.bashrc successfully replaced with Option B!"
