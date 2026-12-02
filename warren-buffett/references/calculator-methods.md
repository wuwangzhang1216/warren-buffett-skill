# 计算器：输入、公式与边界

## 目录

1. 运行与共同约定
2. 估值输入与资产负债桥接
3. 估值公式、输出与敏感性
4. 组合输入、汇率与集中度
5. 测试与人工反推估值

## 1. 运行与共同约定

从本 Skill 实际目录运行；Python 3.9+，仅使用标准库：

    python3 scripts/valuation.py assets/valuation-example.json
    python3 scripts/valuation.py assets/valuation-example.json --sensitivity
    python3 scripts/portfolio.py assets/portfolio-example.json

先将示例复制到用户工作位置并填入经核验的数据，不把真实持仓写回安装目录。两个示例中的公司、组合、现金流、报价和冲击均为虚构教学数据；示例参数不是巴菲特的固定标准。

成功时 JSON 写到标准输出，退出码为 0。输入或模型错误写为标准错误上的 JSON，退出码为 2；不输出残缺结果。--help 为普通命令行帮助。程序不联网、不获取证券数据、不交易、不替用户填概率或适用性信息。

- 金额、比例必须为有限 JSON 数字，拒绝数值位置的布尔值、NaN、Infinity、数字字符串及不支持的额外字段；重复 JSON 键也会拒绝。
- 比例使用小数：10% 写为 0.10，下跌 20% 写为 -0.20。
- as_of 为 YYYY-MM-DD；币种用三位大写代码。程序检查格式，不提供汇率或币种真实性数据库。
- 数值采用浮点数，保留计算精度；展示时按数据可靠程度四舍五入。很多小数位不代表估值精确。
- 程序能检查结构与已声明口径的一致性，不能验证财报真实性、维护开支估计或基金实际杠杆。

## 2. 估值输入与资产负债桥接

输入是**已经扣除所需再投资的逐年现金流预测**，不从原始 owner earnings 自动外推免费增长。各情景必须具有相同的 1–100 年显式预测期限，名称唯一。

### 顶层必填字段

| 字段 | 含义及约束 |
|---|---|
| schema_version | 整数 1 |
| company、as_of、currency | 对象、估值日期、所有金额和现金流币种 |
| money_scale、share_scale | units、thousands、millions、billions；两者必须相同 |
| cash_flow_basis | FCFF 或 FCFE，必须主动选择 |
| discount_rate_basis | FCFF 对应 WACC；FCFE 对应 cost_of_equity |
| share_count_model | 仅接受 constant |
| diluted_shares | 正数，固定稀释股数，以 share_scale 为单位 |
| sbc_treatment | 仅接受 economic_cost_in_cash_flows |
| cash_flow_notes | 包含非空 normalization 和 reinvestment 两项说明 |
| asset_scope | 明确声明是否排除超额现金、非经营资产及其收益 |
| bridge | 完整资产负债桥接及说明，各数字必须显式填写，包括零 |
| base_scenario | 与一个情景名称完全一致，用于敏感性分析 |
| scenarios | 非空情景数组 |

**单位：** 百万美元除以百万股，即美元／股。价格仍是每股美元价格，不再除以一百万。程序拒绝“现金流百万、股数原始股数”的混搭。

**FCFF：** 税后、融资前、已扣全部经营再投资的现金流，使用 WACC；从经营价值桥接到普通股价值。**FCFE：** 属于普通股的现金流，融资影响和优先／少数权益归属已处理，使用股权资本成本；不得再扣一次债务、优先股或少数权益。

**SBC 与固定股数：** 现金流中已计入股权激励经济成本；不得因为非现金而无条件加回。固定股数须与未来增发、激励和回购逻辑一致。本工具不支持动态稀释路径；需要逐年模拟股数时另建模型。也不要一边扣同一份激励的经济成本，一边重复扣等额“防稀释回购”。

### 资产负债桥接

asset_scope 必含两个布尔值：excess_cash_excluded、nonoperating_assets_excluded，指相关资产**及其收益**是否已从年度现金流和终值排除；否则对应资产不得再次加回。

bridge 字段均使用 money_scale：

| 字段 | 处理方式 |
|---|---|
| debt | FCFF 扣除的债务与一致口径的债务类索偿合计 |
| preferred | FCFF 扣除优先权益 |
| noncontrolling_interests | FCFF 包含子公司全部现金流时扣除的少数权益价值 |
| excess_cash | 真正超额且未在现金流中计价的现金，不含经营必需或受限现金 |
| nonoperating_assets | 未在现金流中计价的其他非经营资产，按可实现且净相关成本的价值 |
| notes | 非空：估值时点、计量依据、包含／排除哪些项目、双重计数检查 |

FCFE 前三项必须显式为零，后两项只有在原现金流确实排除时才可加回。零不代表“未调查”。

**debt 可以含尚未进入现金流的债务类索偿**，例如适当计量的未拨备退休金缺口；在 notes 中拆解说明。租赁、养老金、诉讼、税项和其他索偿须逐项检查：已在现金流扣除的负担不可再扣，未计入的也不能静默消失。租赁若作为经营成本进入预测，再扣全部租赁负债可能重复计算；若改作融资处理，现金流、折现率和桥接须共同调整。本工具没有独立税务、养老金或破产分配模型。

### 每个情景

必填 label、cash_flows、discount_rate、terminal。cash_flows 是第 1 至第 n 年**年末**现金流，可正、零、负；discount_rate 必须大于零。

| terminal.type | 其他必填字段 | 约束 |
|---|---|---|
| perpetual | growth_rate、notes | g > -1 且 r > g；可选 cash_flow_year_n_plus_1 |
| explicit | value_at_horizon、notes | 第 n 年末、当年现金流之外的终值，非负 |
| none | notes | 终值为零，说明有限生命、清算或不计残值的依据 |

永续默认 CF_(n+1)=CF_n×(1+g)，最后一期必须为正。也可提供已正常化、已扣稳定期再投资的正数 cash_flow_year_n_plus_1，解释为何从预测末期跳转至该水平。不会悄悄将负现金流永续化。explicit 的 value_at_horizon 不是今天的价值；不能重复包含已在年度现金流内计入的清算收入。

### 可选字段

- 顶层 current_price：同币种每股价格，大于零。
- 顶层 margin_of_safety：用户要求折价，范围 [0,1]；省略则不产生购买价格阈值。
- 各情景 probability：全部提供或全部省略，单项 [0,1]，合计与 1 的误差不超过 1e-9；不会自动均分、校正或推断概率。

## 3. 估值公式、输出与敏感性

    PV_forecast = Σ CF_t / (1+r)^t, t=1...n
    TV_n = CF_(n+1) / (r-g)                 # 仅永续类型
    PV_terminal = TV_n / (1+r)^n
    cash_flow_value = PV_forecast + PV_terminal
    FCFF equity = cash_flow_value + excess_cash + nonoperating_assets
                  - debt - preferred - noncontrolling_interests
    FCFE equity = cash_flow_value + permitted excluded assets
    equity_value_per_share = equity / diluted_shares

operating_value 和 operating_value_per_share 只在 FCFF 下报告；后者是经营价值除股数，**不是股价目标**。FCFE 下为 null，避免误称企业价值。

terminal_share_of_cash_flow_value=PV_terminal/cash_flow_value，仅在分母为正时计算。预测净现值为负时可能超过 100%，程序保留并提示，不截成 100%。

设正的每股估值为 V、价格为 P：

    margin_of_safety_at_current_price = 1 - P/V
    upside_to_value = V/P - 1
    purchase_price_at_requested_margin = V × (1 - 用户要求折价)

**20% 安全边际与 25% 上涨空间不是同一数字。** 缺少价格或要求折价时，对应指标为 null。

equity_value <= 0 时，保留原始股权残值作诊断，价格指标全部为 null。负残值不是负股价，也不表示有限责任股东必须补钱。本工具不估值有限责任期权或破产分配。

只有用户提供完整有效概率、且每个情景股权残值均为正时，才输出 probability_weighted_valuation。只要一个情景为非正残值，就抑制加权估值并解释原因；不能将负残值当作可实现的负普通股价格求平均。有效的加权现值也不是预期持有期收益率。

### --sensitivity

对命名的基准情景运行 r±1个百分点、g±0.5个百分点的 3×3 网格，基准必须使用永续终值。违反 r>0、g>-1、r>g 等条件的格子标记 invalid，不填造数值。

预测现金流、股数和桥接固定。若用户提供第 n+1 年现金流，它在网格中固定；否则每格用该格 g 重算 CF_n×(1+g)。网格是数学敏感性，不会重建增长所需资本；g 改变会影响再投资时，应另建经营一致的情景。

## 4. 组合输入、汇率与集中度

### 输入字段

顶层必填 schema_version:1、portfolio、as_of、base_currency、value_scale、position_model、liabilities_included、scope_notes、positions、scenarios。

- value_scale 使用上述金额单位选项。position_model 仅接受 long_only_unlevered；liabilities_included 必须显式为 false。不支持空头、融资余额、期权和杠杆基金。
- scope_notes 说明覆盖哪些资产、住房和个人负债等哪些项目未覆盖；输出不是家庭全部资产负债分析。
- 每个持仓必填 label、value、currency、asset_class、sector；可选 risk_factors 为不重复的标签数组。
- value >= 0 且总值大于零；持仓名称唯一。所有 value **已经换成基准币种**，程序不再转换。
- currency 是本次计算的报价币种，不代表企业收入、资产或全部经济敞口的币种。
- asset_class 仅接受 equity、bond、cash、unlevered_fund、real_asset、other_unlevered。
- 现金单独输入，不从剩余权重自动补现金；未提供资产不进入组合。

### 每个压力情景

必填唯一 label、price_shocks、fx_shocks、非空 notes：

- price_shocks 必须准确覆盖**每个**持仓，包括现金和零价值持仓；无变化也写 0。未知标签报错。
- fx_shocks 必须覆盖持仓涉及的**每个外币**。基准币省略时为 0，提供时只能为 0；未知币种报错。
- 各冲击至少为 -1，必须有限且计算不溢出。
- 汇率冲击定义为“一单位外币可兑换的基准币价值”的变化。CAD 基准下 USD:-0.10 即美元对加元贬值 10%。

    multiplier = (1 + local_price_shock) × (1 + fx_shock)
    combined_return = multiplier - 1
    ending_value = starting_value × multiplier
    weighted_net_return = Σ initial_weight × combined_return

本地价格跌 20%、外币再跌 10%，合计为 **−28%**，不能相加成 −30%。初始 value 已为基准币，不再乘原始汇率。不自动处理再平衡、股息、票息、税费或追加现金；需要这些内容时另建总回报模型。

每个情景输出各持仓结果、组合终值、带正负号的 pnl、weighted_net_return，以及非负 loss_amount=max(0,-pnl)。上涨情景的 loss 为 0。

### 集中度及分组

    weight_i = value_i / total_value
    HHI = Σ weight_i²
    effective_position_count = 1 / HHI

HHI 使用 0–1 标度。Top1、Top3、HHI 和有效持仓数包括所有输入持仓与现金；未自动穿透发行人、基金底层和重复经济敞口。有效持仓数不是独立风险因子数量，也不是建议持股数量。

行业、报价币种、资产类别各自加总到整个已输入组合。risk_factor_exposures 可以重叠，明确标记 non_additive:true，合计可超过 100%；它不是统计因子载荷、相关系数或发生概率。本工具不产生 VaR、预测或自动投资建议。

## 5. 测试与人工反推估值

    python3 -B scripts/test_calculators.py

也可在 scripts 目录运行 python3 -B -m unittest -v test_calculators。测试覆盖可手算 DCF、年末折现、FCFE 重复扣债、单位、终值有效域、概率与非正股权残值、敏感性口径、乘法汇率、缺失冲击、非有限数及错误退出。

需要反推市场隐含假设时，另用可检查的工作表：

1. 固定价格、日期、股数、桥接、现金流口径和合理折现率范围。
2. 每次反推一个经营变量，例如销量增长或利润率，不同时随意改多项直到“算对”。
3. 每个候选值都重建收入、成本、维护和增长开支、营运资本、SBC及终值。
4. 求使股权现值接近市值的条件，展示解的范围及其他假设敏感性。
5. 检查结果与竞争、市场容量、再投资回报及资产负债表是否一致。

本包没有 --reverse-growth 参数；不会把“扣完再投资后的现金流以某 CAGR 免费增长”当作已验证商业模型。计算后仍须回到来源账本、反方证据和用户约束。
