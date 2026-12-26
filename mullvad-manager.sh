#!/usr/bin/env bash
# Mullvad Manager - Mullvad -> PasarGuard (Xray) WireGuard outbound generator
# Usage: mullvad-manager

export LC_ALL=C
API="https://api.mullvad.net/www/relays/all/"
CRED="$HOME/.mullvad-manager.cred"
PORT=51820
COUNT=4      # tedad ping baraye har server
BATCH=30     # tedad ping hamzaman

R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'
die() { echo "${R}Error: $*${N}" >&2; exit 1; }
ask() { read -r -p "$1" "$2" || die "input baste shod."; }

for cmd in curl jq ping awk sort; do
    command -v "$cmd" >/dev/null || die "$cmd nasb nist. -> apt install -y curl jq iputils-ping"
done

TMP=$(mktemp -d) || die "mktemp failed"
NS="mm$$"; WGIF="wgmm$$"
NSDIR="/etc/netns/$NS"
ns_down() {
    ip netns del "$NS" 2>/dev/null
    ip link del "$WGIF" 2>/dev/null
    rm -rf "$NSDIR"
}
trap 'ns_down; rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

# tunnel movaghat dar namespace joda (route server dast nemikhore)
ns_up() {  # $1=ip $2=publicKey
    local a4="${ADDR%%,*}"
    a4="${a4%/*}/32"
    ns_down
    ip netns add "$NS" &&
    ip link add "$WGIF" type wireguard &&
    wg set "$WGIF" private-key <(printf '%s\n' "$KEY") peer "$2" endpoint "$1:$PORT" allowed-ips 0.0.0.0/0 &&
    ip link set "$WGIF" netns "$NS" &&
    ip -n "$NS" addr add "$a4" dev "$WGIF" &&
    ip -n "$NS" link set lo up &&
    ip -n "$NS" link set "$WGIF" mtu 1380 up &&
    ip -n "$NS" route add default dev "$WGIF" &&
    mkdir -p "$NSDIR" &&
    echo "nameserver 10.64.0.1" > "$NSDIR/resolv.conf"
}

speed_test() {  # 5 server behtarin az nazar ping
    [ "$(id -u)" -eq 0 ] || { echo "${R}Test sorat root mikhad.${N}"; return 1; }
    command -v wg >/dev/null && command -v ip >/dev/null ||
        { echo "${R}apt install -y wireguard-tools iproute2${N}"; return 1; }
    local n=0 loss avg city host ip pub out code speed delay mbps
    : > "$TMP/speed.tsv"
    echo "${Y}Test sorat (ta 5 server, hodud 1 daghighe)...${N}"
    while IFS=$'\t' read -r loss avg city host ip pub; do
        n=$((n+1)); mbps=0; delay="-"
        printf '  %s ... ' "$host"
        if ns_up "$ip" "$pub" 2>"$TMP/ns.err"; then
            out=$(ip netns exec "$NS" curl -4 -s -o /dev/null --connect-timeout 4 --max-time 8 \
                  -w '%{http_code} %{speed_download} %{time_connect} %{time_namelookup}' \
                  "https://speed.cloudflare.com/__down?bytes=10000000" </dev/null)
            read -r code speed delay <<< "$(echo "$out" | awk '{printf "%s %.1f %.0f", $1, $2*8/1000000, ($3-$4)*1000}')"
            if [ "$code" = 200 ]; then mbps=$speed; else delay="-"; fi
        else
            echo; echo "${R}Sakht tunnel nashod: $(head -n1 "$TMP/ns.err")${N}"
            ns_down; return 1
        fi
        ns_down
        [ "$mbps" = 0 ] && echo "FAIL" || echo "$mbps Mbps"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$mbps" "$delay" "$loss" "$avg" "$city" "$host" "$ip" "$pub" >> "$TMP/speed.tsv"
    done < <(head -n 5 "$TMP/result.tsv")

    awk -F'\t' '$1>0 {ok=1} END {exit !ok}' "$TMP/speed.tsv" ||
        { echo "${R}Hich test sorati javab nadad. Key/Address ro check kon.${N}"; return 1; }
    sort -t$'\t' -k1,1nr -k4,4n "$TMP/speed.tsv" > "$TMP/sorted.tsv"
    cut -f3- "$TMP/sorted.tsv" > "$TMP/result.tsv"
    total=$(wc -l < "$TMP/result.tsv")
    echo; printf "${G}%3s  %-11s %-9s %-9s %-6s %s${N}\n" "#" "SPEED(Mbps)" "DELAY(ms)" "PING(ms)" "LOSS" "SERVER"
    awk -F'\t' '{printf "%3d  %-11s %-9s %-9s %-6s %s\n", NR, $1, $2, $4, $3"%", $6}' "$TMP/sorted.tsv"
}

# ---------- 1) Account info ----------
KEY=""; ADDR=""
if [ -f "$CRED" ]; then
    ask "Etelaat ghabli zakhire shode. Estefade konam? [Y/n]: " use
    if [[ ! "$use" =~ ^[Nn] ]]; then
        { read -r KEY; read -r ADDR; } < "$CRED"
    fi
fi

if [ -z "$KEY" ] || [ -z "$ADDR" ]; then
    echo "${C}--- Etelaat WireGuard Mullvad ---${N}"
    while :; do
        ask "Secret Key (PrivateKey): " KEY
        KEY="${KEY//[[:space:]]/}"
        [[ "$KEY" =~ ^[A-Za-z0-9+/]{43}=$ ]] && break
        echo "${R}Key dorost nist (bayad 44 character bashe).${N}"
    done
    echo "Address ro az khat 'Address =' dar config Mullvad copy kon (IPv4,IPv6)."
    while :; do
        ask "Address: " ADDR
        ADDR="${ADDR//[[:space:]]/}"
        [[ "$ADDR" =~ ^10\.[0-9]+\.[0-9]+\.[0-9]+(/32)?(,[0-9A-Fa-f:]+(/128)?)?$ ]] && break
        echo "${R}Mesal: 10.69.24.12/32,fc00:bbbb:bbbb:bb01::6:180b/128${N}"
    done
    (umask 077; printf '%s\n%s\n' "$KEY" "$ADDR" > "$CRED")
fi

# ---------- 2) Server list ----------
echo "${Y}Gereftan list server ha...${N}"
curl -fsS --max-time 30 "$API" -o "$TMP/all.json" || die "API Mullvad javab nadad."
jq -r '.[] | select(.type=="wireguard" and .active==true and .pubkey!=null)
       | [.country_code, .country_name, .city_name, .hostname, .ipv4_addr_in, .pubkey] | @tsv' \
    "$TMP/all.json" > "$TMP/relays.tsv" || die "Javab API ghabel khandan nist."
[ -s "$TMP/relays.tsv" ] || die "Hich serveri peyda nashod."

awk -F'\t' '{n[$1]++; name[$1]=$2} END {for (c in n) printf "%s\t%s\t%d\n", name[c], c, n[c]}' \
    "$TMP/relays.tsv" | sort > "$TMP/countries.tsv"

ping_one() {  # $1=index, baghie = city host ip pubkey
    local i=$1 city=$2 host=$3 ip=$4 pub=$5 out loss avg
    out=$(ping -n -c "$COUNT" -i 0.3 -W 2 "$ip" 2>/dev/null)
    loss=$(echo "$out" | grep -oE '[0-9.]+% packet loss' | cut -d% -f1)
    avg=$(echo "$out" | awk -F'/' '/^(rtt|round-trip)/ {print $5}')
    [ -n "$avg" ] && printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$loss" "$avg" "$city" "$host" "$ip" "$pub" > "$TMP/ping.$i"
}

while :; do
    # ---------- 3) Location ----------
    echo; echo "${C}Kodom location mikhay?${N}"
    awk -F'\t' '{printf "%3d) %-22s [%s] %3d server\n", NR, $1, $2, $3}' "$TMP/countries.tsv"
    ask "Shomare ya code keshvar (mesal: tr) | q = khoroj: " loc
    loc="${loc,,}"
    [ "$loc" = q ] && exit 0
    if [[ "$loc" =~ ^[0-9]+$ ]]; then
        CC=$(awk -F'\t' -v n="$((10#$loc))" 'NR==n {print $2}' "$TMP/countries.tsv")
    else
        CC=$(awk -F'\t' -v c="$loc" '$2==c {print $2}' "$TMP/countries.tsv")
    fi
    [ -n "$CC" ] || { echo "${R}Entekhab eshtebah.${N}"; continue; }

    # ---------- 4) Ping ----------
    echo "${Y}Dar hal ping gereftan...${N}"
    rm -f "$TMP"/ping.*
    i=0
    while IFS=$'\t' read -r code _ city host ip pub; do
        [ "$code" = "$CC" ] || continue
        i=$((i+1))
        ping_one "$i" "$city" "$host" "$ip" "$pub" &
        (( i % BATCH == 0 )) && wait
    done < "$TMP/relays.tsv"
    wait

    cat "$TMP"/ping.* 2>/dev/null | sort -t$'\t' -k1,1n -k2,2n > "$TMP/result.tsv"
    [ -s "$TMP/result.tsv" ] || { echo "${R}Hich serveri javab nadad (shayad ICMP baste ast).${N}"; continue; }

    echo; printf "${G}%3s  %-9s %-6s %-16s %s${N}\n" "#" "PING(ms)" "LOSS" "CITY" "SERVER"
    awk -F'\t' '{printf "%3d  %-9s %-6s %-16s %s\n", NR, $2, $1"%", $3, $4}' "$TMP/result.tsv"
    total=$(wc -l < "$TMP/result.tsv")
    echo "Javab dadan: $total az $i server"

    # ---------- 5) Select + output ----------
    while :; do
        ask "Shomare server [1 = behtarin] | t = test sorat | b = location digar | q = khoroj: " pick
        pick="${pick:-1}"
        [ "$pick" = q ] && exit 0
        [ "$pick" = b ] && break
        [ "$pick" = t ] && { speed_test; continue; }
        [[ "$pick" =~ ^[0-9]+$ ]] && (( 10#$pick >= 1 && 10#$pick <= total )) && break
        echo "${R}Entekhab eshtebah.${N}"
    done
    [ "$pick" = b ] && continue

    IFS=$'\t' read -r _ _ _ host ip pub < <(sed -n "$((10#$pick))p" "$TMP/result.tsv")
    ask "Tag outbound [${CC^^}1]: " TAG
    TAG="${TAG:-${CC^^}1}"

    echo; echo "${G}Server: $host${N}"
    echo "${C}===== In ro dar outbounds panel PasarGuard paste kon =====${N}"
    printf '\n\n'
    KEY="$KEY" jq -n --arg tag "$TAG" --arg ep "$ip:$PORT" --arg pub "$pub" --arg addr "$ADDR" '
    {
      protocol: "wireguard",
      tag: $tag,
      settings: {
        mtu: 1420,
        peers: [ { endpoint: $ep, publicKey: $pub, allowedIPs: ["0.0.0.0/0", "::0/0"] } ],
        address: ($addr | split(",") | map(
            if test("/") then . elif test(":") then . + "/128" else . + "/32" end)),
        reserved: [0, 0, 0],
        secretKey: env.KEY,
        noKernelTun: true
      }
    }'
    printf '\n\n'
    exit 0
done
