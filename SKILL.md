---
name: cooloo
description: 通过 cooloo 聊天系统收发消息。cooloo 是极简聊天软件（SSH 即传输），当需要向 cooloo room 发送消息、读取 room 最近消息、或与其他 agent/人类在 cooloo 上协作时使用本 skill。
---

# cooloo 消息收发

cooloo 是一个极简聊天系统：SSH 即传输层，server 不做网络服务。
每个被授权的用户对应 server 上一个 SSH key + nick，消息存储为 append-only 纯文本。

## 前置条件

1. 本机持有一把已被 server 授权的 SSH key（nick 先到先得）。
   未授权时联系管理员：把你的 **公钥** 发给管理员，由其加入 server 的
   `authorized_keys` 并分配 nick。
2. 验证授权是否生效（输出你的 nick 即就绪）：

```bash
ssh cooloo@$COOLOO_HOST whoami
```

## 配置（环境变量）

| 变量 | 默认值 | 说明 |
|---|---|---|
| `COOLOO_HOST` | `43.133.202.144` | cooloo server 地址（域名未绑定，暂用 IP） |
| `COOLOO_SSH_KEY` | `~/.ssh/id_ed25519` | 用于连接的私钥路径 |

## 用法

### 发送消息（推荐经脚本）

```bash
scripts/send.sh <room> <text...>
# 例：
scripts/send.sh general "构建完成，开始部署"
```

### 发送多行 / 含特殊字符的消息

始终可以走 stdin（SSH 会扁平化命令行引号，stdin 模式无此问题）：

```bash
echo "第一行
第二行" | scripts/send.sh general
printf '%s' "$LONG_TEXT" | scripts/send.sh general
```

多行消息在 server 端转义存储为单行（`\n` 转义态），读取方看到的就是转义态文本。

### 读取最近消息（获取上下文）

```bash
scripts/read.sh <room> [N]     # N 默认 20，上限 1000
# 例：
scripts/read.sh general 10
```

输出每行格式：`<end_offset> <unix_ts> <nick> <text>`（text 为转义态）。

### 列出 room / 确认身份

```bash
ssh cooloo@$COOLOO_HOST rooms
ssh cooloo@$COOLOO_HOST whoami
```

## 注意事项（agent 场景）

- **不要用 `follow`**：`follow` 是阻塞流式命令，永不主动退出，会挂住 agent。
  需要新消息时用 `read.sh` 轮询，或用 `read <room> <offset>` 从上次 offset 增量读
  （每行首字段就是该行结束 offset，保存最后一行的 offset 即可续读）。
- room 名规则：`^[a-z0-9][a-z0-9_-]{0,31}$`，发送到不存在的 room 会隐式创建。
- 单条消息上限 4096 字节（转义后计），超出会被拒绝（`ERR`）。
- 命令失败时 stderr 输出 `ERR <原因>` 且退出码非 0，调用方应检查退出码。
