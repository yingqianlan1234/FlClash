# 设置入口清单 · d914084dd

01 连接与接管，02 核心与网络，03 当前配置，04 数据与隐私，05 界面与系统。路径从原设置页起算，托盘和业务页另标。按入口下的字段或独立操作计数，同一入口的快捷开关合并，协议字段按 ProxyField 名称列出。业务页自有布局项随原页面归四期。

按 .agents/setting-changes.md，U 为运行时补丁，A 为重应用，A* 为编辑保存、退出或手动应用配置，R 为 Android 有效选项改变后提示重启，F 为无上述路径（含系统操作、业务命令和下次启动读取）。A/R 分别为桌面和 Android，U/R 仅在影响 VPN 选项时追加提示。覆盖项增删可另触发 A。自定义 DNS 共用编辑器，普通配置扩展只开放 DnsOverrideKey.normalProfileKeys 子集。减少动态沿用系统，未发现独立全局密度开关。

| 序号 | 域 | 旧入口 | 字段或操作 | 生效 | 期次 |
|---|---|---|---|---|---|
| 001 | 01 | 网络接管 → 网络 → Android VPN | `enable` | R | 四 |
| 002 | 01 | 网络接管 → 网络 → Android VPN | `systemProxy` | R | 四 |
| 003 | 01 | 网络接管 → 网络 → Android VPN | `bypassDomain` | R | 四 |
| 004 | 01 | 网络接管 → 网络 → Android VPN | `allowBypass` | R | 四 |
| 005 | 01 | 网络接管 → 网络 → Android VPN | `inet4Address` | R | 四 |
| 006 | 01 | 网络接管 → 网络 → Android VPN | `ipv6` | R | 四 |
| 007 | 01 | 网络接管 → 网络 → Android VPN | `inet6Address` | R | 四 |
| 008 | 01 | 网络接管 → 网络 → Android VPN | `dnsHijacking` | R | 四 |
| 009 | 01 | 网络接管 → 访问控制 | `enable` | R | 四 |
| 010 | 01 | 网络接管 → 访问控制 | `mode` | R | 四 |
| 011 | 01 | 网络接管 → 访问控制 | `acceptList` | R | 四 |
| 012 | 01 | 网络接管 → 访问控制 | `rejectList` | R | 四 |
| 013 | 01 | 网络接管 → 访问控制 | `sort` | F | 四 |
| 014 | 01 | 网络接管 → 访问控制 | `isFilterSystemApp` | F | 四 |
| 015 | 01 | 网络接管 → 访问控制 | `isFilterNonInternetApp` | F | 四 |
| 016 | 01 | 网络接管 → 网络 → 桌面系统代理 | `systemProxy` | F | 四 |
| 017 | 01 | 网络接管 → 网络 → 桌面系统代理 | `pacMode` | F | 四 |
| 018 | 01 | 网络接管 → 网络 → 桌面系统代理 | `pacScript` | F | 四 |
| 019 | 01 | 网络接管 → 网络 → 桌面系统代理 | `bypassDomain` | F | 四 |
| 020 | 01 | 网络接管 → 网络 → 桌面系统代理 | `Windows回环` | F | 四 |
| 021 | 01 | 网络接管 → 网络 → 桌面 | `TUN.enable` | U | 四 |
| 022 | 01 | 网络接管 → 网络 → TUN | `bypassPrivateRoute` | A/R | 四 |
| 023 | 01 | 网络接管 → 网络 → TUN | `mtu` | A/R | 四 |
| 024 | 01 | 网络接管 → 网络 → TUN | `congestionController` | A/R | 四 |
| 025 | 01 | 网络接管 → 网络 → TUN | `routeAddress` | A/R | 四 |
| 026 | 01 | 网络接管 → 网络 → TUN | `routeExcludeAddress` | A/R | 四 |
| 027 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `tunOverrideKeys` | A | 四 |
| 028 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `mtu` | A | 四 |
| 029 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `congestion-controller` | A | 四 |
| 030 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `strict-route` | A | 四 |
| 031 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `route-address` | A | 四 |
| 032 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `route-exclude-address` | A | 四 |
| 033 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `dns-hijack` | A | 四 |
| 034 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `udp-timeout` | A | 四 |
| 035 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `disable-icmp-forwarding` | A | 四 |
| 036 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `include-interface` | A | 四 |
| 037 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `exclude-interface` | A | 四 |
| 038 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `include-uid` | A | 四 |
| 039 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `exclude-uid` | A | 四 |
| 040 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `exclude-src-port` | A | 四 |
| 041 | 01 | 网络接管 → 网络 → 桌面TUN覆盖 | `exclude-dst-port` | A | 四 |
| 042 | 01 | 网络接管 → 通用 → 启动与后台 | `autoRun` | F | 四 |
| 043 | 01 | 网络接管 → 通用 → 启动与后台 | `按需连接.excludeSSIDs` | F | 四 |
| 044 | 01 | 网络接管 → 通用 → 启动与后台 | `电池优化` | F | 四 |
| 045 | 01 | 网络接管 → 通用 → 启动与后台 | `位置权限` | F | 四 |
| 046 | 01 | 高级 → Tailscale | `enable` | A | 四 |
| 047 | 01 | 高级 → Tailscale | `hostname` | A | 四 |
| 048 | 01 | 高级 → Tailscale | `authKey` | A | 四 |
| 049 | 01 | 高级 → Tailscale | `controlUrl` | A | 四 |
| 050 | 01 | 高级 → Tailscale | `ephemeral` | A | 四 |
| 051 | 01 | 高级 → Tailscale | `acceptRoutes` | A | 四 |
| 052 | 01 | 高级 → Tailscale | `exitNode` | A | 四 |
| 053 | 01 | 高级 → Tailscale | `exitNodeAllowLanAccess` | A | 四 |
| 054 | 01 | 高级 → Tailscale | `inbound.tcp` | A | 四 |
| 055 | 01 | 高级 → Tailscale | `inbound.udp` | A | 四 |
| 056 | 01 | 高级 → Tailscale | `登录` | F | 四 |
| 057 | 01 | 高级 → Tailscale | `登出` | F | 四 |
| 058 | 01 | 高级 → Tailscale | `重新连接` | F | 四 |
| 059 | 01 | 高级 → Tailscale | `设备列表` | F | 四 |
| 060 | 01 | 高级 → Tailscale → 网络代理 | `代理组` | A* | 四 |
| 061 | 02 | 网络接管 → 网络 → 出站/选项 | `interfaceNameMode` | A | 四 |
| 062 | 02 | 网络接管 → 网络 → 出站/选项 | `interfaceName` | A | 四 |
| 063 | 02 | 网络接管 → 网络 → 出站/选项 | `disableKeepAlive` | A | 四 |
| 064 | 02 | 网络接管 → 网络 → 出站/选项 | `keepAliveIdle` | A | 四 |
| 065 | 02 | 网络接管 → 网络 → 出站/选项 | `keepAliveInterval` | A | 四 |
| 066 | 02 | 网络接管 → 网络 → 出站/选项 | `routingMark` | A | 四 |
| 067 | 02 | 网络接管 → 通用 → 请求 | `globalUa` | A | 四 |
| 068 | 02 | 网络接管 → 通用 → 请求 | `userAgents` | F | 四 |
| 069 | 02 | 网络接管 → 通用 → 请求 | `checkCertificate` | F | 四 |
| 070 | 02 | 网络接管 → 通用 → 入站 | `mixedPort` | U/R | 四 |
| 071 | 02 | 网络接管 → 通用 → 入站 | `authentication.enable` | U/R | 四 |
| 072 | 02 | 网络接管 → 通用 → 入站 | `authentication.username` | U/R | 四 |
| 073 | 02 | 网络接管 → 通用 → 入站 | `authentication.password` | U/R | 四 |
| 074 | 02 | 网络接管 → 通用 → 入站 | `port` | A | 四 |
| 075 | 02 | 网络接管 → 通用 → 入站 | `socksPort` | A | 四 |
| 076 | 02 | 网络接管 → 通用 → 入站 | `redirPort` | A | 四 |
| 077 | 02 | 网络接管 → 通用 → 入站 | `tproxyPort` | A | 四 |
| 078 | 02 | 安全带 / 通用 → 入站 | `allowLan` | U | 四 |
| 079 | 02 | 安全带 / 通用 → 入站 | `externalController` | U | 四 |
| 080 | 02 | 安全带 / 通用 → 入站 | `secret` | U | 四 |
| 081 | 02 | 安全带 / 通用 → 入站 | `externalControllerCors` | U | 四 |
| 082 | 02 | 网络接管 → 通用 → 连接 | `delayTestTimeout` | F | 四 |
| 083 | 02 | 网络接管 → 通用 → 连接 | `closeConnections` | F | 四 |
| 084 | 02 | 网络接管 → 通用 → 连接 | `onlyStatisticsProxy` | F | 四 |
| 085 | 02 | 网络接管 → 通用 → 连接 | `trafficStatistics` | U | 四 |
| 086 | 02 | 网络接管 → 通用 → 连接 | `findProcessMode` | U | 四 |
| 087 | 02 | 网络接管 → 通用 → 核心 | `hosts` | A | 四 |
| 088 | 02 | 网络接管 → 通用 → 核心 | `appendSystemDns` | A | 四 |
| 089 | 02 | 网络接管 → 通用 → 核心 | `generalOverrideKeys` | A | 四 |
| 090 | 02 | 网络接管 → 通用 → 核心覆盖 | `test-url` | U | 四 |
| 091 | 02 | 网络接管 → 通用 → 核心覆盖 | `unified-delay` | U | 四 |
| 092 | 02 | 网络接管 → 通用 → 核心覆盖 | `tcp-concurrent` | U | 四 |
| 093 | 02 | 网络接管 → 通用 → 核心覆盖 | `ipv6` | U | 四 |
| 094 | 02 | 网络接管 → DNS | `dnsOverrideKeys` | A | 四 |
| 095 | 02 | 网络接管 → DNS | `覆盖YAML` | A | 四 |
| 096 | 02 | 网络接管 → DNS | `enable` | A | 四 |
| 097 | 02 | 网络接管 → DNS | `listen` | A | 四 |
| 098 | 02 | 网络接管 → DNS | `listen-routing-mark` | A | 四 |
| 099 | 02 | 网络接管 → DNS | `use-hosts` | A | 四 |
| 100 | 02 | 网络接管 → DNS | `use-system-hosts` | A | 四 |
| 101 | 02 | 网络接管 → DNS | `ipv6` | A | 四 |
| 102 | 02 | 网络接管 → DNS | `ipv6-timeout` | A | 四 |
| 103 | 02 | 网络接管 → DNS | `respect-rules` | A | 四 |
| 104 | 02 | 网络接管 → DNS | `prefer-h3` | A | 四 |
| 105 | 02 | 网络接管 → DNS | `cache-algorithm` | A | 四 |
| 106 | 02 | 网络接管 → DNS | `cache-max-size` | A | 四 |
| 107 | 02 | 网络接管 → DNS | `enhanced-mode` | A | 四 |
| 108 | 02 | 网络接管 → DNS | `fake-ip-range` | A | 四 |
| 109 | 02 | 网络接管 → DNS | `fake-ip-range6` | A | 四 |
| 110 | 02 | 网络接管 → DNS | `fake-ip-filter` | A | 四 |
| 111 | 02 | 网络接管 → DNS | `fake-ip-filter-mode` | A | 四 |
| 112 | 02 | 网络接管 → DNS | `fake-ip-ttl` | A | 四 |
| 113 | 02 | 网络接管 → DNS | `default-nameserver` | A | 四 |
| 114 | 02 | 网络接管 → DNS | `nameserver-policy` | A | 四 |
| 115 | 02 | 网络接管 → DNS | `nameserver` | A | 四 |
| 116 | 02 | 网络接管 → DNS | `fallback` | A | 四 |
| 117 | 02 | 网络接管 → DNS | `fallback-lazy-query` | A | 四 |
| 118 | 02 | 网络接管 → DNS | `proxy-server-nameserver` | A | 四 |
| 119 | 02 | 网络接管 → DNS | `proxy-server-nameserver-policy` | A | 四 |
| 120 | 02 | 网络接管 → DNS | `direct-nameserver` | A | 四 |
| 121 | 02 | 网络接管 → DNS | `direct-nameserver-follow-policy` | A | 四 |
| 122 | 02 | 网络接管 → DNS | `fallback-filter.geoip` | A | 四 |
| 123 | 02 | 网络接管 → DNS | `fallback-filter.geoip-code` | A | 四 |
| 124 | 02 | 网络接管 → DNS | `fallback-filter.geosite` | A | 四 |
| 125 | 02 | 网络接管 → DNS | `fallback-filter.ipcidr` | A | 四 |
| 126 | 02 | 网络接管 → DNS | `fallback-filter.domain` | A | 四 |
| 127 | 02 | 概览 / 托盘 | `mode` | U | 四 |
| 128 | 03 | 订阅 → 配置 | `切换` | A* | 四 |
| 129 | 03 | 订阅 → 配置 | `新增文件` | A* | 四 |
| 130 | 03 | 订阅 → 配置 | `新增URL` | A* | 四 |
| 131 | 03 | 订阅 → 配置 | `导入` | A* | 四 |
| 132 | 03 | 订阅 → 配置 | `自定义` | A* | 四 |
| 133 | 03 | 订阅 → 配置 | `更新` | A* | 四 |
| 134 | 03 | 订阅 → 配置 | `删除` | A* | 四 |
| 135 | 03 | 订阅 → 配置 | `label` | A* | 四 |
| 136 | 03 | 订阅 → 配置 | `url` | A* | 四 |
| 137 | 03 | 订阅 → 配置 | `ageSecretKey` | A* | 四 |
| 138 | 03 | 订阅 → 配置 | `trustInbounds` | A* | 四 |
| 139 | 03 | 订阅 → 配置 | `编辑YAML` | A* | 四 |
| 140 | 03 | 订阅 → 配置 → 编辑 | `autoUpdate` | F | 四 |
| 141 | 03 | 订阅 → 配置 → 编辑 | `autoUpdateInterval` | F | 四 |
| 142 | 03 | 订阅 → 配置 → 扩展 | `立即应用` | A* | 四 |
| 143 | 03 | 订阅 → 配置 → 扩展 | `全局附加规则` | A* | 四 |
| 144 | 03 | 订阅 → 配置 → 扩展 | `附加规则` | A* | 四 |
| 145 | 03 | 订阅 → 配置 → 扩展 | `禁用规则` | A* | 四 |
| 146 | 03 | 订阅 → 配置 → 扩展 | `分流策略` | A* | 四 |
| 147 | 03 | 订阅 → 配置 → 扩展 | `脚本` | A* | 四 |
| 148 | 03 | 订阅 → 配置 → 扩展 | `出口.exitTargets` | A* | 四 |
| 149 | 03 | 订阅 → 自定义 → 组 | `name` | A* | 四 |
| 150 | 03 | 订阅 → 自定义 → 组 | `type` | A* | 四 |
| 151 | 03 | 订阅 → 自定义 → 组 | `icon` | A* | 四 |
| 152 | 03 | 订阅 → 自定义 → 组 | `proxies` | A* | 四 |
| 153 | 03 | 订阅 → 自定义 → 组 | `use` | A* | 四 |
| 154 | 03 | 订阅 → 自定义 → 组 | `filter` | A* | 四 |
| 155 | 03 | 订阅 → 自定义 → 组 | `excludeFilter` | A* | 四 |
| 156 | 03 | 订阅 → 自定义 → 组 | `defaultSelected` | A* | 四 |
| 157 | 03 | 订阅 → 自定义 → 组 | `emptyFallback` | A* | 四 |
| 158 | 03 | 订阅 → 自定义 → 组 | `strategy` | A* | 四 |
| 159 | 03 | 订阅 → 自定义 → 组 | `hashByInUser` | A* | 四 |
| 160 | 03 | 订阅 → 自定义 → 组 | `disableUDP` | A* | 四 |
| 161 | 03 | 订阅 → 自定义 → 组 | `hidden` | A* | 四 |
| 162 | 03 | 订阅 → 自定义 → 组 | `url` | A* | 四 |
| 163 | 03 | 订阅 → 自定义 → 组 | `interval` | A* | 四 |
| 164 | 03 | 订阅 → 自定义 → 组 | `lazy` | A* | 四 |
| 165 | 03 | 订阅 → 自定义 → 组 | `tolerance` | A* | 四 |
| 166 | 03 | 订阅 → 自定义 → 组 | `timeout` | A* | 四 |
| 167 | 03 | 订阅 → 自定义 → 组 | `maxFailedTimes` | A* | 四 |
| 168 | 03 | 订阅 → 自定义 → 组 | `expectedStatus` | A* | 四 |
| 169 | 03 | 订阅 → 自定义 → 规则 | `type` | A* | 四 |
| 170 | 03 | 订阅 → 自定义 → 规则 | `payload` | A* | 四 |
| 171 | 03 | 订阅 → 自定义 → 规则 | `target` | A* | 四 |
| 172 | 03 | 订阅 → 自定义 → 规则 | `no-resolve` | A* | 四 |
| 173 | 03 | 订阅 → 自定义 → 规则 | `排序` | A* | 四 |
| 174 | 03 | 订阅 → 自定义 → 提供者 | `name` | A* | 四 |
| 175 | 03 | 订阅 → 自定义 → 提供者 | `type` | A* | 四 |
| 176 | 03 | 订阅 → 自定义 → 提供者 | `url` | A* | 四 |
| 177 | 03 | 订阅 → 自定义 → 提供者 | `path` | A* | 四 |
| 178 | 03 | 订阅 → 自定义 → 提供者 | `interval` | A* | 四 |
| 179 | 03 | 订阅 → 自定义 → 提供者 | `proxy` | A* | 四 |
| 180 | 03 | 订阅 → 自定义 → 提供者 | `filter` | A* | 四 |
| 181 | 03 | 订阅 → 自定义 → 提供者 | `excludeFilter` | A* | 四 |
| 182 | 03 | 订阅 → 自定义 → 提供者 | `memberLayout` | A* | 四 |
| 183 | 03 | 订阅 → 自定义 → 提供者 | `healthCheck.url` | A* | 四 |
| 184 | 03 | 订阅 → 自定义 → 提供者 | `healthCheck.interval` | A* | 四 |
| 185 | 03 | 订阅 → 自定义 → 提供者 | `healthCheck.timeout` | A* | 四 |
| 186 | 03 | 订阅 → 自定义 → 提供者 | `healthCheck.lazy` | A* | 四 |
| 187 | 03 | 订阅 → 自定义 → 提供者 | `healthCheck.expectedStatus` | A* | 四 |
| 188 | 03 | 订阅 → 自定义 → 提供者 | `additionalPrefix` | A* | 四 |
| 189 | 03 | 订阅 → 自定义 → 提供者 | `additionalSuffix` | A* | 四 |
| 190 | 03 | 订阅 → 自定义 → 提供者 | `udp` | A* | 四 |
| 191 | 03 | 订阅 → 自定义 → 提供者 | `skipCertVerify` | A* | 四 |
| 192 | 03 | 订阅 → 自定义 → 提供者 | `ipVersion` | A* | 四 |
| 193 | 03 | 订阅 → 自定义 → 更多 | `dialerProxy` | A* | 四 |
| 194 | 03 | 订阅 → 自定义 → Dns | `enable` | A* | 四 |
| 195 | 03 | 订阅 → 自定义 → Dns | `listen` | A* | 四 |
| 196 | 03 | 订阅 → 自定义 → Dns | `listen-routing-mark` | A* | 四 |
| 197 | 03 | 订阅 → 自定义 → Dns | `use-hosts` | A* | 四 |
| 198 | 03 | 订阅 → 自定义 → Dns | `use-system-hosts` | A* | 四 |
| 199 | 03 | 订阅 → 自定义 → Dns | `ipv6` | A* | 四 |
| 200 | 03 | 订阅 → 自定义 → Dns | `ipv6-timeout` | A* | 四 |
| 201 | 03 | 订阅 → 自定义 → Dns | `respect-rules` | A* | 四 |
| 202 | 03 | 订阅 → 自定义 → Dns | `prefer-h3` | A* | 四 |
| 203 | 03 | 订阅 → 自定义 → Dns | `cache-algorithm` | A* | 四 |
| 204 | 03 | 订阅 → 自定义 → Dns | `cache-max-size` | A* | 四 |
| 205 | 03 | 订阅 → 自定义 → Dns | `enhanced-mode` | A* | 四 |
| 206 | 03 | 订阅 → 自定义 → Dns | `fake-ip-range` | A* | 四 |
| 207 | 03 | 订阅 → 自定义 → Dns | `fake-ip-range6` | A* | 四 |
| 208 | 03 | 订阅 → 自定义 → Dns | `fake-ip-filter` | A* | 四 |
| 209 | 03 | 订阅 → 自定义 → Dns | `fake-ip-filter-mode` | A* | 四 |
| 210 | 03 | 订阅 → 自定义 → Dns | `fake-ip-ttl` | A* | 四 |
| 211 | 03 | 订阅 → 自定义 → Dns | `default-nameserver` | A* | 四 |
| 212 | 03 | 订阅 → 自定义 → Dns | `nameserver-policy` | A* | 四 |
| 213 | 03 | 订阅 → 自定义 → Dns | `nameserver` | A* | 四 |
| 214 | 03 | 订阅 → 自定义 → Dns | `fallback` | A* | 四 |
| 215 | 03 | 订阅 → 自定义 → Dns | `fallback-lazy-query` | A* | 四 |
| 216 | 03 | 订阅 → 自定义 → Dns | `proxy-server-nameserver` | A* | 四 |
| 217 | 03 | 订阅 → 自定义 → Dns | `proxy-server-nameserver-policy` | A* | 四 |
| 218 | 03 | 订阅 → 自定义 → Dns | `direct-nameserver` | A* | 四 |
| 219 | 03 | 订阅 → 自定义 → Dns | `direct-nameserver-follow-policy` | A* | 四 |
| 220 | 03 | 订阅 → 自定义 → Dns | `fallback-filter.geoip` | A* | 四 |
| 221 | 03 | 订阅 → 自定义 → Dns | `fallback-filter.geoip-code` | A* | 四 |
| 222 | 03 | 订阅 → 自定义 → Dns | `fallback-filter.geosite` | A* | 四 |
| 223 | 03 | 订阅 → 自定义 → Dns | `fallback-filter.ipcidr` | A* | 四 |
| 224 | 03 | 订阅 → 自定义 → Dns | `fallback-filter.domain` | A* | 四 |
| 225 | 03 | 订阅 → 自定义 → 更多 → Ntp | `enable` | A* | 四 |
| 226 | 03 | 订阅 → 自定义 → 更多 → Ntp | `server` | A* | 四 |
| 227 | 03 | 订阅 → 自定义 → 更多 → Ntp | `port` | A* | 四 |
| 228 | 03 | 订阅 → 自定义 → 更多 → Ntp | `interval` | A* | 四 |
| 229 | 03 | 订阅 → 自定义 → 更多 → Ntp | `dialer-proxy` | A* | 四 |
| 230 | 03 | 订阅 → 自定义 → 更多 → Ntp | `write-to-system` | A* | 四 |
| 231 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `enable` | A* | 四 |
| 232 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `override-destination` | A* | 四 |
| 233 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `force-dns-mapping` | A* | 四 |
| 234 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `parse-pure-ip` | A* | 四 |
| 235 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `force-domain` | A* | 四 |
| 236 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `skip-domain` | A* | 四 |
| 237 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `skip-src-address` | A* | 四 |
| 238 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `skip-dst-address` | A* | 四 |
| 239 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `sniff.HTTP` | A* | 四 |
| 240 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `sniff.TLS` | A* | 四 |
| 241 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `sniff.QUIC` | A* | 四 |
| 242 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `ports` | A* | 四 |
| 243 | 03 | 订阅 → 自定义 → 更多 → Sniffer | `协议级overrideDest` | A* | 四 |
| 244 | 03 | 订阅 → 自定义 → 更多 → Tun | `mtu` | A* | 四 |
| 245 | 03 | 订阅 → 自定义 → 更多 → Tun | `congestion-controller` | A* | 四 |
| 246 | 03 | 订阅 → 自定义 → 更多 → Tun | `strict-route` | A* | 四 |
| 247 | 03 | 订阅 → 自定义 → 更多 → Tun | `route-address` | A* | 四 |
| 248 | 03 | 订阅 → 自定义 → 更多 → Tun | `route-exclude-address` | A* | 四 |
| 249 | 03 | 订阅 → 自定义 → 更多 → Tun | `dns-hijack` | A* | 四 |
| 250 | 03 | 订阅 → 自定义 → 更多 → Tun | `udp-timeout` | A* | 四 |
| 251 | 03 | 订阅 → 自定义 → 更多 → Tun | `disable-icmp-forwarding` | A* | 四 |
| 252 | 03 | 订阅 → 自定义 → 更多 → Tun | `include-interface` | A* | 四 |
| 253 | 03 | 订阅 → 自定义 → 更多 → Tun | `exclude-interface` | A* | 四 |
| 254 | 03 | 订阅 → 自定义 → 更多 → Tun | `include-uid` | A* | 四 |
| 255 | 03 | 订阅 → 自定义 → 更多 → Tun | `exclude-uid` | A* | 四 |
| 256 | 03 | 订阅 → 自定义 → 更多 → Tun | `exclude-src-port` | A* | 四 |
| 257 | 03 | 订阅 → 自定义 → 更多 → Tun | `exclude-dst-port` | A* | 四 |
| 258 | 03 | 高级 → 资源 | `geoXUrl` | U | 四 |
| 259 | 03 | 高级 → 资源 | `geoAutoUpdate` | U | 四 |
| 260 | 03 | 高级 → 资源 | `geoUpdateInterval` | U | 四 |
| 261 | 03 | 高级 → 资源 → 配置资源 | `全局规则` | A* | 四 |
| 262 | 03 | 高级 → 资源 → 配置资源 | `脚本` | A* | 四 |
| 263 | 03 | 高级 → 资源 → 配置资源 | `本地节点` | A* | 四 |
| 264 | 03 | 高级 → 资源 → 配置资源 | `规则提供者` | A* | 四 |
| 265 | 03 | 高级 → 资源 → 配置资源 | `过滤器` | A* | 四 |
| 266 | 03 | 高级 → 资源 → 配置资源 | `图标集` | F | 四 |
| 267 | 03 | 配置资源 → 本地节点 → 按协议 | `name` | A* | 四 |
| 268 | 03 | 配置资源 → 本地节点 → 按协议 | `type` | A* | 四 |
| 269 | 03 | 配置资源 → 本地节点 → 按协议 | `server` | A* | 四 |
| 270 | 03 | 配置资源 → 本地节点 → 按协议 | `port` | A* | 四 |
| 271 | 03 | 配置资源 → 本地节点 → 按协议 | `username` | A* | 四 |
| 272 | 03 | 配置资源 → 本地节点 → 按协议 | `password` | A* | 四 |
| 273 | 03 | 配置资源 → 本地节点 → 按协议 | `uuid` | A* | 四 |
| 274 | 03 | 配置资源 → 本地节点 → 按协议 | `psk` | A* | 四 |
| 275 | 03 | 配置资源 → 本地节点 → 按协议 | `key` | A* | 四 |
| 276 | 03 | 配置资源 → 本地节点 → 按协议 | `privateKey` | A* | 四 |
| 277 | 03 | 配置资源 → 本地节点 → 按协议 | `sshPrivateKey` | A* | 四 |
| 278 | 03 | 配置资源 → 本地节点 → 按协议 | `publicKey` | A* | 四 |
| 279 | 03 | 配置资源 → 本地节点 → 按协议 | `ca` | A* | 四 |
| 280 | 03 | 配置资源 → 本地节点 → 按协议 | `openVpnCert` | A* | 四 |
| 281 | 03 | 配置资源 → 本地节点 → 按协议 | `openVpnKey` | A* | 四 |
| 282 | 03 | 配置资源 → 本地节点 → 按协议 | `tlsAuth` | A* | 四 |
| 283 | 03 | 配置资源 → 本地节点 → 按协议 | `tlsCrypt` | A* | 四 |
| 284 | 03 | 配置资源 → 本地节点 → 按协议 | `tlsCryptV2` | A* | 四 |
| 285 | 03 | 配置资源 → 本地节点 → 按协议 | `privateKeyPassphrase` | A* | 四 |
| 286 | 03 | 配置资源 → 本地节点 → 按协议 | `preSharedKey` | A* | 四 |
| 287 | 03 | 配置资源 → 本地节点 → 按协议 | `authStr` | A* | 四 |
| 288 | 03 | 配置资源 → 本地节点 → 按协议 | `token` | A* | 四 |
| 289 | 03 | 配置资源 → 本地节点 → 按协议 | `hysteriaAuth` | A* | 四 |
| 290 | 03 | 配置资源 → 本地节点 → 按协议 | `userkey` | A* | 四 |
| 291 | 03 | 配置资源 → 本地节点 → 按协议 | `cipher` | A* | 四 |
| 292 | 03 | 配置资源 → 本地节点 → 按协议 | `alterId` | A* | 四 |
| 293 | 03 | 配置资源 → 本地节点 → 按协议 | `openVpnProto` | A* | 四 |
| 294 | 03 | 配置资源 → 本地节点 → 按协议 | `openVpnAuth` | A* | 四 |
| 295 | 03 | 配置资源 → 本地节点 → 按协议 | `protocol` | A* | 四 |
| 296 | 03 | 配置资源 → 本地节点 → 按协议 | `obfs` | A* | 四 |
| 297 | 03 | 配置资源 → 本地节点 → 按协议 | `transport` | A* | 四 |
| 298 | 03 | 配置资源 → 本地节点 → 按协议 | `up` | A* | 四 |
| 299 | 03 | 配置资源 → 本地节点 → 按协议 | `down` | A* | 四 |
| 300 | 03 | 配置资源 → 本地节点 → 按协议 | `upSpeed` | A* | 四 |
| 301 | 03 | 配置资源 → 本地节点 → 按协议 | `downSpeed` | A* | 四 |
| 302 | 03 | 配置资源 → 本地节点 → 按协议 | `network` | A* | 四 |
| 303 | 03 | 配置资源 → 本地节点 → 按协议 | `flow` | A* | 四 |
| 304 | 03 | 配置资源 → 本地节点 → 按协议 | `encryption` | A* | 四 |
| 305 | 03 | 配置资源 → 本地节点 → 按协议 | `packetEncoding` | A* | 四 |
| 306 | 03 | 配置资源 → 本地节点 → 按协议 | `xudp` | A* | 四 |
| 307 | 03 | 配置资源 → 本地节点 → 按协议 | `packetAddr` | A* | 四 |
| 308 | 03 | 配置资源 → 本地节点 → 按协议 | `globalPadding` | A* | 四 |
| 309 | 03 | 配置资源 → 本地节点 → 按协议 | `authenticatedLength` | A* | 四 |
| 310 | 03 | 配置资源 → 本地节点 → 按协议 | `wsPath` | A* | 四 |
| 311 | 03 | 配置资源 → 本地节点 → 按协议 | `wsHost` | A* | 四 |
| 312 | 03 | 配置资源 → 本地节点 → 按协议 | `wsHeaders` | A* | 四 |
| 313 | 03 | 配置资源 → 本地节点 → 按协议 | `wsMaxEarlyData` | A* | 四 |
| 314 | 03 | 配置资源 → 本地节点 → 按协议 | `wsEarlyDataHeaderName` | A* | 四 |
| 315 | 03 | 配置资源 → 本地节点 → 按协议 | `wsHttpUpgrade` | A* | 四 |
| 316 | 03 | 配置资源 → 本地节点 → 按协议 | `wsHttpUpgradeFastOpen` | A* | 四 |
| 317 | 03 | 配置资源 → 本地节点 → 按协议 | `httpMethod` | A* | 四 |
| 318 | 03 | 配置资源 → 本地节点 → 按协议 | `httpPath` | A* | 四 |
| 319 | 03 | 配置资源 → 本地节点 → 按协议 | `httpHost` | A* | 四 |
| 320 | 03 | 配置资源 → 本地节点 → 按协议 | `httpHeaders` | A* | 四 |
| 321 | 03 | 配置资源 → 本地节点 → 按协议 | `h2Host` | A* | 四 |
| 322 | 03 | 配置资源 → 本地节点 → 按协议 | `h2Path` | A* | 四 |
| 323 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcServiceName` | A* | 四 |
| 324 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcUserAgent` | A* | 四 |
| 325 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcPingInterval` | A* | 四 |
| 326 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcMaxConnections` | A* | 四 |
| 327 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcMinStreams` | A* | 四 |
| 328 | 03 | 配置资源 → 本地节点 → 按协议 | `grpcMaxStreams` | A* | 四 |
| 329 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPath` | A* | 四 |
| 330 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpHost` | A* | 四 |
| 331 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpMode` | A* | 四 |
| 332 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpHeaders` | A* | 四 |
| 333 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpNoGrpcHeader` | A* | 四 |
| 334 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingBytes` | A* | 四 |
| 335 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingObfsMode` | A* | 四 |
| 336 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingKey` | A* | 四 |
| 337 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingHeader` | A* | 四 |
| 338 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingPlacement` | A* | 四 |
| 339 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpPaddingMethod` | A* | 四 |
| 340 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpUplinkMethod` | A* | 四 |
| 341 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSessionPlacement` | A* | 四 |
| 342 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSessionKey` | A* | 四 |
| 343 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSessionTable` | A* | 四 |
| 344 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSessionLength` | A* | 四 |
| 345 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSeqPlacement` | A* | 四 |
| 346 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpSeqKey` | A* | 四 |
| 347 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpUplinkDataPlacement` | A* | 四 |
| 348 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpUplinkDataKey` | A* | 四 |
| 349 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpUplinkChunkSize` | A* | 四 |
| 350 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpMaxPostBytes` | A* | 四 |
| 351 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpMinPostsInterval` | A* | 四 |
| 352 | 03 | 配置资源 → 本地节点 → 按协议 | `xhttpReuse` | A* | 四 |
| 353 | 03 | 配置资源 → 本地节点 → 按协议 | `mkcpSeed` | A* | 四 |
| 354 | 03 | 配置资源 → 本地节点 → 按协议 | `mkcpHeader` | A* | 四 |
| 355 | 03 | 配置资源 → 本地节点 → 按协议 | `mekyaUrl` | A* | 四 |
| 356 | 03 | 配置资源 → 本地节点 → 按协议 | `masqueNetwork` | A* | 四 |
| 357 | 03 | 配置资源 → 本地节点 → 按协议 | `masqueUri` | A* | 四 |
| 358 | 03 | 配置资源 → 本地节点 → 按协议 | `headers` | A* | 四 |
| 359 | 03 | 配置资源 → 本地节点 → 按协议 | `tls` | A* | 四 |
| 360 | 03 | 配置资源 → 本地节点 → 按协议 | `sni` | A* | 四 |
| 361 | 03 | 配置资源 → 本地节点 → 按协议 | `servername` | A* | 四 |
| 362 | 03 | 配置资源 → 本地节点 → 按协议 | `alpn` | A* | 四 |
| 363 | 03 | 配置资源 → 本地节点 → 按协议 | `skipCertVerify` | A* | 四 |
| 364 | 03 | 配置资源 → 本地节点 → 按协议 | `disableSni` | A* | 四 |
| 365 | 03 | 配置资源 → 本地节点 → 按协议 | `fingerprint` | A* | 四 |
| 366 | 03 | 配置资源 → 本地节点 → 按协议 | `certificate` | A* | 四 |
| 367 | 03 | 配置资源 → 本地节点 → 按协议 | `clientPrivateKey` | A* | 四 |
| 368 | 03 | 配置资源 → 本地节点 → 按协议 | `nameCertVerify` | A* | 四 |
| 369 | 03 | 配置资源 → 本地节点 → 按协议 | `clientFingerprint` | A* | 四 |
| 370 | 03 | 配置资源 → 本地节点 → 按协议 | `realityPublicKey` | A* | 四 |
| 371 | 03 | 配置资源 → 本地节点 → 按协议 | `realityShortId` | A* | 四 |
| 372 | 03 | 配置资源 → 本地节点 → 按协议 | `realityMlkem` | A* | 四 |
| 373 | 03 | 配置资源 → 本地节点 → 按协议 | `ech` | A* | 四 |
| 374 | 03 | 配置资源 → 本地节点 → 按协议 | `echConfig` | A* | 四 |
| 375 | 03 | 配置资源 → 本地节点 → 按协议 | `echQueryServerName` | A* | 四 |
| 376 | 03 | 配置资源 → 本地节点 → 按协议 | `shadowTlsPassword` | A* | 四 |
| 377 | 03 | 配置资源 → 本地节点 → 按协议 | `shadowTlsVersion` | A* | 四 |
| 378 | 03 | 配置资源 → 本地节点 → 按协议 | `jlsUsername` | A* | 四 |
| 379 | 03 | 配置资源 → 本地节点 → 按协议 | `jlsPassword` | A* | 四 |
| 380 | 03 | 配置资源 → 本地节点 → 按协议 | `plugin` | A* | 四 |
| 381 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginMode` | A* | 四 |
| 382 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginHost` | A* | 四 |
| 383 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginPath` | A* | 四 |
| 384 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginUsername` | A* | 四 |
| 385 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginPassword` | A* | 四 |
| 386 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginVersion` | A* | 四 |
| 387 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginVersionHint` | A* | 四 |
| 388 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginRestlsScript` | A* | 四 |
| 389 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginKey` | A* | 四 |
| 390 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginCrypt` | A* | 四 |
| 391 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginTls` | A* | 四 |
| 392 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginMux` | A* | 四 |
| 393 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginSkipCertVerify` | A* | 四 |
| 394 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginFingerprint` | A* | 四 |
| 395 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginCertificate` | A* | 四 |
| 396 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginPrivateKey` | A* | 四 |
| 397 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginNameCertVerify` | A* | 四 |
| 398 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginAlpn` | A* | 四 |
| 399 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginHeaders` | A* | 四 |
| 400 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginHttpUpgrade` | A* | 四 |
| 401 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginHttpUpgradeFastOpen` | A* | 四 |
| 402 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginEch` | A* | 四 |
| 403 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginEchConfig` | A* | 四 |
| 404 | 03 | 配置资源 → 本地节点 → 按协议 | `pluginEchQueryServerName` | A* | 四 |
| 405 | 03 | 配置资源 → 本地节点 → 按协议 | `udpOverTcp` | A* | 四 |
| 406 | 03 | 配置资源 → 本地节点 → 按协议 | `udpOverTcpVersion` | A* | 四 |
| 407 | 03 | 配置资源 → 本地节点 → 按协议 | `trojanSs` | A* | 四 |
| 408 | 03 | 配置资源 → 本地节点 → 按协议 | `trojanSsMethod` | A* | 四 |
| 409 | 03 | 配置资源 → 本地节点 → 按协议 | `trojanSsPassword` | A* | 四 |
| 410 | 03 | 配置资源 → 本地节点 → 按协议 | `protocolParam` | A* | 四 |
| 411 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsParam` | A* | 四 |
| 412 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsPassword` | A* | 四 |
| 413 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsSecret` | A* | 四 |
| 414 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsMode` | A* | 四 |
| 415 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsHost` | A* | 四 |
| 416 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsUsername` | A* | 四 |
| 417 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsPassword` | A* | 四 |
| 418 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsVersion` | A* | 四 |
| 419 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsAlpn` | A* | 四 |
| 420 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsFingerprint` | A* | 四 |
| 421 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsCertificate` | A* | 四 |
| 422 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsPrivateKey` | A* | 四 |
| 423 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsNameCertVerify` | A* | 四 |
| 424 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsOptsSkipCertVerify` | A* | 四 |
| 425 | 03 | 配置资源 → 本地节点 → 按协议 | `version` | A* | 四 |
| 426 | 03 | 配置资源 → 本地节点 → 按协议 | `reuse` | A* | 四 |
| 427 | 03 | 配置资源 → 本地节点 → 按协议 | `snellMode` | A* | 四 |
| 428 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsMinPacketSize` | A* | 四 |
| 429 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsMaxPacketSize` | A* | 四 |
| 430 | 03 | 配置资源 → 本地节点 → 按协议 | `ports` | A* | 四 |
| 431 | 03 | 配置资源 → 本地节点 → 按协议 | `hopInterval` | A* | 四 |
| 432 | 03 | 配置资源 → 本地节点 → 按协议 | `obfsProtocol` | A* | 四 |
| 433 | 03 | 配置资源 → 本地节点 → 按协议 | `congestionController` | A* | 四 |
| 434 | 03 | 配置资源 → 本地节点 → 按协议 | `udpRelayMode` | A* | 四 |
| 435 | 03 | 配置资源 → 本地节点 → 按协议 | `cwnd` | A* | 四 |
| 436 | 03 | 配置资源 → 本地节点 → 按协议 | `bbrProfile` | A* | 四 |
| 437 | 03 | 配置资源 → 本地节点 → 按协议 | `udpOverStream` | A* | 四 |
| 438 | 03 | 配置资源 → 本地节点 → 按协议 | `udpOverStreamVersion` | A* | 四 |
| 439 | 03 | 配置资源 → 本地节点 → 按协议 | `fastOpen` | A* | 四 |
| 440 | 03 | 配置资源 → 本地节点 → 按协议 | `serverIp` | A* | 四 |
| 441 | 03 | 配置资源 → 本地节点 → 按协议 | `heartbeatInterval` | A* | 四 |
| 442 | 03 | 配置资源 → 本地节点 → 按协议 | `requestTimeout` | A* | 四 |
| 443 | 03 | 配置资源 → 本地节点 → 按协议 | `handshakeTimeout` | A* | 四 |
| 444 | 03 | 配置资源 → 本地节点 → 按协议 | `keepAliveInterval` | A* | 四 |
| 445 | 03 | 配置资源 → 本地节点 → 按协议 | `quicVersions` | A* | 四 |
| 446 | 03 | 配置资源 → 本地节点 → 按协议 | `maxUdpRelayPacketSize` | A* | 四 |
| 447 | 03 | 配置资源 → 本地节点 → 按协议 | `maxOpenStreams` | A* | 四 |
| 448 | 03 | 配置资源 → 本地节点 → 按协议 | `maxDatagramFrameSize` | A* | 四 |
| 449 | 03 | 配置资源 → 本地节点 → 按协议 | `recvWindowConn` | A* | 四 |
| 450 | 03 | 配置资源 → 本地节点 → 按协议 | `recvWindow` | A* | 四 |
| 451 | 03 | 配置资源 → 本地节点 → 按协议 | `initialStreamWindow` | A* | 四 |
| 452 | 03 | 配置资源 → 本地节点 → 按协议 | `maxStreamWindow` | A* | 四 |
| 453 | 03 | 配置资源 → 本地节点 → 按协议 | `quic` | A* | 四 |
| 454 | 03 | 配置资源 → 本地节点 → 按协议 | `quicCongestionControl` | A* | 四 |
| 455 | 03 | 配置资源 → 本地节点 → 按协议 | `quicSessionReceiveWindow` | A* | 四 |
| 456 | 03 | 配置资源 → 本地节点 → 按协议 | `streamReceiveWindow` | A* | 四 |
| 457 | 03 | 配置资源 → 本地节点 → 按协议 | `insecureConcurrency` | A* | 四 |
| 458 | 03 | 配置资源 → 本地节点 → 按协议 | `initialConnectionWindow` | A* | 四 |
| 459 | 03 | 配置资源 → 本地节点 → 按协议 | `maxConnectionWindow` | A* | 四 |
| 460 | 03 | 配置资源 → 本地节点 → 按协议 | `disableMtuDiscovery` | A* | 四 |
| 461 | 03 | 配置资源 → 本地节点 → 按协议 | `udpMtu` | A* | 四 |
| 462 | 03 | 配置资源 → 本地节点 → 按协议 | `realm` | A* | 四 |
| 463 | 03 | 配置资源 → 本地节点 → 按协议 | `realmServerUrl` | A* | 四 |
| 464 | 03 | 配置资源 → 本地节点 → 按协议 | `realmToken` | A* | 四 |
| 465 | 03 | 配置资源 → 本地节点 → 按协议 | `realmId` | A* | 四 |
| 466 | 03 | 配置资源 → 本地节点 → 按协议 | `realmStunServers` | A* | 四 |
| 467 | 03 | 配置资源 → 本地节点 → 按协议 | `realmSni` | A* | 四 |
| 468 | 03 | 配置资源 → 本地节点 → 按协议 | `realmAlpn` | A* | 四 |
| 469 | 03 | 配置资源 → 本地节点 → 按协议 | `realmSkipCertVerify` | A* | 四 |
| 470 | 03 | 配置资源 → 本地节点 → 按协议 | `realmFingerprint` | A* | 四 |
| 471 | 03 | 配置资源 → 本地节点 → 按协议 | `realmCertificate` | A* | 四 |
| 472 | 03 | 配置资源 → 本地节点 → 按协议 | `realmPrivateKey` | A* | 四 |
| 473 | 03 | 配置资源 → 本地节点 → 按协议 | `realmNameCertVerify` | A* | 四 |
| 474 | 03 | 配置资源 → 本地节点 → 按协议 | `idleSessionCheckInterval` | A* | 四 |
| 475 | 03 | 配置资源 → 本地节点 → 按协议 | `idleSessionTimeout` | A* | 四 |
| 476 | 03 | 配置资源 → 本地节点 → 按协议 | `minIdleSession` | A* | 四 |
| 477 | 03 | 配置资源 → 本地节点 → 按协议 | `clientMetadata` | A* | 四 |
| 478 | 03 | 配置资源 → 本地节点 → 按协议 | `disableReuse` | A* | 四 |
| 479 | 03 | 配置资源 → 本地节点 → 按协议 | `portRange` | A* | 四 |
| 480 | 03 | 配置资源 → 本地节点 → 按协议 | `multiplexing` | A* | 四 |
| 481 | 03 | 配置资源 → 本地节点 → 按协议 | `handshakeMode` | A* | 四 |
| 482 | 03 | 配置资源 → 本地节点 → 按协议 | `trafficPattern` | A* | 四 |
| 483 | 03 | 配置资源 → 本地节点 → 按协议 | `hostKey` | A* | 四 |
| 484 | 03 | 配置资源 → 本地节点 → 按协议 | `hostKeyAlgorithms` | A* | 四 |
| 485 | 03 | 配置资源 → 本地节点 → 按协议 | `gostForward` | A* | 四 |
| 486 | 03 | 配置资源 → 本地节点 → 按协议 | `gostMux` | A* | 四 |
| 487 | 03 | 配置资源 → 本地节点 → 按协议 | `targetRematchName` | A* | 四 |
| 488 | 03 | 配置资源 → 本地节点 → 按协议 | `targetSubRule` | A* | 四 |
| 489 | 03 | 配置资源 → 本地节点 → 按协议 | `ip` | A* | 四 |
| 490 | 03 | 配置资源 → 本地节点 → 按协议 | `ipv6` | A* | 四 |
| 491 | 03 | 配置资源 → 本地节点 → 按协议 | `dns` | A* | 四 |
| 492 | 03 | 配置资源 → 本地节点 → 按协议 | `remoteDnsResolve` | A* | 四 |
| 493 | 03 | 配置资源 → 本地节点 → 按协议 | `mtu` | A* | 四 |
| 494 | 03 | 配置资源 → 本地节点 → 按协议 | `persistentKeepalive` | A* | 四 |
| 495 | 03 | 配置资源 → 本地节点 → 按协议 | `refreshServerIpInterval` | A* | 四 |
| 496 | 03 | 配置资源 → 本地节点 → 按协议 | `ipStackCongestion` | A* | 四 |
| 497 | 03 | 配置资源 → 本地节点 → 按协议 | `amneziaWg` | A* | 四 |
| 498 | 03 | 配置资源 → 本地节点 → 按协议 | `keyDirection` | A* | 四 |
| 499 | 03 | 配置资源 → 本地节点 → 按协议 | `compLzo` | A* | 四 |
| 500 | 03 | 配置资源 → 本地节点 → 按协议 | `dataCiphers` | A* | 四 |
| 501 | 03 | 配置资源 → 本地节点 → 按协议 | `dataCiphersFallback` | A* | 四 |
| 502 | 03 | 配置资源 → 本地节点 → 按协议 | `ping` | A* | 四 |
| 503 | 03 | 配置资源 → 本地节点 → 按协议 | `pingRestart` | A* | 四 |
| 504 | 03 | 配置资源 → 本地节点 → 按协议 | `tranWindow` | A* | 四 |
| 505 | 03 | 配置资源 → 本地节点 → 按协议 | `peerInfo` | A* | 四 |
| 506 | 03 | 配置资源 → 本地节点 → 按协议 | `tfo` | A* | 四 |
| 507 | 03 | 配置资源 → 本地节点 → 按协议 | `mptcp` | A* | 四 |
| 508 | 03 | 配置资源 → 本地节点 → 按协议 | `interfaceName` | A* | 四 |
| 509 | 03 | 配置资源 → 本地节点 → 按协议 | `routingMark` | A* | 四 |
| 510 | 03 | 配置资源 → 本地节点 → 按协议 | `ipVersion` | A* | 四 |
| 511 | 03 | 配置资源 → 本地节点 → 按协议 | `smux` | A* | 四 |
| 512 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxProtocol` | A* | 四 |
| 513 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxMaxConnections` | A* | 四 |
| 514 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxMinStreams` | A* | 四 |
| 515 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxMaxStreams` | A* | 四 |
| 516 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxPadding` | A* | 四 |
| 517 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxOnlyTcp` | A* | 四 |
| 518 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxStatistic` | A* | 四 |
| 519 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxBrutal` | A* | 四 |
| 520 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxBrutalUp` | A* | 四 |
| 521 | 03 | 配置资源 → 本地节点 → 按协议 | `smuxBrutalDown` | A* | 四 |
| 522 | 04 | 订阅 → 备份与恢复 | `本地备份` | F | 四 |
| 523 | 04 | 订阅 → 备份与恢复 | `本地恢复` | F | 四 |
| 524 | 04 | 订阅 → 备份与恢复 | `restoreStrategy` | F | 四 |
| 525 | 04 | 订阅 → 备份与恢复 | `WebDAV地址` | F | 四 |
| 526 | 04 | 订阅 → 备份与恢复 | `WebDAV账号` | F | 四 |
| 527 | 04 | 订阅 → 备份与恢复 | `WebDAV密码` | F | 四 |
| 528 | 04 | 订阅 → 备份与恢复 | `绑定` | F | 四 |
| 529 | 04 | 订阅 → 备份与恢复 | `连通性` | F | 四 |
| 530 | 04 | 订阅 → 备份与恢复 | `远程备份` | F | 四 |
| 531 | 04 | 订阅 → 备份与恢复 | `远程恢复` | F | 四 |
| 532 | 04 | 订阅 → 备份与恢复 | `删除` | F | 四 |
| 533 | 04 | 诊断 → 日志 / 通用 → 日志 | `openLogs` | U | 四 |
| 534 | 04 | 诊断 → 日志 / 通用 → 日志 | `logLevel` | U | 四 |
| 535 | 04 | 诊断 | `服务状态` | F | 四 |
| 536 | 04 | 诊断 | `内存详情` | F | 四 |
| 537 | 04 | 诊断 | `DNS查询` | F | 四 |
| 538 | 04 | 诊断 | `日志筛选` | F | 四 |
| 539 | 04 | 诊断 → HTTP捕获 | `capture` | U | 四 |
| 540 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `enable` | A | 四 |
| 541 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `hostname` | A | 四 |
| 542 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `排除主机` | A | 四 |
| 543 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `skipServerCertVerify` | A | 四 |
| 544 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `autoQuicBlock` | A | 四 |
| 545 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `h2` | A | 四 |
| 546 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `decryptUntrusted` | A | 四 |
| 547 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `trustedFingerprint` | A | 四 |
| 548 | 04 | 安全带 / 诊断 → HTTP捕获 → MITM | `captureEntries` | A | 四 |
| 549 | 04 | 诊断 → HTTP捕获 → 证书 | `生成` | F | 四 |
| 550 | 04 | 诊断 → HTTP捕获 → 证书 | `安装` | F | 四 |
| 551 | 04 | 诊断 → HTTP捕获 → 证书 | `导出` | F | 四 |
| 552 | 04 | 诊断 → HTTP捕获 → 证书 | `信任` | F | 四 |
| 553 | 04 | 高级 → 资源 → MITM模块 | `导入` | A* | 四 |
| 554 | 04 | 高级 → 资源 → MITM模块 | `启用` | A* | 四 |
| 555 | 04 | 高级 → 资源 → MITM模块 | `排序` | A* | 四 |
| 556 | 04 | 高级 → 资源 → MITM模块 | `更新` | A* | 四 |
| 557 | 04 | 高级 → 资源 → MITM模块 | `删除` | A* | 四 |
| 558 | 04 | 高级 → 资源 → MITM模块 | `明细` | A* | 四 |
| 559 | 04 | 高级 → 开发者 | `developerMode` | F | 四 |
| 560 | 04 | 高级 → 开发者 | `清理缓存` | F | 四 |
| 561 | 04 | 高级 → 开发者 | `清空数据` | F | 四 |
| 562 | 04 | 高级 → 开发者 | `消息测试` | F | 四 |
| 563 | 04 | 高级 → 开发者 | `日志测试` | F | 四 |
| 564 | 04 | 高级 → 开发者 | `实时状态测试` | F | 四 |
| 565 | 04 | 高级 → 开发者 | `更新下载测试` | F | 四 |
| 566 | 04 | 高级 → 开发者 | `崩溃测试` | F | 四 |
| 567 | 04 | 请求 / 用量 / 概览 | `hideIp` | F | 四 |
| 568 | 04 | 请求 / 用量 / 概览 | `usagePeriod` | F | 四 |
| 569 | 04 | 请求 / 用量 / 概览 | `segment` | F | 四 |
| 570 | 04 | 请求 / 用量 / 概览 | `filters` | F | 四 |
| 571 | 04 | 请求 / 用量 / 概览 | `order` | F | 四 |
| 572 | 04 | 请求 / 用量 / 概览 | `conditions` | F | 四 |
| 573 | 04 | 请求 / 用量 / 概览 | `facets` | F | 四 |
| 574 | 04 | 请求 / 用量 / 概览 | `tableColumnWidths` | F | 四 |
| 575 | 04 | 请求 / 用量 / 概览 | `serviceOrder` | F | 四 |
| 576 | 04 | 请求 / 用量 / 概览 | `disabledServices` | F | 四 |
| 577 | 03 | 概览 / 节点 → 显示与编辑 | `dashboardWidgets` | F | 四 |
| 578 | 03 | 概览 / 节点 → 显示与编辑 | `dashboardSlots` | F | 四 |
| 579 | 03 | 概览 / 节点 → 显示与编辑 | `statusCardStyle` | F | 四 |
| 580 | 03 | 概览 / 节点 → 显示与编辑 | `statusCardExitAddress` | F | 四 |
| 581 | 03 | 概览 / 节点 → 显示与编辑 | `memoryTrend` | F | 四 |
| 582 | 03 | 概览 / 节点 → 显示与编辑 | `type` | F | 四 |
| 583 | 03 | 概览 / 节点 → 显示与编辑 | `sortType` | F | 四 |
| 584 | 03 | 概览 / 节点 → 显示与编辑 | `layout` | F | 四 |
| 585 | 03 | 概览 / 节点 → 显示与编辑 | `iconStyle` | F | 四 |
| 586 | 03 | 概览 / 节点 → 显示与编辑 | `cardType` | F | 四 |
| 587 | 03 | 概览 / 节点 → 显示与编辑 | `hideTimeoutProxies` | F | 四 |
| 588 | 03 | 概览 / 节点 → 显示与编辑 | `sidebarExpanded` | F | 四 |
| 589 | 03 | 概览 / 节点 → 显示与编辑 | `editorLineWrap` | F | 四 |
| 590 | 03 | 概览 / 节点 → 显示与编辑 | `editorFontSize` | F | 四 |
| 591 | 05 | 应用 → 主题 | `themeMode` | F | 三 |
| 592 | 05 | 应用 → 主题 | `pureBlack` | F | 三 |
| 593 | 05 | 应用 → 主题 | `systemFontFamily` | F | 三 |
| 594 | 05 | 应用 → 主题 | `textScale.enable` | F | 三 |
| 595 | 05 | 应用 → 主题 | `textScale.scale` | F | 三 |
| 596 | 05 | 应用 → 主题 | `floatingNavigationBar` | F | 三 |
| 597 | 05 | 应用 → 主题 | `tabAnimation` | F | 三 |
| 598 | 05 | 应用 → 主题 | `liquidGlass` | F | 三 |
| 599 | 05 | 应用 → 主题 | `sidebarBlur` | F | 三 |
| 600 | 05 | 应用 → 主题 | `filledPrefixIcons` | F | 三 |
| 601 | 05 | 应用 → 主题 → 配色 | `primaryColor` | 移除 | 三 |
| 602 | 05 | 应用 → 主题 → 配色 | `primaryColors` | 移除 | 三 |
| 603 | 05 | 应用 → 主题 → 配色 | `colorStyle` | 移除 | 三 |
| 604 | 05 | 应用 → 主题 → 配色 | `schemeVariant` | 移除 | 三 |
| 605 | 05 | 应用 | `locale` | F | 三 |
| 606 | 05 | 应用 | `关于` | F | 三 |
| 607 | 05 | 应用 | `免责声明` | F | 三 |
| 608 | 05 | 应用 → 关于 | `检查更新` | F | 三 |
| 609 | 05 | 应用 → 关于 | `autoCheckUpdate` | F | 三 |
| 610 | 05 | 应用 → 关于 | `updateChannel` | F | 三 |
| 611 | 05 | 通用 → 启动与后台 | `autoLaunch` | F | 三 |
| 612 | 05 | 通用 → 启动与后台 | `silentLaunch` | F | 三 |
| 613 | 05 | 通用 → 启动与后台 | `minimizeOnExit` | F | 三 |
| 614 | 05 | 通用 → 启动与后台 | `hidden` | F | 三 |
| 615 | 05 | 通用 → 启动与后台 | `showNotificationStopAction` | F | 三 |
| 616 | 05 | macOS 托盘 | `showTrayTitle` | F | 三 |
| 617 | 05 | macOS 托盘 | `monochromeTrayIcon` | F | 三 |
| 618 | 05 | 应用 → 更多 → 热键 | `start` | F | 三 |
| 619 | 05 | 应用 → 更多 → 热键 | `view` | F | 三 |
| 620 | 05 | 应用 → 更多 → 热键 | `mode` | F | 三 |
| 621 | 05 | 应用 → 更多 → 热键 | `proxy` | F | 三 |
| 622 | 05 | 应用 → 更多 → 热键 | `tun` | F | 三 |
| 623 | 05 | 应用 → 更多 → 热键 | `ruleMode` | F | 三 |
| 624 | 05 | 应用 → 更多 → 热键 | `globalMode` | F | 三 |
| 625 | 05 | 应用 → 更多 → 热键 | `directMode` | F | 三 |
| 626 | 05 | 应用 → 更多 → 热键 | `delayTest` | F | 三 |
| 627 | 05 | 应用 → 更多 → 热键 | `updateProfiles` | F | 三 |
| 628 | 05 | 应用 → 更多 → 热键 | `copyEnv` | F | 三 |
| 629 | 05 | 应用 → 更多 → 热键 | `exit` | F | 三 |
