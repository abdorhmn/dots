#!/usr/bin/env bash

# -------------------------------
# Pure Bash urlencode function
# -------------------------------
urlencode() {
    local str="$1"
    local length=${#str}
    local i c hex
    local encoded=""

    for (( i=0; i<length; i++ )); do
        c=${str:i:1}
        case "$c" in
            [a-zA-Z0-9.~_-])
                encoded+="$c"
                ;;
            *)
                printf -v hex '%%%02X' "'$c"
                encoded+="$hex"
                ;;
        esac
    done
    echo "$encoded"
}

# -------------------------------
# Get current date
# -------------------------------
today=$(date +"%d-%m-%Y")
now_epoch=$(date +"%s")

# -------------------------------
# Get location from ipinfo
# -------------------------------
location=$(curl -s https://ipinfo.io/json)

city=$(jq -r '.city' <<< "$location")
region=$(jq -r '.region' <<< "$location")
country=$(jq -r '.country' <<< "$location")

# URL-encode variables
city_enc=$(urlencode "$city")
region_enc=$(urlencode "$region")
country_enc=$(urlencode "$country")

# -------------------------------
# Get prayer times from Aladhan API
# -------------------------------
api_url="https://api.aladhan.com/v1/timingsByCity/$today?city=$city_enc&country=$country_enc&state=$region_enc&method=2&shafaq=general"

response=$(curl -s -G "$api_url" -H 'accept: application/json')

# Extract prayer times using jq -r (raw strings)
read fajr shurooq dhuhr asr maghrib isha < <(
    echo "$response" | jq -r '.data.timings | [.Fajr, .Sunrise, .Dhuhr, .Asr, .Maghrib, .Isha] | @tsv'
)

# Convert all prayer times to epoch
fajr_epoch=$(date -d "$fajr" +"%s")
shurooq_epoch=$(date -d "$shurooq" +"%s")
dhuhr_epoch=$(date -d "$dhuhr" +"%s")
asr_epoch=$(date -d "$asr" +"%s")
maghrib_epoch=$(date -d "$maghrib" +"%s")
isha_epoch=$(date -d "$isha" +"%s")

# -------------------------------
# Determine next prayer
# -------------------------------
declare -A prayers
prayers=(
    ["Fajr"]=$fajr_epoch
    ["Shurooq"]=$shurooq_epoch
    ["Dhuhr"]=$dhuhr_epoch
    ["Asr"]=$asr_epoch
    ["Maghrib"]=$maghrib_epoch
    ["Isha"]=$isha_epoch
)

next_prayer=""
next_time=0

for prayer in Fajr Shurooq Dhuhr Asr Maghrib Isha; do
    epoch=${prayers[$prayer]}
    if [ "$epoch" -gt "$now_epoch" ]; then
        next_prayer=$prayer
        next_time=$epoch
        break
    fi
done

# If all prayers passed, show tomorrow's Fajr (fallback)
if [ -z "$next_prayer" ]; then
    next_prayer="Fajr"
    next_time=$fajr_epoch
fi

# Convert next time to human-readable
next_time_human=$(date -d "@$next_time" +"%I:%M %p")

echo "$next_prayer at $next_time_human"
