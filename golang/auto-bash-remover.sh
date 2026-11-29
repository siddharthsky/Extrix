#!/bin/bash

TARGET_FILE="$PREFIX/etc/bash.bashrc"

cat << 'EOF' > "$TARGET_FILE"
# Command history tweaks:
shopt -s histappend
shopt -s histverify
export HISTCONTROL=ignoreboth

PROMPT_DIRTRIM=2
[[ "$PS1" == '\s-\v\$ ' ]] && PS1='\[\e[0;32m\]\w\[\e[0m\] \[\e[0;97m\]\$\[\e[0m\] '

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
echo -e "\e[1;36m           CTx ENGINE           \e[0m"
echo -e "\e[1;32m└───────────────────────────────┘\e[0m"
echo ""

# ---------------- CORE ----------------
download_if_changed() {
    local file="$1"
    local url="$2"

    local tmp_file="${file}.tmp"

    curl -fsSL --retry 2 --connect-timeout 5 --max-time 30 "$url" -o "$tmp_file" || {
        echo "[!] Download failed: $file"
        rm -f "$tmp_file"
        return 1
    }

    if [[ -f "$file" ]]; then
        if cmp -s "$file" "$tmp_file"; then
            rm -f "$tmp_file"
            return 0
        fi
    fi

    echo "[#] Updating: $file"
    mv "$tmp_file" "$file"
    chmod 755 "$file"
}

run_script() {
    local script="$1"
    [[ -f "$script" ]] && bash "$script"
}

# ---------------- INIT ----------------
rm -f "$HOME/.launch"

command -v termux-am >/dev/null 2>&1 || pkg install termux-am -y

# ---------------- ACTIONS ----------------
download_if_changed "$UTIL_FILE"  "$BASE_RAW/skyutilz.sh"
download_if_changed "$INIT_FILE"  "$BASE_RAW/init_run.sh"

run_script "$INIT_FILE"
EOF

echo "[✓] Restored original bash.bashrc successfully!"
