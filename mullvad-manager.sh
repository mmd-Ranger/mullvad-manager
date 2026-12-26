#!/usr/bin/env bash
# Mullvad Manager - WireGuard Mullvad baraye outbound PasarGuard (Xray)
# Usage: mullvad-manager   (rooye server node, ba root)

export LC_ALL=C
API="https://api.mullvad.net/www/relays/all/"
CRED="$HOME/.mullvad-manager.cred"
WGDIR="${WGDIR:-/etc/wireguard}"
PORT=51820
COUNT=4      # tedad ping baraye har server
BATCH=30     # tedad ping hamzaman

R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'
die() { echo "${R}Error: $*${N}" >&2; exit 1; }
ask() { read -r -p "$1" "$2" || die "input baste shod."; }

[ "$(id -u)" -eq 0 ] || die "ba root ejra kon (sudo -i)."
for cmd in curl jq ping awk sort wg wg-quick ip systemctl; do
    command -v "$cmd" >/dev/null || die "$cmd nasb nist. -> apt install -y curl jq iputils-ping wireguard-tools iproute2"
done
mkdir -p "$WGDIR"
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
    ip -n "$NS" link set "$WGIF" mtu 1280 up &&
    ip -n "$NS" route add default dev "$WGIF" &&
    mkdir -p "$NSDIR" &&
    echo "nameserver 10.64.0.1" > "$NSDIR/resolv.conf"
}

CF="https://speed.cloudflare.com"
STREAMS=4   # tedad download hamzaman

nsc() { ip netns exec "$NS" curl -4 -s -o /dev/null --connect-timeout 4 "$@" </dev/null; }

measure() {  # $1=byte har stream ; khorooji: down up delay jitter ok
    local k out down up
    : > "$TMP/lat"
    for k in 1 2 3 4 5; do   # delay + jitter + paydari
        out=$(nsc --max-time 4 -w '%{http_code} %{time_connect} %{time_namelookup}' "$CF/__down?bytes=0")
        echo "$out" | awk '$1==200 {printf "%.1f\n", ($2-$3)*1000}' >> "$TMP/lat"
    done
    rm -f "$TMP"/dl.*
    for ((k=1; k<=STREAMS; k++)); do
        nsc --max-time 7 -w '%{http_code} %{speed_download}\n' "$CF/__down?bytes=$1" > "$TMP/dl.$k" &
    done
    wait
    down=$(cat "$TMP"/dl.* | awk '$1==200 {s+=$2} END {printf "%.1f", s*8/1000000}')
    up=$(head -c 4000000 /dev/zero | ip netns exec "$NS" curl -4 -s -o /dev/null --connect-timeout 4 --max-time 6 \
         -H 'Content-Type: application/octet-stream' --data-binary @- \
         -w '%{http_code} %{speed_upload}' "$CF/__up" |
         awk '{printf "%.1f", ($1==200 || $1=="000") ? $2*8/1000000 : 0}')
    awk -v d="$down" -v u="${up:-0}" '
        {if (NR>1) j += ($1>p ? $1-p : p-$1); p=$1; t+=$1}
        END {printf "%s %s %.0f %.0f %d\n", d, u, (NR ? t/NR : 0), (NR>1 ? j/(NR-1) : 0), NR}' "$TMP/lat"
}

test_one() {  # $1=ip $2=pub $3=bytes ; khorooji: score down up delay jitter ok
    ns_up "$1" "$2" 2>"$TMP/ns.err" || { ns_down; return 1; }
    local m
    m=$(measure "$3")
    ns_down
    echo "$m" | awk '{score = (0.7*$1 + 0.3*$2) * ($5/5)^2 / (1 + $4/100)
                      printf "%.1f %s %s %s %s %s\n", score, $1, $2, $3, $4, $5}'
}

speed_test() {
    [ "$(id -u)" -eq 0 ] || { echo "${R}Test sorat root mikhad.${N}"; return 1; }
    command -v wg >/dev/null && command -v ip >/dev/null ||
        { echo "${R}apt install -y wireguard-tools iproute2${N}"; return 1; }
    local loss avg city host ip pub res score down up delay jit ok old
    : > "$TMP/speed.tsv"
    echo "${Y}Marhale 1: test 8 server (hodud 2-3 daghighe ba marhale 2)...${N}"
    while IFS=$'\t' read -r loss avg city host ip pub; do
        printf '  %s ... ' "$host"
        res=$(test_one "$ip" "$pub" 5000000) ||
            { echo; echo "${R}Sakht tunnel nashod: $(head -n1 "$TMP/ns.err")${N}"; return 1; }
        read -r score down up delay jit ok <<< "$res"
        echo "down $down / up $up Mbps"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$score" "$down" "$up" "$delay" "$jit" "$ok" "$loss" "$avg" "$city" "$host" "$ip" "$pub" >> "$TMP/speed.tsv"
    done < <(head -n 8 "$TMP/result.tsv")

    awk -F'\t' '$1>0 {f=1} END {exit !f}' "$TMP/speed.tsv" ||
        { echo "${R}Hich test javab nadad. Key/Address ro check kon.${N}"; return 1; }
    sort -t$'\t' -k1,1nr "$TMP/speed.tsv" > "$TMP/sorted.tsv"

    echo "${Y}Marhale 2: test dobare 3 server behtar...${N}"
    head -n 3 "$TMP/sorted.tsv" > "$TMP/final.tsv"
    : > "$TMP/speed.tsv"
    while IFS=$'\t' read -r old down up delay jit ok loss avg city host ip pub; do
        printf '  %s ... ' "$host"
        res=$(test_one "$ip" "$pub" 10000000) || res="0 0 0 0 0 0"
        # miangin do marhale
        res=$(echo "$old $down $up $delay $jit $ok $res" | awk '{
            d = ($4 && $10) ? ($4+$10)/2 : $4+$10
            printf "%.1f %.1f %.1f %.0f %.0f %d", ($1+$7)/2, ($2+$8)/2, ($3+$9)/2, d, ($5+$11)/2, ($6<$12?$6:$12)}')
        read -r score down up delay jit ok <<< "$res"
        echo "miangin down $down / up $up Mbps"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$score" "$down" "$up" "$delay" "$jit" "$ok" "$loss" "$avg" "$city" "$host" "$ip" "$pub" >> "$TMP/speed.tsv"
    done < "$TMP/final.tsv"
    { cat "$TMP/speed.tsv"; tail -n +4 "$TMP/sorted.tsv"; } | sort -t$'\t' -k1,1nr > "$TMP/all.tsv"

    cut -f7- "$TMP/all.tsv" > "$TMP/result.tsv"
    total=$(wc -l < "$TMP/result.tsv")
    echo; printf "${G}%3s %-6s %-6s %-6s %-5s %-4s %s${N}\n" "#" "DOWN" "UP" "DELAY" "JIT" "OK" "SERVER"
    awk -F'\t' '{printf "%3d %-6s %-6s %-6s %-5s %-4s %s\n", NR, $2, $3, $4, $5, $6"/5", $10}' "$TMP/all.tsv"
    echo "DOWN/UP = Mbps | DELAY/JIT = ms (kamtar behtar) | OK = paydari"
    echo "${G}#1 = behtarin emtiaz (sorat + paydari)${N}"
}

# ---------- key ----------
read_new_key() {
    while :; do
        ask "Secret Key (PrivateKey): " KEY
        KEY="${KEY//[[:space:]]/}"
        [[ "$KEY" =~ ^[A-Za-z0-9+/]{43}=$ ]] && break
        echo "${R}Key dorost nist (bayad 44 character bashe).${N}"
    done
    while :; do
        ask "Address (10.x.x.x): " ADDR
        ADDR="${ADDR//[[:space:]]/}"; ADDR="${ADDR%%,*}"; ADDR="${ADDR%/32}"
        [[ "$ADDR" =~ ^10\.[0-9]+\.[0-9]+\.[0-9]+$ ]] && break
        echo "${R}Mesal: 10.64.199.109${N}"
    done
    (umask 077; printf '%s\n%s\n' "$KEY" "$ADDR" > "$CRED")
}

get_key() {
    KEY=""; ADDR=""
    if [ -f "$CRED" ]; then
        { read -r KEY; read -r ADDR; } < "$CRED"
        ADDR="${ADDR%%,*}"; ADDR="${ADDR%/32}"
        ask "Key zakhire shode (Address $ADDR). Estefade konam? [Y/n]: " use
        [[ "$use" =~ ^[Nn] ]] && KEY=""
    fi
    [ -n "$KEY" ] && [ -n "$ADDR" ] || read_new_key
}

# ---------- connections ----------
conf_of() { echo "$WGDIR/$1.conf"; }
field() { sed -n "s/^\(#OFF \)\{0,1\}$2 *= *//p" "$(conf_of "$1")" | head -n1; }
tag_of() {
    local t; t=$(sed -n 's/^# mullvad-manager tag=\([^ ]*\).*/\1/p' "$(conf_of "$1")")
    [ -n "$t" ] || { t="${1#wg-}"; t="${t^^}"; }
    echo "$t"
}
host_of() {
    local h; h=$(sed -n 's/^# mullvad-manager .*host=\([^ ]*\).*/\1/p' "$(conf_of "$1")")
    [ -n "$h" ] || h=$(field "$1" Endpoint)
    echo "$h"
}
list_ifaces() {
    local f
    for f in "$WGDIR"/wg-*.conf; do
        [ -e "$f" ] || continue
        grep -qE '^# mullvad-manager|^PostUp = ip rule add oif %i table' "$f" && basename "$f" .conf
    done
}
state_of() {
    grep -q '^#OFF ' "$(conf_of "$1")" && { echo "GHAT"; return; }
    systemctl is-active --quiet "wg-quick@$1" && echo "VASL" || echo "KHAMOOSH"
}

show_status() {
    local ifc hs now n=0
    now=$(date +%s)
    printf "${G}%3s %-8s %-9s %-18s %s${N}\n" "#" "TAG" "VAZIAT" "SERVER" "HANDSHAKE"
    for ifc in $(list_ifaces); do
        n=$((n+1))
        hs=$(wg show "$ifc" latest-handshakes 2>/dev/null | awk '{print $2; exit}')
        if [ -n "$hs" ] && [ "$hs" -gt 0 ] 2>/dev/null; then hs="$((now-hs))s pish"; else hs="-"; fi
        printf '%3d %-8s %-9s %-18s %s\n' "$n" "$(tag_of "$ifc")" "$(state_of "$ifc")" "$(host_of "$ifc")" "$hs"
    done
    [ "$n" -gt 0 ] || echo "Hanooz etesali nasakhti."
}

pick_iface() {  # natije: IFC
    local all num
    mapfile -t all < <(list_ifaces)
    show_status
    [ "${#all[@]}" -gt 0 ] || return 1
    ask "Shomare etesal (Enter = bargasht): " num
    [[ "$num" =~ ^[0-9]+$ ]] && (( 10#$num >= 1 && 10#$num <= ${#all[@]} )) || return 1
    IFC="${all[$((10#$num-1))]}"
}

free_table() {
    local t=100
    while grep -qsE "^Table *= *$t\$" "$WGDIR"/*.conf; do t=$((t+1)); done
    echo "$t"
}

write_conf() {  # $1=iface $2=tag $3=table  (KEY ADDR SEL_*)
    (umask 077; cat > "$(conf_of "$1")" << CONF
# mullvad-manager tag=$2 host=$SEL_HOST
[Interface]
PrivateKey = $KEY
Address = $ADDR/32
MTU = 1280
Table = $3
PostUp = ip rule add oif %i table $3
PostUp = ip route replace default dev %i table $3
PostDown = ip rule del oif %i table $3

[Peer]
PublicKey = $SEL_PUB
Endpoint = $SEL_IP:$PORT
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
CONF
    )
}

# hot: interface pak nemishe, pas trafik az IP server birun nemire
sync_conf() { wg syncconf "$1" <(wg-quick strip "$1"); }

start_iface() {
    systemctl enable "wg-quick@$1" >/dev/null 2>&1
    systemctl restart "wg-quick@$1" && return 0
    echo "${R}Service bala nayoomad:${N}"
    journalctl -u "wg-quick@$1" -n 8 --no-pager 2>/dev/null
    return 1
}

check_conn() {
    echo "${Y}Check etesal...${N}"
    sleep 2
    curl -sS --max-time 10 --interface "$1" https://am.i.mullvad.net/connected ||
        echo "${R}Javab nayoomad. Key/Address ro check kon.${N}"
}

print_json() {  # $1=iface $2=tag
    echo "${C}===== In ro dar outbounds panel PasarGuard paste kon =====${N}"
    printf '\n\n'
    jq -n --arg tag "$2" --arg ifc "$1" \
      '{protocol:"freedom", tag:$tag, settings:{}, streamSettings:{sockopt:{domainStrategy:"UseIPv4", interface:$ifc}}}'
    printf '\n\n'
}

# ---------- server ----------
fetch_relays() {
    echo "${Y}Gereftan list server ha...${N}"
    curl -fsS --max-time 30 "$API" -o "$TMP/all.json" || { echo "${R}API Mullvad javab nadad.${N}"; return 1; }
    jq -r '.[] | select(.type=="wireguard" and .active==true and .pubkey!=null)
           | [.country_code, .country_name, .city_name, .hostname, .ipv4_addr_in, .pubkey] | @tsv' \
        "$TMP/all.json" > "$TMP/relays.tsv"
    [ -s "$TMP/relays.tsv" ] || { echo "${R}Hich serveri peyda nashod.${N}"; return 1; }
    awk -F'\t' '{n[$1]++; name[$1]=$2} END {for (c in n) printf "%s\t%s\t%d\n", name[c], c, n[c]}' \
        "$TMP/relays.tsv" | sort > "$TMP/countries.tsv"
}

ping_one() {  # $1=index, baghie = city host ip pubkey
    local i=$1 city=$2 host=$3 ip=$4 pub=$5 out loss avg
    out=$(ping -n -c "$COUNT" -i 0.3 -W 2 "$ip" 2>/dev/null)
    loss=$(echo "$out" | grep -oE '[0-9.]+% packet loss' | cut -d% -f1)
    avg=$(echo "$out" | awk -F'/' '/^(rtt|round-trip)/ {print $5}')
    [ -n "$avg" ] && printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$loss" "$avg" "$city" "$host" "$ip" "$pub" > "$TMP/ping.$i"
}

warn_key_in_use() {
    local ifc
    for ifc in $(list_ifaces); do
        [ "$(field "$ifc" PrivateKey)" = "$KEY" ] && [ "$(state_of "$ifc")" = VASL ] || continue
        echo "${Y}Hoshdar: in key alan dar $(tag_of "$ifc") roshane. Test momkene lahze-i ghatesh kone.${N}"
        ask "Edame bedam? [y/N]: " yn
        [[ "$yn" =~ ^[Yy] ]]; return
    done
}

choose_server() {  # natije: SEL_HOST SEL_IP SEL_PUB SEL_CC
    local loc CC i code _c city host ip pub total pick
    fetch_relays || return 1
    while :; do
        echo; echo "${C}Kodom location mikhay?${N}"
        awk -F'\t' '{printf "%3d) %-22s [%s] %3d server\n", NR, $1, $2, $3}' "$TMP/countries.tsv"
        ask "Shomare ya code keshvar (mesal: gb) | q = bargasht: " loc
        loc="${loc,,}"
        [ "$loc" = q ] && return 1
        if [[ "$loc" =~ ^[0-9]+$ ]]; then
            CC=$(awk -F'\t' -v n="$((10#$loc))" 'NR==n {print $2}' "$TMP/countries.tsv")
        else
            CC=$(awk -F'\t' -v c="$loc" '$2==c {print $2}' "$TMP/countries.tsv")
        fi
        [ -n "$CC" ] || { echo "${R}Entekhab eshtebah.${N}"; continue; }

        echo "${Y}Dar hal ping gereftan...${N}"
        rm -f "$TMP"/ping.*
        i=0
        while IFS=$'\t' read -r code _c city host ip pub; do
            [ "$code" = "$CC" ] || continue
            i=$((i+1))
            ping_one "$i" "$city" "$host" "$ip" "$pub" &
            (( i % BATCH == 0 )) && wait
        done < "$TMP/relays.tsv"
        wait
        cat "$TMP"/ping.* 2>/dev/null | sort -t$'\t' -k1,1n -k2,2n > "$TMP/result.tsv"
        [ -s "$TMP/result.tsv" ] || { echo "${R}Hich serveri javab nadad.${N}"; continue; }

        echo; printf "${G}%3s  %-9s %-6s %-16s %s${N}\n" "#" "PING(ms)" "LOSS" "CITY" "SERVER"
        awk -F'\t' '{printf "%3d  %-9s %-6s %-16s %s\n", NR, $2, $1"%", $3, $4}' "$TMP/result.tsv"
        total=$(wc -l < "$TMP/result.tsv")

        while :; do
            ask "Shomare server [1 = behtarin] | t = test sorat | b = location digar | q = bargasht: " pick
            pick="${pick:-1}"
            [ "$pick" = q ] && return 1
            [ "$pick" = b ] && break
            [ "$pick" = t ] && { warn_key_in_use && speed_test; continue; }
            [[ "$pick" =~ ^[0-9]+$ ]] && (( 10#$pick >= 1 && 10#$pick <= total )) && break
            echo "${R}Entekhab eshtebah.${N}"
        done
        [ "$pick" = b ] && continue
        IFS=$'\t' read -r _ _ _ SEL_HOST SEL_IP SEL_PUB < <(sed -n "$((10#$pick))p" "$TMP/result.tsv")
        SEL_CC="$CC"
        return 0
    done
}

# ---------- actions ----------
change_location() {  # $1=iface
    local ifc=$1 tag table hot=0 off=0
    tag=$(tag_of "$ifc"); table=$(field "$ifc" Table)
    KEY=$(field "$ifc" PrivateKey); ADDR=$(field "$ifc" Address); ADDR="${ADDR%%,*}"; ADDR="${ADDR%/32}"
    choose_server || return
    [[ "$table" =~ ^[0-9]+$ ]] || table=$(free_table)
    # file haye dasti ghadimi bayad kamel restart beshan
    grep -q '^# mullvad-manager' "$(conf_of "$ifc")" && ip link show "$ifc" >/dev/null 2>&1 && hot=1
    if [ "$hot" = 1 ]; then
        write_conf "$ifc" "$tag" "$table"
        sync_conf "$ifc" && ip route replace default dev "$ifc" table "$table" || return
        systemctl enable "wg-quick@$ifc" >/dev/null 2>&1
    else
        systemctl stop "wg-quick@$ifc" 2>/dev/null
        write_conf "$ifc" "$tag" "$table"
        start_iface "$ifc" || return
    fi
    echo "${G}$tag -> $SEL_HOST${N}"
    check_conn "$ifc"
    echo; echo "Outbound panel hamoon ghabliye, lazem nist avaz koni."
}

new_conn() {
    local tag ifc other
    ask "Esm (tag) outbound, mesal GB1: " tag
    [[ "$tag" =~ ^[A-Za-z0-9_-]{1,12}$ ]] || { echo "${R}Faghat horoof/adad, hadaksar 12.${N}"; return; }
    ifc="wg-${tag,,}"
    if [ -f "$(conf_of "$ifc")" ]; then
        list_ifaces | grep -qx "$ifc" || { echo "${R}$(conf_of "$ifc") male in barname nist.${N}"; return; }
        echo "${Y}$tag az ghabl hast, faghat server esh avaz mishe.${N}"
        change_location "$ifc"; print_json "$ifc" "$(tag_of "$ifc")"; return
    fi
    get_key
    for other in $(list_ifaces); do
        [ "$(field "$other" PrivateKey)" = "$KEY" ] || continue
        echo "${Y}Hoshdar: in key dar $(tag_of "$other") ham estefade shode. Key joda behtare.${N}"
        ask "Ba hamin key edame bedam? [y/N]: " yn
        [[ "$yn" =~ ^[Yy] ]] || read_new_key
        break
    done
    choose_server || return
    write_conf "$ifc" "$tag" "$(free_table)"
    if ! start_iface "$ifc"; then
        systemctl disable "wg-quick@$ifc" >/dev/null 2>&1; rm -f "$(conf_of "$ifc")"; return
    fi
    check_conn "$ifc"
    echo; echo "${G}Server: $SEL_HOST | Interface: $ifc${N}"
    print_json "$ifc" "$tag"
}

toggle_conn() {
    pick_iface || return
    local conf; conf=$(conf_of "$IFC")
    if grep -q '^#OFF ' "$conf"; then
        sed -i 's/^#OFF //' "$conf"
        if ip link show "$IFC" >/dev/null 2>&1; then sync_conf "$IFC"; else start_iface "$IFC"; fi
        echo "${G}$(tag_of "$IFC") vasl shod.${N}"
        check_conn "$IFC"
    else
        # peer hazf mishe vali interface mimoone: internet in outbound ghat, bedoone leak
        sed -i '/^\[Peer\]/,$ s/^/#OFF /' "$conf"
        if ip link show "$IFC" >/dev/null 2>&1; then sync_conf "$IFC"; else start_iface "$IFC"; fi
        echo "${Y}$(tag_of "$IFC") ghat shod. Karbaran in outbound internet nadaran ta dobare vasl koni.${N}"
    fi
}

delete_conn() {
    pick_iface || return
    echo "${R}Aval outbound $(tag_of "$IFC") ro az panel pak kon, vagarna trafik momkene ba IP khod server bere.${N}"
    ask "Pak konam? [y/N]: " yn
    [[ "$yn" =~ ^[Yy] ]] || return
    systemctl disable --now "wg-quick@$IFC" >/dev/null 2>&1
    rm -f "$(conf_of "$IFC")"
    echo "${G}Pak shod.${N}"
}

# ---------- menu ----------
while :; do
    echo; echo "${C}===== Mullvad Manager =====${N}"
    echo "1) Etesal jadid"
    echo "2) Taghir location"
    echo "3) Ghat / Vasl"
    echo "4) Hazf"
    echo "5) Vaziat etesal ha"
    echo "0) Khoroj"
    ask "Entekhab: " m
    case "$m" in
        1) new_conn ;;
        2) pick_iface && change_location "$IFC" ;;
        3) toggle_conn ;;
        4) delete_conn ;;
        5) show_status
           for i in $(list_ifaces); do print_json "$i" "$(tag_of "$i")"; done ;;
        0) exit 0 ;;
        *) echo "${R}Entekhab eshtebah.${N}" ;;
    esac
done
