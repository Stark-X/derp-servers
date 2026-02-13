# DERP 服务器筛选与合并脚本

用于筛选存活、低延迟的 DERP 服务器并合并到 Tailscale DERP 配置中的脚本。

## 文件说明

- `filter-derp.sh` - 测试 DERP 服务器并筛选出最快的 20 个
- `merge-derp.sh` - 将筛选后的服务器合并到配置中
- `existing-derp.json` - 你当前的 DERP 配置
- `derp-shenzhen-list.json` - 候选 DERP 服务器列表
- `merged-derp.json` - 输出配置文件（自动生成）

## 依赖要求

- `jq` - JSON 处理器
- `nmap` - 端口扫描器
- `nc` (netcat) - TCP 连接测试
- `ag` (The Silver Searcher) - 文本搜索
- `bc` - 计算器

## 使用方法

### 一步完成筛选和合并：
```bash
./merge-derp.sh
```

### 仅筛选（查看结果）：
```bash
./filter-derp.sh
```

## 工作原理

1. **筛选** (`filter-derp.sh`)：
   - 使用 `nc` 测试每个服务器的 TCP 端口
   - 测量连接延迟
   - 筛选延迟低于 100ms 的服务器
   - 返回最快的 20 个服务器

2. **合并** (`merge-derp.sh`)：
   - 运行筛选脚本
   - 为每个 DERP 服务器创建独立区域（符合 Tailscale 要求）
   - 生成包含区域 900、901、902 等的 `merged-derp.json`

## 配置选项

在 `filter-derp.sh` 中编辑变量：
- `LATENCY_THRESHOLD=100` - 最大延迟（毫秒）
- `TIMEOUT=3` - 连接超时时间（秒）
- `TOP_N=20` - 返回最快服务器的数量

## 输出格式

每个 DERP 服务器拥有独立的区域：
```json
{
  "derpMap": {
    "OmitDefaultRegions": true,
    "Regions": {
      "900": {
        "RegionID": 900,
        "RegionCode": "Aliyun-cn-sz",
        "RegionName": "深圳",
        "Nodes": [{"Name": "1", "HostName": "...", "DERPPort": 8443, ...}]
      },
      "901": {...}
    }
  }
}
```

## DERP 服务器来源

可以从 FOFA 获取 DERP 服务器列表：
https://fofa.info/result?qbase64=Ym9keT0iVGFpbHNjYWxlIiAmJiBib2R5PSJERVJQIHNlcnZlciIgJiYgY291bnRyeT0iQ04iICYmIGNpdHk9InNoZW56aGVuIg==

## 应用配置

生成 `merged-derp.json` 后，将 `derpMap` 区块复制到 Tailscale ACL 配置中：

1. 提取 derpMap 配置：
```bash
jq '.derpMap' merged-derp.json
```

2. 访问 https://login.tailscale.com/admin/acls/file
3. 在 ACL 配置文件中添加或替换 `derpMap` 区块
4. 保存配置

示例：
```json
{
  "acls": [...],
  "derpMap": {
    "OmitDefaultRegions": true,
    "Regions": {
      "900": {...},
      "901": {...}
    }
  }
}
```

## 注意事项

遵循 Tailscale 官方指南："每个区域只能有一个 DERP 服务器。如果需要 DERP 冗余，请使用多个区域，每个区域只包含一个 DERP 服务器。"
