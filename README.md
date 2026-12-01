# 持仓

鸿蒙独立客户端，像 Bark 一样配对 [life](https://life.36xt.com:88/)，不登录网站。手机只保存 life 设置里生成的应用令牌，不保存网站密码，也不使用 `lifehub_session`。

只读：黄金报价和未平仓、IBKR 股票持仓、推送收件箱。不能下单、改网站设置、完成提醒或删除数据。

## 你要填的设置

应用仓库里没有真实密钥。下面这些要你自己填，不要提交到 git。

### 1. life 网站

在 life 的设置里打开「鸿蒙 App」：

- 生成或轮换 `app_api_token`，复制后粘贴到手机。令牌只放在 life 的设置和手机沙箱里，不要写进仓库，也不要打进日志。
- 华为推送如果要由 life 发出，在同一处填写服务器凭证，并且不要提交：`huawei_push_enabled`、`huawei_project_id`、`huawei_client_id`、`huawei_client_secret`。Client Secret 只留在 life 服务器上，不要放进这个 App。

life 需要提供这些接口，请求头都是 `Authorization: Bearer <app_api_token>`：

- `POST /api/app/device`，正文 `{ "push_token", "device_name" }`，返回 `{ "ok", "device_id" }`
- `GET /api/app/inbox?limit=100`，返回 `{ "items": [ { "id", "title", "body", "group", "created_at", "source", "reminder_id" } ] }`，新的在前
- `GET /api/app/gold`，字段与网站的 cTrader 行情和成交相同：`status`、`connected`、`quotes`、`account_id`、`environment`、`last_error`、`trades`、`stats`。也可以分成 `market` 和 `deals` 两段。没有 `trades` 数组会显示错误，不会显示成空仓
- `GET /api/app/stocks`，字段与网站的 IBKR overview 相同：`summary.configured`、`summary`、`positions`、`sync_status`。也可以包在 `overview` 里。没有 `positions` 数组会显示错误。`configured === false` 是未配置，`sync_status.last_error` 是同步失败，两者都不是空仓
- `POST /api/app/test-push`，发一条测试通知

推送用 Push Kit V3：`POST https://push-api.cloud.huawei.com/v3/{projectId}/messages:send`，`push-type: 0`。点击动作请打开提醒页：

```json
"clickAction": {
  "actionType": 1,
  "action": "com.holdings.harmony.REMINDERS",
  "data": {
    "tab": "reminders",
    "id": "<inbox id>",
    "title": "<title>",
    "body": "<body>",
    "group": "<group>",
    "created_at": "<iso8601>",
    "source": "huawei",
    "reminder_id": "<id or empty>"
  }
}
```

提醒优先用服务类或通讯类通知（例如已开通的 `DEVICE_REMINDER`）。没有这类权益时可以用营销类，但营销类有每日上限，发送失败不要把整次提醒打挂。Bark 和原来的额外推送地址保持不变。

### 2. AppGallery Connect 和 DevEco 签名

1. 安装支持 HarmonyOS NEXT 的 DevEco Studio。工程按 API 12（`5.0.0(12)`）编写。本机 SDK 不同时，只改 `build-profile.json5` 里的 `compatibleSdkVersion` 和 `targetSdkVersion`。
2. 用 DevEco 打开本目录。
3. 在 AppGallery Connect 创建项目和应用。包名必须是 `com.holdings.harmony`。
4. 为该应用开通 Push Kit。
5. 在 DevEco 里配置签名：File → Project Structure → Signing Configs。调试可以用华为账号自动生成调试证书。仓库里的 `build-profile.json5` 保持 `signingConfigs` 为空。证书、`.p12`、`.cer`、`.p7b` 和密码都不要提交。如果 DevEco 把签名写进了 `build-profile.json5`，提交前拿掉密钥材料。
6. 按你当前 HarmonyOS 版本的要求，把签名证书的公钥指纹登记到 AppGallery Connect。从 HarmonyOS NEXT Developer Beta2 起，华为文档写明获取推送令牌可以不再配置公钥指纹和 Client ID。这个工程仍然把 Client ID 留成占位符，避免在源码里编造一个。
7. 打开 `entry/src/main/module.json5`，把 `client_id` 的值 `REPLACE_WITH_AGC_OAUTH_CLIENT_ID` 换成 AppGallery Connect 项目的 OAuth 2.0 **Client ID**。这不是 Client Secret。不要填 life 令牌或华为密钥。

没有签名、没有开通 Push Kit，或者占位符还在时，`pushService.getToken()` 会失败。常见错误码：

- `1000900010`：应用身份不合法，核对包名、签名和 Client ID
- `1000900012`：Push Kit 没有开通
- `1000900011`：网络不可用

黄金、股票和收件箱不依赖推送令牌。令牌失败时页面会写明原因，数据接口仍然可以读。

### 3. 手机上配对

1. 安装签名后的包。启动时会请求通知权限，并调用 `pushService.getToken()`。系统支持时还会监听 `tokenUpdate`（手机上的回调从较新的系统版本开始；API 12 每次启动仍会重新取令牌并上报）。
2. 配对页填写 life 地址和应用令牌。默认 `https://life.36xt.com:88`。同一内网可以用 `http://10.0.0.3:88`。
3. 配对成功后，App 用 Bearer 令牌请求黄金、股票和收件箱，并把华为推送令牌 `POST /api/app/device`。
4. 点开一条通知会进入提醒页。提醒页是推送收件箱：服务器的 `GET /api/app/inbox`，再加上这台手机收到、尚未出现在服务器列表里的通知。这一期不是网站上的待办管理器，不能把提醒标成完成。

设置里可以改地址、更换令牌、发送测试推送、解除配对。解除配对只清本机令牌和收件箱缓存。要让服务器停止认这个设备，在 life 里轮换应用令牌。

## 三个页面

1. **黄金**：`GET /api/app/gold`。下拉刷新。请求失败会显示错误，不会显示成空仓。
2. **股票**：`GET /api/app/stocks`。未配置、同步失败、真正的空仓分开显示。请求失败同样不是空仓。
3. **提醒**：收件箱。进入前台或每 30 秒刷新。同步失败时保留已经缓存的消息，并显示错误。

## 预览

配对页和设置里有「预览示例数据」，默认关闭。打开后只显示标成示例的数据，不连接 life，也不当成真实持仓或推送。

## 证书和明文地址

线上是 HTTPS，端口是 88，不是 443。应用使用系统证书校验。代码里没有关闭校验，也没有自定义“信任所有证书”的逻辑。

如果手机提示证书不受信任，把站点证书或签发它的 CA 安装到手机的受信任凭据里。不要在工程里跳过校验。

内网地址 `http://10.0.0.3:88` 是明文 HTTP。工程允许明文，只为了这个可选地址。

## 这一期不做

网站用户名密码登录、会话 Cookie、待办的完成和筛选、笔记抽取、电话号码、账单对账、债务规划、网格下单、IB 下单和撤单、在 App 里填写华为密钥。
