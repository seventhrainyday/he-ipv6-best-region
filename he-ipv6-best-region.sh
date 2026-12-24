#!/usr/bin/env bash
# he-ipv6-best-region.sh
# 一键测出这台机器到 HE TunnelBroker 各节点的延迟，推荐最快的地区。
#
# 用法:
#   bash he-ipv6-best-region.sh          # 测全部节点（每节点 ping 3 次）
#   bash he-ipv6-best-region.sh -n 5     # 每节点 ping 5 次，更准
#   bash he-ipv6-best-region.sh -r Asia  # 只看大洲/地区/节点名里含 Asia 的（可写 Europe、Hong 等）
#   bash he-ipv6-best-region.sh -u       # 先从 tunnelbroker.net 拉最新节点表再测
#   bash he-ipv6-best-region.sh -t 3     # ping 超时 3 秒
#
# 结果里第 1 名就是推荐地区；HE 面板新建 Regular Tunnel 时 Location 选同名地区，
# Server IPv4 地址应与脚本显示的 IP 一致。
set -u

N=3          # ping 次数
T=2          # 每次等待秒数
FILTER=""
UPDATE=0

while getopts ":n:t:r:uh" o; do
  case $o in
    n) N=$OPTARG ;;
    t) T=$OPTARG ;;
    r) FILTER=$OPTARG ;;
    u) UPDATE=1 ;;
    h) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "未知参数，用 -h 看用法"; exit 1 ;;
  esac
done

command -v ping >/dev/null 2>&1 || { echo "没找到 ping 命令"; exit 1; }

# 内嵌节点表（2026-12-25 取自 tunnelbroker.net/status.php）: 大洲|地区|服务器名|IPv4
NODES='North America|Ashburn, VA, US|tserv13.ash1|216.66.22.2
North America|Calgary, AB, CA|tserv1.yyc1|216.218.200.58
North America|Chicago, IL, US|tserv9.chi1|184.105.253.14
North America|Dallas, TX, US|tserv8.dal1|184.105.253.10
North America|Denver, CO, US|tserv1.den1|184.105.250.46
North America|Fremont, CA, US|tserv3.fmt2|72.52.104.74
North America|Fremont, CA, US|tserv29.fmt1|64.62.134.130
North America|Fremont, CA, US|tserv1.fmt1|64.71.128.26
North America|Honolulu, HI, US|tserv1.hnl1|64.71.156.86
North America|Kansas City, MO, US|tserv1.mci3|216.66.77.230
North America|Los Angeles, CA, US|tserv15.lax1|66.220.18.42
North America|Miami, FL, US|tserv12.mia1|209.51.161.58
North America|Miami, FL, US|tserv16.mia1|216.66.70.2
North America|New York, NY|tserv7.nyc6|209.51.163.34
North America|New York, NY, US|tserv4.nyc4|209.51.161.14
North America|Phoenix, AZ, US|tserv1.phx2|66.220.7.82
North America|Seattle, WA, US|tserv14.sea1|216.218.226.238
North America|Toronto, ON, CA|tserv21.tor1|216.66.38.58
North America|Winnipeg, MB, CA|tserv1.ywg1|184.105.255.26
Europe|Amsterdam, NL|tserv11.ams1|216.66.84.46
Europe|Berlin, DE|tserv26.ber1|216.66.86.114
Europe|Budapest, HU|tserv1.bud1|216.66.87.14
Europe|Düsseldorf, DE|tserv18.dus1|216.66.84.54
Europe|Frankfurt, DE|tserv6.fra1|216.66.80.30
Europe|Lisbon, PT|tserv1.lis1|216.66.87.102
Europe|London, UK|tserv5.lon1|216.66.80.26
Europe|London, UK|tserv17.lon1|216.66.84.50
Europe|London, UK|tserv1.lon2|216.66.88.98
Europe|Paris, FR|tserv10.par1|216.66.84.42
Europe|Prague, CZ|tserv27.prg1|216.66.86.122
Europe|Stockholm, SE|tserv24.sto1|216.66.80.90
Europe|Warsaw, PL|tserv28.waw1|216.66.80.162
Europe|Zurich, CH|tserv23.zrh1|216.66.80.98
Asia|Hong Kong, HK|tserv19.hkg1|216.218.221.2
Asia|Hong Kong, HK|tserv20.hkg1|216.218.221.6
Asia|Singapore, SG|tserv25.sin1|216.218.221.42
Asia|Tokyo, JP|tserv22.tyo1|74.82.46.6
Africa|Djibouti City, DJ|tserv1.jib1|216.66.87.98
Africa|Johannesburg, ZA|tserv1.jnb1|216.66.87.134
South America|Bogota, CO|tserv1.bog1|216.66.64.154
Oceania|Sydney, NSW, AU|tserv1.syd1|216.218.142.50
Middle East|Dubai, AE|tserv1.dxb1|216.66.90.30'

if [ "$UPDATE" = 1 ] && command -v python3 >/dev/null 2>&1; then
  new=$(python3 - 2>/dev/null <<'PY'
import urllib.request, re
d = urllib.request.urlopen('https://tunnelbroker.net/status.php', timeout=15).read().decode('utf-8', 'ignore')
parts = re.split(r'<div class="lightbluebg bold">(.*?)</div>', d)
for k in range(1, len(parts), 2):
    region = parts[k].strip()
    body = parts[k + 1]
    for ip, name, loc in re.findall(r'<span title="([\d.]+)"\s*>\s*([^<]+?)\s*</span></td>\s*<td[^>]*>\s*([^<]+?)\s*</td>', body):
        print(f'{region}|{loc}|{name}|{ip}')
PY
)
  if [ -n "$new" ]; then NODES=$new; echo "（已从 tunnelbroker.net 更新节点表）"; fi
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

i=0
while IFS='|' read -r cont loc name ip; do
  [ -z "${ip:-}" ] && continue
  if [ -n "$FILTER" ] && [[ "$cont $loc $name" != *"$FILTER"* ]]; then continue; fi
  i=$((i+1))
  (
    out=$(ping -c "$N" -W "$T" -q "$ip" 2>/dev/null)
    loss=$(printf '%s\n' "$out" | grep -oE '[0-9.]+% packet loss' | head -1 | cut -d% -f1)
    avg=$(printf '%s\n' "$out" | grep -oE '[0-9.]+/[0-9.]+/[0-9.]+' | head -1 | cut -d/ -f2)
    [ -z "$loss" ] && loss=100
    [ -z "$avg" ] && avg=99999
    printf '%s\t%s\t%s\t%s\t%s\n' "$avg" "$loss" "$loc" "$name" "$ip" > "$tmp/$i"
  ) &
done <<< "$NODES"
wait

if [ -z "$(ls -A "$tmp" 2>/dev/null)" ]; then
  echo "没有匹配的节点（检查 -r 关键字）"; exit 1
fi

echo
echo "到 HE TunnelBroker 各节点的延迟（每节点 ping $N 次）："
echo
printf '%-4s %-26s %-16s %11s %7s\n' "排名" "地区" "Server IPv4" "平均延迟" "丢包"
echo "--------------------------------------------------------------------"
sort -t $'\t' -k1,1n "$tmp"/* 2>/dev/null | head -15 | \
  awk -F'\t' '{ if ($1 >= 99999) printf "%-4d %-26s %-16s %11s %7s\n", NR, $3, $5, "超时", $2"%";
                else printf "%-4d %-26s %-16s %8.1f ms %6s%%\n", NR, $3, $5, $1, $2 }'
echo

first=$(sort -t $'\t' -k1,1n "$tmp"/* 2>/dev/null | head -1)
IFS=$'\t' read -r b_avg b_loss b_loc b_name b_ip <<< "$first"
if [ "$b_avg" = 99999 ]; then
  echo "⚠ 所有节点都超时：可能这台机器禁了 ICMP，或出网有问题"
else
  echo "✅ 推荐地区: $b_loc  (节点 $b_name, Server IPv4: $b_ip, 平均 ${b_avg} ms, 丢包 ${b_loss}%)"
  echo "   HE 面板新建 Regular Tunnel 时 Location 选这个地区即可。"
fi
