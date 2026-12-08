# Unified Chat — Discord + Instagram

一個以 Discord 風格為靈感的跨平台訊息整合網站原型。

## 專案檔案

- `index.html`：可直接用瀏覽器開啟的前端原型，包含左側群組／私人訊息列表、平台篩選、搜尋、聊天視窗、訊息輸入與右側對話資訊。
- `database.sql`：PostgreSQL 資料庫結構，包含使用者、平台帳號、對話、成員、訊息、已讀狀態與同步游標。
- `config.json`：平台、介面與後端設定範例。
- `README.md`：本說明文件。

## 如何預覽

1. 解壓縮 ZIP。
2. 使用 Chrome、Edge 或 Firefox 開啟 `index.html`。
3. 點選左側 Discord／Instagram 篩選，切換群組或私人訊息。
4. 可搜尋對話、切換聊天室並輸入訊息。

目前是前端展示原型，對話內容為示範資料。輸入訊息只會加入目前瀏覽器頁面的展示對話，不會送到 Discord 或 Instagram。

## 真正連接平台前需要完成

### Discord
- 建立 Discord Developer Application。
- 設定 OAuth2 redirect URI、Bot 與必要權限。
- 由後端處理授權碼交換、Bot 事件／訊息接收與傳送。
- 只存取使用者已授權且 Bot 有權限的伺服器、頻道及訊息。

### Instagram
- 建立 Meta Developer App，依官方要求設定 Instagram Messaging API。
- 確認帳號類型、權限、審查及訊息互動資格。
- 建立並驗證 Webhook，安全處理存取權杖。
- Instagram API 不保證能讀取一般個人帳號的所有私訊；功能需以 Meta 當前政策與核准權限為準。

## 建議正式版架構

`Browser UI → Backend API → OAuth / Webhooks → Discord API & Meta Instagram Messaging API → PostgreSQL`

不要把 App Secret、Bot Token、Access Token 放進 `index.html` 或 `config.json`。正式部署應使用 HTTPS、伺服器端加密、權限檢查、Webhook 簽章驗證、錯誤重試與資料刪除流程。

## 資料庫

使用 PostgreSQL 14 或更新版本執行 `database.sql`。正式環境應再依需求加入 Row-Level Security、稽核紀錄、附件儲存與資料保留政策。

## 重要限制

本 ZIP 提供四個指定檔案與可操作的前端原型，不包含可直接登入平台的後端服務，也不宣稱已完成真實跨平台同步。Discord 與 Instagram 的可用能力均受官方 API、帳號資格、使用者授權及平台政策限制。
