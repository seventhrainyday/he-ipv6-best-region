# he-ipv6-best-region

一键测出本机到 [HE TunnelBroker](https://tunnelbroker.net/) 各个节点的延迟，并推荐最快的地区。

## 一键运行

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/seventhrainyday/he-ipv6-best-region/main/he-ipv6-best-region.sh)
```

没有 `curl` 可以用 `wget`：

```bash
bash <(wget -qO- https://raw.githubusercontent.com/seventhrainyday/he-ipv6-best-region/main/he-ipv6-best-region.sh)
```

带参数运行（例如每节点 ping 5 次）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/seventhrainyday/he-ipv6-best-region/main/he-ipv6-best-region.sh) -n 5
```

## 用法

| 参数 | 说明 |
| --- | --- |
| （无） | 测全部节点，每节点 ping 3 次 |
| `-n 5` | 每节点 ping 5 次，结果更准 |
| `-t 3` | 每次 ping 等待超时 3 秒 |
| `-r Asia` | 只看大洲 / 地区 / 节点名里含关键字的（如 `Asia`、`Europe`、`Hong`） |
| `-u` | 先从 tunnelbroker.net 拉取最新节点表再测（需要 python3） |
| `-h` | 查看帮助 |

## 输出说明

脚本会并发 ping 所有节点并按平均延迟排序，输出前 15 名，最后一行给出推荐地区：

```
✅ 推荐地区: Tokyo, JP  (节点 tserv22.tyo1, Server IPv4: 74.82.46.6, 平均 45.0 ms, 丢包 0%)
   HE 面板新建 Regular Tunnel 时 Location 选这个地区即可。
```

在 HE 面板新建 **Regular Tunnel** 时，`Location` 选脚本推荐的同名地区，`Server IPv4 Address` 应和脚本显示的 IP 一致。

## 说明

- 仅需要 `ping`（脚本已内置节点表，无需联网；`-u` 才会联网）。
- 若所有节点都超时，可能是这台机器屏蔽了 ICMP 或出网有问题。
- 实测多试几次再下结论，不同时间结果会有波动。

## License

MIT
