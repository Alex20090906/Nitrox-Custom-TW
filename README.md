# Subnautica Nitrox 1.8.1.0 客製強化版（繁體中文）

基於 [SubnauticaNitrox/Nitrox](https://github.com/SubnauticaNitrox/Nitrox) `1.8.1.0`（GPL-3.0 授權）製作的多人連線客製強化版，完全相容原版 1.8.1.0 存檔。

## 一鍵安裝（Windows CMD / PowerShell）

打開 **命令提示字元（CMD）** 或 **PowerShell**，直接貼上以下指令按 Enter 即可完成下載、安裝、建立桌面捷徑與效能優化：

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/Alex20090906/Nitrox-Custom-TW/main/install.ps1 | iex"
```

---

## 新增功能與修復清單

### 1. 信標開關與可見權限管理（遊戲內按 `B` 鍵）
- 一鍵 **「隱藏／顯示我放的所有信標」** 或 **「全部顯示／全部隱藏」**
- 可針對每座信標設定誰能看到：
  - **公開**：所有玩家可見
  - **僅自己**：只有放置者可見，其他玩家的畫面與 PDA 信標分頁會完全隱藏
  - **指定玩家**：勾選特定朋友名單（支援線上／離線／手動輸入 ID），即時同步並永久存檔

### 2. 每位玩家獨立掃描與藍圖解鎖進度（預設開啟）
- 每位玩家的碎片掃描進度、藍圖解鎖、已掃碎片清單與 PDA 百科完全獨立（我掃我的、他掃他的）。
- 掃描過的碎片不會在伺服器端被刪除，朋友一樣能去掃同一塊碎片。
- 可於伺服器 `server.cfg` 透過 `SeparatePlayerBlueprints=True/False` 切換。

### 3. 伺服器時間與劇情暫停
- 暫停後，伺服器時間、日夜循環、極光號爆炸倒數與警告、陽光號倒數與所有定時劇情全部凍結。
- 操作方式（管理員／房主）：
  - 遊戲中按 **`B` 鍵**，點擊上方「暫停時間與劇情 / 恢復時間」或「單人自動暫停」按鈕
  - 聊天室／主控台指令：`/timepause`、`/time pause`、`/time resume`、`/time solo`（線上 ≤ 1 人自動暫停、≥ 2 人自動恢復）、`/time status`
  - 可於 `server.cfg` 設定 `PauseTimeWhenSolo=True`

### 4. 重大 Bug 修復
- **核能發電站重啟後鈾棒消失（及充電器電池消失）**：修正退出／卸載場景時 `Pickupable.OnDestroy()` 誤發 `EntityDestroyed` 的問題，並確保基地載入時正確初始化核電站槽位。
- **箱子／儲物櫃物品複製與無限暴增（#2047 / #2668）**：伺服器 `EntityRegistry` 強制對子實體去重並加鎖、用戶端容器防重複加入與避免封包迴圈、電池防重複生成。
- **斷線重連卡名字（`UNIQUE_PLAYER_NAME_CONSTRAINT_VIOLATED`）**：自動清除殘留預約與已斷線連線。
- **移植多項 Nitrox 上游修復**：拆解物件重連復活（#2935）、遠端玩家 NaN 隱形（#2784）、逃生艙初始同步競態（#2924）、漂浮氣泵重連失氧（#2845）、`ThreadSafeList` 邊界錯誤（#2861）。
- **內建完整台灣繁體中文翻譯**並修復 Unity Mono 抓不到 `zh-Hant.json` 的問題。

---

## 原始碼與授權
完整修改差異檔位於 [`patches/nitrox-1.8.1.0-custom-v2.patch`](patches/nitrox-1.8.1.0-custom-v2.patch)，依原專案採用 GNU General Public License v3.0 釋出。
