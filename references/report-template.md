# 通勤找房决策页 · 模板与生成规范

本文件是 `commute-house-hunter` skill 的最终交付物规范：每次找房任务完成后，**必须**生成一份「通勤找房决策报告」HTML 页面（不是纯文字推荐），帮助用户/经纪人做买房决策。

## 一、产物定位

一份可分享、可打印的单页 HTML 报告，包含 4 个必选区块：

1. **地图区**（腾讯 JSAPI GL 底图）：公司目的地 + 各候选小区标记 + 当前选中房源的**真实通勤线路**（多段：步行/地铁/公交分段着色）
2. **通勤明细区**：每套房到公司的时长（取最短方案）、方案分段说明（步行→地铁 X 号线→换乘→步行）、票价、地铁站步行距离
3. **多维优劣对比区**：买房决策维度横向对比（价格力/房子力/学区/配套/风险/口碑）
4. **评分卡区**：透明加权评分 + 排序 + 决策建议（最推荐/次推荐/慎选）

辅助区块：需求快照、结论摘要、估算声明、下一步行动。

## 二、数据收集（决策维度 → 来源）

| 维度 | 数据 | 来源 |
|---|---|---|
| 通勤时长/线路/票价 | `direction(from, to, mode="transit", raw=True)` 的 `routes`（取 duration 最短方案，含 `steps[].mode/polyline/lines`） | TmapClient |
| 地铁步行距离 | search 返回「区位交通」中"距XX地铁站步行距离 X 米，步行约 X 分钟" | beike buy search |
| 总价/单价/户型/面积/楼龄/电梯 | search 返回「摘要信息」 | beike buy search |
| 挂牌均价/成交均价/成交周期/在售数 | resblock 详情「基本信息」 | beike buy detail -t resblock |
| 对口小学/所属学区 | resblock 详情 | 同上 |
| 周边配套评测（交通/医疗/教育/商业/公园等） | resblock 详情「周边配套概览/各项评测」 | 同上 |
| 嫌恶设施/小区优点/缺点/用户点评 | resblock 详情 | 同上 |

> 关键：决策数据几乎全部来自贝壳 resblock 详情（一次调用全带回），地图只补"通勤线路"。无需额外调 POI。

## 三、polyline 解压（后端 Python 做，前端只展示）

transit 的 route **没有顶层 polyline**，折线分散在 `steps` 各段：

- 步行段：`step["polyline"]` 是压缩一维数组（首点为真实经纬度，其后为差值 ×1e6）
- 乘车段（地铁/公交）：`step["lines"][0]["polyline"]`

```python
def decode_polyline(coors):
    """腾讯压缩 polyline 一维数组 → [[lat,lng], ...]"""
    if not coors or len(coors) < 2:
        return []
    pts = [[coors[0], coors[1]]]
    for i in range(2, len(coors) - 1, 2):
        lat = pts[-1][0] + coors[i] / 1_000_000.0
        lng = pts[-1][1] + coors[i + 1] / 1_000_000.0
        pts.append([round(lat, 6), round(lng, 6)])
    return pts
```

解压后存入 `house.route_steps[]`，每个 step：`{mode, text, duration, polyline: [[lat,lng],...]}`。`text` 从 step 原始字段拼（`lines[0].title` 线名、`lines[0].stations` 站序、步行 `direction` 方向）。

## 四、评分规则（透明、可解释，必须附规则说明）

各维度 0-100 分，加权综合。规则写进页面脚注，不装客观、只做参考排序：

| 维度 | 权重 | 规则 |
|---|---|---|
| 通勤 | 40% | 单程 ≤ 上限 = 100；每超上限 10% 减 15 分；无法测算 = 30 |
| 价格 | 20% | 单价/挂牌均价 ≤1.0 = 100；比值每 +0.1 减 10 分；每 -0.1 加 5 分（上限 100） |
| 房子 | 15% | 楼龄 ≤10 年 = 100，每 +5 年减 10；无电梯减 10；面积明显偏小减 5 |
| 学区 | 10% | 有对口小学 = 80 起；用户明确学区刚需时此维度权重升至 25%（通勤降至 25%）；无信息 = 60 |
| 配套 | 10% | 贝壳配套评测等级转分：优=100 / 良=80 / 中=60 / 差=40 |
| 风险 | 5% | 无嫌恶设施 = 100；每项扣 25，扣完为止 |

综合分 = Σ(维度分 × 权重)。同分时通勤短者优先。排序结果仅为规则辅助，最终需实地看房验证。

## 五、HTML 模板（生成时替换占位符）

使用下面这份模板（`report-template.html` 同级可另行保存），生成时做**字符串替换**（不要用 `.format()`，JSON 含花括号会冲突）：

- `__KEY__` → `TmapClient().key`（明文注入底图，生成后必须做 Key 安全检查，见 SKILL.md §8）
- `__TITLE__` → 报告标题（如"西二旗上班 · 400万内两居 · 地铁45分钟内"）
- `__REPORT_JSON__` → `json.dumps(report, ensure_ascii=False)`，report 结构见下

```python
report = {
  "generated_at": "...", "disclaimer": "通勤时长为地图路线估算，非实测，高峰可能有偏差；房源与价格为贝壳实时数据，交易前需经经纪人核验。",
  "snapshot": {"dest": "公司/学校", "mode": "公交/地铁", "limit": 45, "budget": "400万内", "layout": "两居", "city": "北京"},
  "dest": {"name": "西二旗(海淀)", "lat": 40.05552, "lng": 116.31679},
  "houses": [
    {
      "id": "101138219120", "name": "汽修一厂宿舍", "rb_id": "...",
      "price": "398万", "unit": "6.6万/㎡", "layout": "2室1厅", "area": "60㎡", "age": "1998", "elevator": True,
      "subway_walk": "距XX地铁站步行800米约12分钟",
      "link": "https://bj.ke.com/ershoufang/101138219120.html",
      "commute": {"min": 40, "dist_m": 22000, "price": "6元", "plan_count": 5,
                  "steps": [{"mode": "WALKING", "text": "步行1.6km至清河站", "dur": 25, "polyline": [[39.95,116.45],...]},
                            {"mode": "SUBWAY", "text": "13号线 清河→西二旗(1站)", "dur": 5, "polyline": [...]}]},
      "resblock": {"school": "XX小学(以当年划片为准)", "facilities": {"交通": "优", "医疗": "良", "教育": "优", "商业": "良"},
                   "hazards": ["无"], "pros": ["近地铁"], "cons": ["楼龄老"],
                   "avg_list": "5.9万/㎡", "avg_deal": "5.6万/㎡", "deal_cycle": "42天", "on_sale": 8},
      "score": {"total": 86, "dims": {"commute": 100, "price": 72, "house": 60, "school": 80, "facility": 90, "risk": 100}}
    }, ...
  ],
  "verdict": {"best": "汽修一厂宿舍（通勤40分钟达标，综合86分）", "watch": "超限但可关注的候选：...", "next": "先看户型图？还是放宽到50分钟？"}
}
```

**`score` 字段两种合法结构（模板 JS 的 `dimsOf(h)` 已兼容，勿改其一端）**：
- 嵌套：`{"total": 86, "dims": {"commute": 100, "price": 72, ...}}`（本规范推荐）
- 平铺：`{"commute": 100, "price": 72, "house": 60, "school": 80, "facility": 90, "risk": 100, "total": 86}`（维度键直接放顶层）

> ⚠️ **若评分卡区域空白/整页 JS 中断**：优先检查 `h.score.dims[k]` 取数是否与生成端结构一致 —— 模板用 `dimsOf(h)` 统一兼容两种结构，不要改回单写 `h.score.dims[k]`。
### 模板正文（独立文件）

完整模板保存在同目录 **`report-template.html`**（与本文档配套）。生成时：

1. 读 `report-template.html` 全文
2. 字符串替换三个占位符（不要用 `.format()`，JSON 含花括号会冲突）：
   - `__KEY__` → `TmapClient().key`
   - `__TITLE__` → 报告标题
   - `__REPORT_JSON__` → `json.dumps(report, ensure_ascii=False)`
3. 写入 `outputs/通勤找房决策报告_<目的地>_<日期>.html`

`report` 数据结构见本文档第五节；页面 JS 会自动渲染地图、线路、通勤明细、对比表与评分卡，无需改模板。