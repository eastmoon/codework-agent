# 語意編程文件

本目錄存放語意編程的概念文件、各應用領域的延伸文件、原則字典，以及生成三層文獻所用的提示詞預案。本文說明各文件的職責、彼此的依據關係與產製流程；各文件的內容以其本身為準。

---

## 01　文件結構

```text
semantic-programming.md                 語意編程概念主文件
├─ semantic-programming-with-*.md       延伸文件：應用領域的定義與設計理由
├─ principles-dictionary-for-*.md       原則字典：依學科整理的原則與知識條目
│   ├─ constitution/*-domain.md         憲章的生成描述（提示詞預案）
│   └─ knowledge/*-domain.md            知識的生成描述（提示詞預案）
└─ guidance/*.md                        指導文件：以延伸文件為基礎的描述範本
    ├─ guideline/                       指南的生成描述（提示詞預案）
    └─ convention/                      規約的生成描述（提示詞預案）
              ↓ 生成並收錄
plugins/agentic-engineering/memory/     預存文獻，供專案勾選
```

樹狀結構表示依據關係，不是目錄層級：`constitution/`、`knowledge/`、`guidance/`、`guideline/`、`convention/` 皆為本目錄的子目錄。

| 文件 | 職責 | 現有文件 |
|---|---|---|
| `semantic-programming.md` | 方法本身：三層文獻的結構、流向、產出階段、延伸方式與知識文件；範例以撰寫程式說明 | [語意編程](semantic-programming.md) |
| `semantic-programming-with-<領域>.md` | 應用領域的五個項目、方向的組合方式、產出階段、檢核方式與待補的憲章與知識 | [程式設計](semantic-programming-with-program-design.md)、[使用者介面設計](semantic-programming-with-ui-design.md)、[規格驅動文件](semantic-programming-with-specification-driven-document.md) |
| `principles-dictionary-for-<學科>.md` | 逐條標示原則或知識、強度、學科歸屬與衝突仲裁 | [電腦科學](principles-dictionary-for-computer-science.md)、[人機互動設計](principles-dictionary-for-hci-design.md) |
| `constitution/<學科>-domain.md` | 以字典中一個學科類型為原則的條目，組成憲章的生成描述 | 如 `constitution/coding-domain.md` |
| `knowledge/<學科>-domain.md` | 以字典中一個學科類型為知識的條目，組成知識的生成描述 | 如 `knowledge/coding-domain.md` |
| `guidance/<領域>.md` | 各指南與規約的描述範本、來源角色、憲章條目分配與組合檢查 | [程式設計指導](guidance/program-design.md)、[使用者介面設計指導](guidance/user-interface-design.md)、[規格驅動文件指導](guidance/specification-driven-document.md) |
| `guideline/` | 依指導文件填寫的指南生成描述，每個章節生成一份指南；程式設計為一種語言一份檔案，規格驅動文件為一種指南類型一份檔案，檔名為 `specification-<指南類型>.md`，每個方向一個章節 | [Python](guideline/python.md)：語言範式指南（原型、標準、嚴謹）與程式摘要指南<br>[TypeScript](guideline/typescript.md)、[C++](guideline/cpp.md)、[Rust](guideline/rust.md)、[C#](guideline/csharp.md)：同上<br>規格驅動文件：[需求](guideline/specification-requirements.md)、[架構](guideline/specification-architecture.md)、[關聯式資料建模](guideline/specification-relational-data-modeling.md)、[NoSQL 資料建模](guideline/specification-nosql-data-modeling.md)、[模組微型規格](guideline/specification-module-micro-spec.md)、[API](guideline/specification-api.md)、[CLI](guideline/specification-cli.md)、[事件契約](guideline/specification-event-contract.md)、[任務拆解](guideline/specification-task-breakdown.md) |
| `convention/` | 依指導文件填寫的規約生成描述，一個情境一份檔案，規格書的三種需求撰寫方法合為一份；程式設計的檔名為 `<語言>-framework-<框架>.md`，規格驅動文件的檔名以 `specification-` 開頭 | 框架規約：<br>Python：[Click](convention/python-framework-click.md)、[FastAPI](convention/python-framework-fastapi.md)<br>TypeScript：[Angular](convention/typescript-framework-angular.md)、[React](convention/typescript-framework-react.md)、[Vue](convention/typescript-framework-vue.md)<br>C++：[CLI11](convention/cpp-framework-cli11.md)、[Drogon](convention/cpp-framework-drogon.md)<br>Rust：[Actix Web](convention/rust-framework-actix-web.md)、[clap](convention/rust-framework-clap.md)<br>C#：[ASP.NET Core Web API](convention/csharp-framework-dotnet-core-webapi.md)<br>規格驅動文件：[Gherkin](convention/specification-requirements-gherkin.md)、[規格書（Agile BDD、Use Case、RFC）](convention/specification-requirements-markdown.md)、[軟體架構藍圖](convention/specification-architecture-blueprint.md)、[契約清單](convention/specification-architecture-contract-list.md)、[MADR](convention/specification-adr-madr.md)、[Nygard](convention/specification-adr-nygard.md)、[關聯式儲存規格](convention/specification-relational-schema.md)、[快取規格](convention/specification-key-value-cache.md)、[微型規格](convention/specification-module-micro-spec.md)、[OpenAPI 3.1](convention/specification-api-openapi.md)、[JSON Schema](convention/specification-api-json-schema.md)、[gRPC](convention/specification-api-grpc.md)、[GraphQL](convention/specification-api-graphql.md)、[AsyncAPI 3.0](convention/specification-event-asyncapi.md)、[CLI 契約](convention/specification-cli-markdown.md)、[錯誤碼與 CLI Exit Code](convention/specification-error-code.md)、[GraphQL 錯誤碼](convention/specification-error-code-graphql.md)、[AI 契約](convention/specification-ai-contract.md)、[消費對應](convention/specification-consumption-mapping.md)、[介面規格](convention/specification-ui-markdown.md)、[任務清單](convention/specification-task-list.md) |

+ 主文件不列出延伸文件；新增應用領域時不需修改主文件，以檔名前綴 `semantic-programming-with-` 查找。
+ 延伸文件說明領域定義與設計理由，指導文件只提供描述範本與組合規則，兩者不重述彼此的內容。
+ [軟體架構指標設計原則](software-architecture-indicator-design-constitution.md)為獨立撰寫的憲章，不由原則字典產生，尚未納入本流程。

---

## 02　兩種預案

「預案」有兩種，位置與用途不同：

| 項目 | 提示詞預案 | 預存文獻 |
|---|---|---|
| 位置 | `docs/constitution/`、`docs/knowledge/`、`docs/guideline/`、`docs/convention/` | `plugins/agentic-engineering/memory/` |
| 內容 | 交給生成工作流的描述 | 生成並審閱後的憲章、知識、指南與規約 |
| 產生方式 | 依原則字典或指導文件撰寫 | 以本地技能 `/wf-preset-agentic-engineering-memory` 收錄 |
| 使用者 | 本 repo 的生成工作流 | 專案的三層文獻工作流，依定義勾選複製 |

+ 憲章與知識的生成描述，檔名以 `-domain.md` 結尾，並於第一個一級標題之前寫明 `+ 領域 : <學科名稱>`；收錄預存時以此對應預存目錄的領域欄。
+ 指南的生成描述可於第一個一級標題之前寫明 `+ 領域 : <名稱>`，對應方式相同；未寫明時收錄的指南為未分類。
+ 預存的種類有憲章、知識、指南與規約，見[預存目錄](../plugins/agentic-engineering/memory/catalog.md)；預存指南與規約依其 `+ 依據 :` 行記錄依賴，複製時一併帶入。
+ 規約綁定情境，實務上最常在專案中依設計需要重新產生；預存規約仍有必要，為同一方向提供一份標準，如[使用者介面設計](semantic-programming-with-ui-design.md)的《普普風樣式規約》。
+ 收錄預存後，遞增插件 `plugin.json` 的版本再提交。

---

## 03　原則字典與應用領域

原則字典依學科整理，延伸文件依應用領域整理，兩者是多對多的關係：

| 應用領域 | 使用的原則 | 使用的知識 |
|---|---|---|
| 程式設計 | 軟體設計（SD）、程式編寫（CW）、程式摘要（SM）、軟體分析（SA-5.3） | 軟體工程（SE）、程式編寫中類型為知識的條目 |
| 使用者介面設計 | 人機互動與傳播設計（HCI）、使用者介面工程（UIE） | 人機互動與傳播設計、使用者介面工程；插槽類別由指導文件定義 |

+ 字典維持廣泛，使組合指南與規約時有較多參考來源；但只有類型為原則的條目能成為要求。字典沒有原則可依據的要求，先列於延伸文件的待補憲章與知識，再回補字典。
+ 對應關係記錄於兩處：生成文獻用到的條目，見指導文件的憲章條目分配；產出階段用到的條目，見延伸文件 04。
+ 專案依指導文件選用憲章。選用全部憲章時，與領域無關的「必須」條目也會成為強制約束。

---

## 04　產製流程

```mermaid
flowchart LR
    M["主文件"] --> E["延伸文件"]
    D["原則字典"] --> E
    D --> CK["憲章與知識的生成描述"]
    E --> G["指導文件"]
    G --> P["指南與規約的生成描述"]
    CK --> T["試跑生成"]
    P --> T
    T --> S["收錄預存"] --> U["專案選用"] --> C["編程技能產出"]
    T -. 範本缺口 .-> G
    E -. 待補的憲章與知識 .-> D
    C -. 實踐回饋 .-> E
    C -. 實踐回饋 .-> G
```

| 步驟 | 產出 | 執行方式 |
|---|---|---|
| 1. 原則字典 | `principles-dictionary-for-*.md` | `/wf-semantic-document-of-principles-dictionary` |
| 2. 憲章與知識的生成描述 | `constitution/`、`knowledge/` | 依字典的學科撰寫 |
| 3. 延伸文件 | `semantic-programming-with-*.md` | `/wf-semantic-document-of-extended-design`，依應用概念文件回答主文件 05 的五個項目 |
| 4. 指導文件 | `guidance/*.md` | 同上，延伸文件審閱完畢後，以其為基礎撰寫描述範本 |
| 5. 指南與規約的生成描述 | `guideline/`、`convention/` | 指南以 `/wf-create-guideline-prompt` 依指導文件的描述範本產生；規約以 `/wf-create-convention-prompt` 依描述範本產生，第三方依賴的版本、資安公告與框架機制經查證後寫入 |
| 6. 試跑生成 | 本 repo `.claude/memory/` 下的文獻（不納入版本控管） | `wf-constitution`、`wf-knowledge`、`wf-guideline`、`wf-convention` |
| 7. 收錄預存 | `plugins/agentic-engineering/memory/` | `/wf-preset-agentic-engineering-memory` |
| 8. 專案選用 | 專案的 `.claude/memory/` | 三層文獻工作流的預存選用 |
| 9. 依文獻產出 | 虛擬碼、程式碼與測試檔等 | 編程技能，預計實作於 `coding-agent`、`software-design` 插件 |

流程不是單向的，下列回饋使缺口回到產生它的文件：

+ 試跑找出的範本缺口，回到指導文件修正後重新試跑。
+ 延伸文件列出的待補憲章與知識，回補原則字典，再重新產生憲章的生成描述。
+ 編程技能的產出是最終的驗證，其結果回饋延伸文件與指導文件。`coding-agent`、`software-design` 插件目前只有規則檔，實作前無法做端到端的驗證，延伸文件的運作細則以其實作為準。

延伸文件與指導文件由延伸文件技能各自產出草稿，經審閱完畢才寫入。待補憲章與知識的回補，由延伸文件技能列出回補計畫，經同意後產生增補來源，再交給原則字典技能整理與審閱；技能不直接修改字典。試跑找出的範本缺口，目前仍以對話逐項確認，尚未技能化；技能化時同樣須保留審查與修訂的流程：先產出草稿與修訂建議，經審閱確認後才寫入文件。

---

## 05　偏誤的控制

指導文件的組合方案由模型撰寫，常見的偏誤與對應的控制如下：

| 偏誤 | 例子 | 控制 |
|---|---|---|
| 以模型的記憶補足事實 | 框架版本的差異 | 會隨時間改變的外部事實列於生成總結供查證 |
| 將實務寫成規則 | 來源文件的風險分級寫成固定規則 | 每個陳述追溯至原則或主文件；運作細則標明以實作為準 |
| 放寬上層的要求 | 規模規約的小區間寫成「不拆分」 | 條目只能維持或加嚴；試跑後逐項核對 |
| 規則只寫在指導文件 | 生成技能只看得到單一描述 | 撰寫規則寫入每份描述範本 |
| 舊版內容原樣沿用 | 重新生成時保留不符合描述的舊插槽 | 描述要求舊版的條目逐項對照，不符合者改寫或移除 |

文獻生成後須經負責人員確認才成為依據（主文件 02）。

### 現況缺口

目前沒有列管的缺口。
