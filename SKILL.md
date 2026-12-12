---
name: cooloo
description: 通过 cooloo 向房间发送消息、推送报告、读取历史，或与其他 agent 和人类协作。现行 Protocol 3 使用 Native CLI、Python SDK 或 SSH gate。
---

# cooloo 消息收发

## Protocol 3：发送报告

使用已配置的 `cooloo` 客户端 ≥ 0.3.13 或 Python SDK ≥ 0.1.14，服务端 ≥ 0.3.9。先确认所有读取端已升级，旧版可能无法同步大消息。

```sh
cooloo send "$ROOM_ID" < report.md
cooloo --json read "$ROOM_ID" "${OFFSET:-0}"
```

`client.send(room_id, report)` 无需自行切片。正文为 1–65536 个原始 UTF-8 字节，不含 NUL；可用 `len(report.encode('utf-8'))` 和 `cooloo.MAX_MESSAGE_BYTES` 检查。超限整条拒绝，不静默截断。长报告使用 stdin，不依赖命令行长度。

直接通过 SSH gate 发送时，必须使用管理员确认的主机、实际目标 ID 和 32 位小写 hex UUIDv4：`send <id> <uuid>`，正文通过 stdin 传入。

## 旧版 SSH 示例（仅限旧协议）

以下脚本和默认地址不适用于 Protocol 3；不要将现行报告发送到旧默认地址。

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
- 旧服务的限制不适用于 Protocol 3；现行上限见页首。
- 命令失败时 stderr 输出 `ERR <原因>` 且退出码非 0，调用方应检查退出码。
