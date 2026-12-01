# 持仓

原生鸿蒙应用，登录后直接读取 [life](https://life.36xt.com:88/) 上已经在跑的数据。手机不访问 `C:\code`，也不再通过电脑上的 gold_cbot 网关。

第一期只读：黄金报价和未平仓、IBKR 股票持仓、待办提醒。不能下单、改设置、完成提醒或删除数据。

## 用 DevEco 打开

1. 安装支持 HarmonyOS NEXT 的 DevEco Studio。工程按 API 12（`5.0.0(12)`）编写。若本机 SDK 版本不同，改 `build-profile.json5` 里的 `compatibleSdkVersion` 和 `targetSdkVersion`。
2. 用 DevEco 打开本目录（`C:\\code\\harmonylife`）。
3. 同步依赖后，用调试签名安装到手机或模拟器。

默认地址是 `https://life.36xt.com:88`。账号就是 life 网站的登录账号，密码只用于当次登录，不会写进仓库，也不会保存在手机里。

同一内网时，可以在登录页或设置里把地址改成 `http://10.0.0.3:88`。那是 life 的内网入口，源码在 `C:\code\life`。

## 登录和会话

除登录状态外，接口都要带 life 的会话。

- `GET /api/auth/status`
- `POST /api/auth/login`，请求体 `{ "username", "password", "remember_me" }`
- 成功后保存响应里的 `lifehub_session` Cookie，之后的请求带上 `Cookie` 和 `Authorization: Bearer`
- 勾选「记住登录」时，Cookie 会留在应用沙箱里；不勾选则只在本次运行有效
- 数据接口返回 401 时回到登录页
- `POST /api/auth/logout` 用于退出

网站还没初始化管理员时，应用会提示先在电脑上完成初始化，不会在手机上创建账号。

## 四个页面

底部四个标签：

1. **黄金**：`GET /api/ctrader/market/status` 的 `quotes` 和连接状态，加上 `GET /api/ctrader/deals?limit=5000`。未平仓是 `trades` 里 `status === "open"`，或 `open_volume > 0`。下拉刷新。接口失败会显示错误，不会显示成空仓。
2. **股票**：`GET /api/ibkr/overview`。顶部是净值、现金、股票市值、当日涨跌、未实现盈亏。列表是品种、方向、数量、现价、市值、成本、未实现盈亏和币种。`summary.configured === false` 显示未配置；同步失败和真正的空仓分开显示。
3. **提醒**：`GET /api/dashboard` 的 `reminders_summary`，以及 `GET /api/reminders?status=pending`。也可以看全部或已完成。进入前台或每 30 秒刷新。逾期和今天到期会标出来。第一期不能把提醒标成完成。
4. **助手消息**：空状态，写明稍后接入。没有示例消息，也不需要电脑上常驻网关。

设置里可以改 API 地址、看当前用户、退出登录。

## 预览

登录页有「预览示例界面」，设置里也有开关，默认关闭。打开后只显示标成示例的数据，用来在没有账号时看布局。

## 证书和明文地址

线上是 HTTPS，端口是 88，不是 443。应用使用系统证书校验，代码里没有关闭校验。

如果手机提示证书不受信任，把站点证书或签发它的 CA 安装到手机的受信任凭据里，不要在工程里全局跳过校验。

内网地址 `http://10.0.0.3:88` 是明文 HTTP。工程允许明文，只为了这个可选地址。

## 这一期不做

笔记抽取、电话号码、账单对账、债务规划、网格下单、IB 下单和撤单、OAuth 配置、系统设置和密钥、清空数据。
