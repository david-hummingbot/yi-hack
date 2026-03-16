#!/bin/bash
# =============================================================================
# Yi-Hack SD Card Setup Script
# =============================================================================
# This script helps you configure your Yi camera settings before copying to
# the SD card. It will prompt for your credentials and network details, then
# write all the required files to the 'sd_card_output/' folder ready to copy.
#
# Usage:
#   chmod +x setup.sh
#   ./setup.sh
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}/sd_card_output"
TEMPLATE_DIR="${SCRIPT_DIR}/sd"

# Colours
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Colour

banner() {
    echo ""
    echo -e "${CYAN}${BOLD}=================================================${NC}"
    echo -e "${CYAN}${BOLD}        Yi-Hack SD Card Setup                    ${NC}"
    echo -e "${CYAN}${BOLD}=================================================${NC}"
    echo ""
}

section() {
    echo ""
    echo -e "${BOLD}--- $1 ---${NC}"
}

prompt_required() {
    local var_name="$1"
    local prompt_text="$2"
    local value=""
    while [ -z "$value" ]; do
        read -rp "  ${prompt_text}: " value
        if [ -z "$value" ]; then
            echo -e "  ${RED}This field is required.${NC}"
        fi
    done
    eval "$var_name=\"$value\""
}

prompt_with_default() {
    local var_name="$1"
    local prompt_text="$2"
    local default="$3"
    read -rp "  ${prompt_text} [${default}]: " value
    if [ -z "$value" ]; then
        value="$default"
    fi
    eval "$var_name=\"$value\""
}

prompt_password() {
    local var_name="$1"
    local prompt_text="$2"
    local pw1="" pw2=""
    while true; do
        read -rsp "  ${prompt_text}: " pw1
        echo ""
        read -rsp "  Confirm ${prompt_text}: " pw2
        echo ""
        if [ "$pw1" = "$pw2" ]; then
            if [ -z "$pw1" ]; then
                echo -e "  ${RED}Password cannot be empty.${NC}"
            else
                eval "$var_name=\"$pw1\""
                break
            fi
        else
            echo -e "  ${RED}Passwords do not match. Please try again.${NC}"
        fi
    done
}

# -------------------------
banner
# -------------------------

echo -e "This script will configure your Yi-Hack firmware and output all files"
echo -e "to ${BOLD}sd_card_output/${NC} ready to copy to your FAT32 SD card."
echo ""
echo -e "${YELLOW}NOTE:${NC} All settings can be changed later by editing the files"
echo -e "      in ${BOLD}sd_card_output/test/${NC} and re-copying to the SD card."

# ================================
section "Root Password (for Telnet access)"
# ================================
echo "  This is the password you'll use to SSH/Telnet into your camera."
echo -e "  ${RED}IMPORTANT: Do not leave this as the default!${NC}"
prompt_password ROOT_PASSWORD "Camera root password"

# ================================
section "WiFi Credentials"
# ================================
prompt_required WIFI_SSID "WiFi SSID (network name)"

echo ""
echo "  How do you want to store your WiFi password?"
echo "    1) Plaintext (simpler, less secure)"
echo "    2) Hashed PSK via wpa_passphrase (more secure, requires wpa_supplicant tools)"
read -rp "  Choice [1]: " wifi_method
wifi_method="${wifi_method:-1}"

if [ "$wifi_method" = "2" ]; then
    if ! command -v wpa_passphrase &>/dev/null; then
        echo -e "  ${YELLOW}wpa_passphrase not found. Falling back to plaintext.${NC}"
        wifi_method="1"
    fi
fi

if [ "$wifi_method" = "2" ]; then
    prompt_password WIFI_PSK_RAW "WiFi password"
    WIFI_PSK_HASH=$(wpa_passphrase "$WIFI_SSID" "$WIFI_PSK_RAW" | grep -v "#psk" | grep "psk=" | cut -d= -f2)
    WIFI_PSK_LINE="psk=${WIFI_PSK_HASH}"
    echo -e "  ${GREEN}✓ PSK hashed successfully${NC}"
else
    prompt_password WIFI_PSK_RAW "WiFi password"
    WIFI_PSK_LINE="psk=\"${WIFI_PSK_RAW}\""
fi

# ================================
section "Network Configuration (Static IP)"
# ================================
echo "  The Yi camera requires a static IP address."
echo "  Check your router's DHCP lease table or use 'nmap' or 'fing' to find a free IP."
echo ""
prompt_required CAMERA_IP "Camera static IP address (e.g. 192.168.1.121)"
prompt_with_default NETMASK "Netmask" "255.255.255.0"
prompt_required GATEWAY "Gateway / Router IP (e.g. 192.168.1.1)"
prompt_with_default NAMESERVER "DNS server" "$GATEWAY"

# ================================
section "Timezone"
# ================================
echo "  POSIX TZ format. Examples:"
echo "    Europe/London  : GMT0BST,M3.5.0/1,M10.5.0"
echo "    Europe/Paris   : CET-1CEST,M3.5.0,M10.5.0/3"
echo "    US/Eastern     : EST5EDT,M3.2.0,M11.1.0"
echo "    US/Pacific     : PST8PDT,M3.2.0,M11.1.0"
echo "    Asia/Singapore : SGT-8"
echo "    UTC            : UTC0"
prompt_with_default TIMEZONE "Timezone" "UTC0"

# ================================
section "NTP Server"
# ================================
prompt_with_default NTP_SERVER "NTP server" "0.pool.ntp.org"

# ================================
section "LED Colour When Ready"
# ================================
echo "  This sets the LED state after the camera has fully booted."
echo "  Options:"
echo "    -boff -bon  : Blue on      (default)"
echo "    -boff -boff : Blue off"
echo "    -boff -yon  : Yellow on"
echo "    -boff -yoff : All off"
read -rp "  LED setting [-boff -bon]: " LED_WHEN_READY
LED_WHEN_READY="${LED_WHEN_READY:--boff -bon}"

# ================================
echo ""
echo -e "${BOLD}Summary of your settings:${NC}"
echo "  Camera IP    : ${CAMERA_IP}"
echo "  Netmask      : ${NETMASK}"
echo "  Gateway      : ${GATEWAY}"
echo "  DNS          : ${NAMESERVER}"
echo "  WiFi SSID    : ${WIFI_SSID}"
echo "  WiFi PSK     : (set)"
echo "  Root password: (set)"
echo "  Timezone     : ${TIMEZONE}"
echo "  NTP Server   : ${NTP_SERVER}"
echo "  LED ready    : ${LED_WHEN_READY}"
echo ""
read -rp "$(echo -e "${BOLD}Proceed and write output files? [Y/n]: ${NC}")" confirm
confirm="${confirm:-Y}"
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

# ================================
section "Writing Output Files"
# ================================

# Create output directory structure
echo "  Creating output directory: ${OUTPUT_DIR}"
rm -rf "${OUTPUT_DIR}"
mkdir -p "${OUTPUT_DIR}"

# Copy all sd/ contents
cp -r "${TEMPLATE_DIR}/." "${OUTPUT_DIR}/"

# Write yi-hack.cfg
CFG_FILE="${OUTPUT_DIR}/test/yi-hack.cfg"
cat > "${CFG_FILE}" << CFG_EOF
### Yi-Hack Configuration - Generated by setup.sh
### To change settings, edit this file and re-copy to your SD card.

### Root password (for Telnet access)
ROOT_PASSWORD=${ROOT_PASSWORD}

### Network configuration
IP=${CAMERA_IP}
NETMASK=${NETMASK}
GATEWAY=${GATEWAY}
NAMESERVER=${NAMESERVER}

### LED colour after full boot
# Values: -boff -bon (blue on), -boff -boff (off), -boff -yon (yellow on), -boff -yfast (yellow blink)
LED_WHEN_READY=${LED_WHEN_READY}

### Timezone (POSIX TZ format)
# Reference: https://www.gnu.org/software/libc/manual/html_node/TZ-Variable.html
TIMEZONE=${TIMEZONE}

### NTP server
# Full list: https://www.ntppool.org/zone/@
NTP_SERVER=${NTP_SERVER}

### Debug mode - set to 'yes' to enable verbose server logs
# Values: yes|no
DEBUG=no
CFG_EOF

echo -e "  ${GREEN}✓ Written: test/yi-hack.cfg${NC}"

# Write wpa_supplicant.conf
WPA_FILE="${OUTPUT_DIR}/test/wpa_supplicant.conf"
cat > "${WPA_FILE}" << WPA_EOF
# WiFi configuration - Generated by setup.sh
ctrl_interface=/var/run/wpa_supplicant
ap_scan=1
network={
    ssid="${WIFI_SSID}"
    scan_ssid=1
    proto=WPA RSN
    key_mgmt=WPA-PSK
    pairwise=CCMP TKIP
    group=CCMP TKIP
    ${WIFI_PSK_LINE}
}
WPA_EOF

echo -e "  ${GREEN}✓ Written: test/wpa_supplicant.conf${NC}"

# Ensure scripts are executable
chmod +x "${OUTPUT_DIR}/test/equip_test.sh" 2>/dev/null || true
chmod +x "${OUTPUT_DIR}/test/check_motion.sh" 2>/dev/null || true
chmod +x "${OUTPUT_DIR}/test/scripts/"*.sh 2>/dev/null || true

echo -e "  ${GREEN}✓ Set executable permissions on scripts${NC}"

# ================================
echo ""
echo -e "${GREEN}${BOLD}=================================================${NC}"
echo -e "${GREEN}${BOLD}  Done! Files written to: sd_card_output/        ${NC}"
echo -e "${GREEN}${BOLD}=================================================${NC}"
echo ""
echo -e "${BOLD}Next steps:${NC}"
echo "  1. Format a micro SD card as FAT32 (vfat)"
echo "  2. Copy the CONTENTS of sd_card_output/ to the ROOT of your SD card:"
echo ""
echo -e "     ${CYAN}cp -r sd_card_output/. /path/to/your/sdcard/${NC}"
echo ""
echo "     (On Linux: find your SD card with 'lsblk', mount it, then copy)"
echo "     (On macOS: it usually mounts to /Volumes/<name>/)"
echo ""
echo "  3. Insert SD card into camera and power on."
echo "  4. Wait for blue LED — camera is ready at http://${CAMERA_IP}/"
echo ""
echo -e "${YELLOW}Security reminder:${NC}"
echo "  - Telnet is active on port 23 (login: root / your set password)"
echo "  - FTP is unauthenticated on port 21 — keep camera on trusted networks only"
echo "  - RTSP streams are unauthenticated on port 554"
echo ""
