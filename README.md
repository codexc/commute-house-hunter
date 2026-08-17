# commute-house-hunter · 通勤找房决策助手

一个面向**购房者与房产经纪人**的 AI 找房 Skill：输入公司地址与通勤约束，自动完成「真实房源搜索 → 通勤实测 → 多维优劣对比 → 生成可视化决策页」全流程，帮助用户做出决策，而不是只给一串房源链接。

> 基于 WorkBuddy Skill 规范构建，依赖贝壳找房 CLI 与腾讯地图能力。

## 核心能力

- **通勤实测**：用腾讯地图 transit 路线接口逐套房源实测通勤时长（步行 + 乘车分段），不靠直线距离估算
- **真实房源**：贝壳找房挂牌房源搜索，支持城市/户型/总价/面积等条件
- **多维决策数据**：每个小区一次带回 15+ 决策维度——对口小学、交通/医疗/教育/商业配套、嫌恶设施、小区优缺点、挂牌/成交均价、成交周期、在售套数
- **透明评分**：通勤 40% + 价格 20% + 房子 15% + 学区 10% + 配套 10% + 风险 5% 的加权评分，规则全透明
- **可视化决策页**：生成单文件 HTML——交互地图（公司旗帜 + 小区编号图钉 + 点击切换真实通勤线路）、通勤明细、15 维优劣对比表、评分卡

## 目录结构

```
commute-house-hunter/
├── install.sh                   # 一键安装脚本（beike CLI + skill + 依赖检查 + Key 引导）
├── SKILL.md                     # Skill 主文件：路由 + 统一流程（角色、流水线、常见坑、安全合规）
├── scripts/                     # 自带运行依赖（无需额外安装其他 skill）
│   ├── tmap_client.py           #   腾讯地图 TmapClient（地理编码/通勤路线/POI）
│   ├── tempkey-guide.md         #   腾讯地图临时体验 Key 申请引导（有效期 1 年）
│   ├── send_code.py             #   发送短信验证码
│   ├── create_key.py            #   创建/获取 Key
│   ├── supplement_key.py        #   补额选择
│   └── save_config.py           #   持久化 Key
└── references/
    ├── workflow.md              # 分步操作手册（需求收集 → 搜房 → 通勤实测 → 决策页生成）
    ├── report-template.md       # 决策页规范：数据收集映射、评分规则、report JSON 结构
    ├── report-template.html     # 决策页 HTML 模板（占位符 __KEY__ / __TITLE__ / __REPORT_JSON__）
    └── examples.md              # 使用示例与话术
```

## 安装（一键）

```bash
git clone https://github.com/codexc/commute-house-hunter.git
cd commute-house-hunter
bash install.sh
```

脚本会自动完成：
1. 安装 `beike` CLI（贝壳官方脚本）
2. 复制 skill 到 `~/.workbuddy/skills/commute-house-hunter/`
3. 检查 Python 3.10+ 与 `requests`（缺失自动装）
4. 检查腾讯地图 Key，缺失时提示申请方式

## Key 配置（两种 Key，缺一不可）

skill 全程零 Key 也可安装，但**实际查询前需要两个 Key**，缺失时 AI 会引导你配置：

| Key | 用途 | 获取方式 |
|---|---|---|
| 贝壳 API Key | 房源搜索、小区详情、价格数据 | 访问 https://building.ke.com/?action=get-key 获取，执行 `beike auth <KEY> --save` |
| 腾讯地图 Key | 地理编码、通勤路线、POI 配套 | **免费**：对话中让 AI 引导申请 AI 场景临时体验 Key（手机号 + 短信验证码，有效期 1 年，PV=5000/天）；或自行申请正式 WebService Key |

> 临时体验 Key 由腾讯位置服务官方提供，走手机号验证，不涉及付费。申请流程详见 `scripts/tempkey-guide.md`。

## 快速开始

以「西二旗上班 · 400 万内两居 · 地铁 45 分钟内」为例：

1. 对话中说出需求：**"我在西二旗上班，预算 400 万想买两居，通勤 45 分钟内，帮我找找"**
2. Skill 自动执行：
   - 贝壳搜索北京符合条件的在售两居 → 取小区经纬度
   - 腾讯地图逐小区实测 transit 通勤（含步行/乘车分段）
   - 收集各小区决策维度数据（学区/配套/均价/嫌恶设施…）
   - 透明评分 + 生成决策页
3. 交付单文件 HTML 决策页：地图、通勤明细、优劣对比、评分卡

## 安全说明

- 仓库内**不含任何 API Key**：HTML 模板使用 `__KEY__` 占位符，运行时注入
- 本机使用前需自行配置 `beike` CLI 鉴权与腾讯地图 Key（详见 `SKILL.md` §1）
- 生成的决策页若含明文 Key，仅限本地/内网使用，公网发布请参考腾讯官方 Key 代理方案

## License

MIT
