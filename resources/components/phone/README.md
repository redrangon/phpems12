# 手机端组件库（resources/components/phone）

## 分层规则

- `resources/components/base`：电脑端组件，以及电脑端、手机端都能直接复用的组件；当前不改动。
- `resources/components/phone`：手机端专用组件，按手机交互和尺寸重新实现，不直接复用桌面组件的 DOM/CSS。
- 组件写法沿用 `base`：`import {html, css} from 'lit'`、`class Xxx extends Pe.LitElement`、`static properties`、`static styles`、末尾 `Pe.define(...)`。
- 手机端组件可以依赖 `base/pe-icon.js` 的 `pe-icon`，但不要依赖桌面布局组件。

## 加载方式

```html
<script type="importmap">
{
  "imports": {
    "lit": "./resources/components/core/lit.min.js",
    "lit/directives/class-map.js": "./resources/components/core/lit.min.js",
    "lit/directives/unsafe-html.js": "./resources/components/core/lit.min.js"
  }
}
</script>
<script type="module" src="./resources/components/core/pe-core.js"></script>
<script type="module" src="./resources/components/base/pe-icon.js"></script>
<script type="module" src="./resources/components/module/phone.base.js"></script>
```

`Pe.dom.componentBase` 默认指向 `base/pe-`，因此 `Pe.dom.load('phone/pe-phone-tabbar.js')` 这类写法不会自动切到 phone 目录；现阶段建议直接按上面的模块地址加载，或在页面里显式设置 `Pe.dom.componentBase`。

组件预览页：`resources/components/phone/preview.html`，可直接访问 `http://127.0.0.1/compe12/resources/components/phone/preview.html`。

## 已落地组件

| 组件 | 替代的桌面形态 | 说明 |
| --- | --- | --- |
| `pe-phone-tabbar` | `pe-menu-horizontal` / 桌面顶部一级导航 | 底部固定、图标在上文字在下，支持 `items`、`active-index`、`href`、`badge`、`dot`，抛 `pe-select` |
| `pe-phone-header` | `pe-menu-horizontal` / `pe-breadcrumb` | 手机顶部栏：返回、标题/副标题、左侧/右侧/第二行插槽，默认右侧“更多”底部菜单，抛 `pe-back` / `pe-header-action` |
| `pe-phone-sheet` | `pe-modal` / `pe-drawer` / `pe-popup` | 底部弹层，遮罩关闭、打开时锁定页面滚动，抛 `pe-open` / `pe-close` |
| `pe-phone-pagination` | `pe-pagination` | 手机“加载更多”，不渲染页码和跳页，抛 `pe-load-more` |
| `pe-phone-tabs` / `pe-phone-tab-pane` | `pe-tabs` / `pe-tab-pane` | 手机横向滚动 Tabs，保留 `key` / `label` 语义，抛 `change`；`type="capsule"` 为胶囊滑块，`link-mode` 搭配 pane 的 `href` 用于链接跳转 |
| `pe-phone-table` | `pe-table` | 手机卡片表格，沿用 `columns` / `data` / `rowKey`，支持 `render` 列和 `selectable` |
| `pe-phone-picker` | `pe-select` / `pe-cascader` / `pe-dropdown` 的底层弹层 | 通用底部选择面板，支持单列、多列、多选、确认/取消 |
| `pe-phone-select` | `pe-select` | 单选/多选、清空、label/help/error，内部复用 picker |
| `pe-phone-cascader` | `pe-cascader` | 底部逐级下钻、面包屑返回、叶子提交、`change-on-select` |
| `pe-phone-dropdown` | `pe-dropdown` | 桌面浮层菜单改为底部动作面板，支持图标、危险项、分隔线 |
| `pe-phone-date-picker` | `pe-date-picker` | 保留系统原生日期选择能力，只补手机表单外壳 |
| `pe-phone-tree` | `pe-tree` | 递归树，支持展开、单选/多选、复选父子级联、禁用 |
| `pe-phone-tree-select` | `pe-tree-select` | 触发区 + 底部树，单选直接回填，复选底部“确定” |
| `pe-phone-checkbox-tree` | `pe-checkbox-tree` | 表单型复选树，默认 `collect-mode="leaf"` |
| `pe-phone-calendar` | `pe-calendar` | 手机 7 列大格子月历，保留 `value` / `month` / `first-day` |
| `pe-phone-course-tree` | `pe-course-tree` | 手机课程目录，显示章节进度和练习入口 |
| `pe-phone-course-page` | `pe-course-page` | 手机课程内容区，支持 `video` / `md` / `html` |
| `pe-phone-transfer` | `pe-transfer` | 手机单列可选列表 + 已选标签，替代桌面双栏穿梭 |
| `pe-phone-grid` | `pe-grid` | 手机等分网格，`columns` / `gap`，不复制 24 栅格断点 |
| `pe-phone-layout` | `pe-layout` | 手机 header / 内容 / footer 三段式骨架，不提供 aside 分栏 |


### `pe-phone-tabbar` 用法

```html
<pe-phone-tabbar id="phoneTabbar"></pe-phone-tabbar>
<script type="module">
    const tabbar = document.getElementById('phoneTabbar');
    tabbar.items = [
        {index: 'index', label: '我的', icon: 'user', href: 'index.php/user/phone'},
        {index: 'course', label: '课程', icon: 'grid', href: 'index.php/user/phone/course'},
        {index: 'exam', label: '考试', icon: 'edit', href: 'index.php/user/phone/exam'},
        {index: 'news', label: '新闻', icon: 'file', href: 'index.php/core/phone'},
    ];
    tabbar.activeIndex = 'index';
    tabbar.addEventListener('pe-select', event => {
        console.log(event.detail);
    });
</script>
```

固定底部会覆盖页面最后一段内容，页面需要预留底部空间，例如：

```css
.page {
    padding-bottom: calc(88px + env(safe-area-inset-bottom, 0px));
}
```

## `pe-phone-tabs` 胶囊模式

```html
<!-- 内容切换 -->
<pe-phone-tabs type="capsule" active-key="verify">
    <pe-phone-tab-pane key="verify" label="实名信息">...</pe-phone-tab-pane>
    <pe-phone-tab-pane key="profile" label="用户资料">...</pe-phone-tab-pane>
</pe-phone-tabs>

<!-- 链接跳转，pane 只提供 tab 数据，不渲染内容 -->
<pe-phone-tabs type="capsule" link-mode active-key="pending">
    <pe-phone-tab-pane key="pending" label="待重做"
                       href="index.php/exam/phone/wrong/index?status=pending"></pe-phone-tab-pane>
    <pe-phone-tab-pane key="mastered" label="已掌握"
                       href="index.php/exam/phone/wrong/index?status=mastered"></pe-phone-tab-pane>
</pe-phone-tabs>
```

- `type`：`line`（默认下划线）、`pill`（独立胶囊）、`capsule`（整条胶囊轨道 + 白色滑块）。
- `link-mode`：Nav 项渲染为链接；点击后先播放滑块动画，再跳转 `href`。
- 胶囊颜色变量：`--pe-phone-tabs-active-color`、`--pe-phone-tabs-track-bg`、`--pe-phone-tabs-indicator-bg`。

## base 扫描结论

### 双端通用，继续留在 base

`pe-affix`、`pe-alert`、`pe-back-top`、`pe-badge`、`pe-button`、`pe-camera`、`pe-captcha-input`、`pe-card`、`pe-carousel`、`pe-checkbox`、`pe-checkbox-group`、`pe-clipboard`、`pe-collapse`、`pe-dynamic`、`pe-form`、`pe-icon`、`pe-input`、`pe-loading`、`pe-message`、`pe-overlay`、`pe-popup`、`pe-radio`、`pe-radio-group`、`pe-rate`、`pe-skeleton`、`pe-slider`、`pe-steps`、`pe-switch`、`pe-tag`、`pe-textarea`、`pe-thumb`、`pe-timeline`、`pe-timeline-item`、`pe-tooltip`、`pe-upload`、`pe-video`、`pe-watermark`。

这些组件的尺寸、触控、插槽和样式对手机端没有硬性桌面依赖，先保持在 base；手机页面如需更小的间距，用页面级 CSS 覆盖，不复制组件。

### 桌面形态强，手机端需要专用版本

| base 组件 | 手机端方案 | 状态 |
| --- | --- | --- |
| `pe-menu-horizontal`、`pe-menu` | 顶部 `pe-phone-header` + 底部 `pe-phone-tabbar` | 已落地 |
| `pe-modal`、`pe-drawer`、`pe-popup` | `pe-phone-sheet` | 已落地 |
| `pe-pagination` | `pe-phone-pagination` | 已落地 |
| `pe-breadcrumb` | `pe-phone-header` 的返回按钮/标题 | 已落地 |
| `pe-tabs` | `pe-phone-tabs` + `pe-phone-tab-pane`，使用 `key` / `label` 语义 | 已落地 |
| `pe-table` | `pe-phone-table` 手机卡片列表；复杂宽表仍可按需增加横向滚动模式 | 已落地（卡片模式） |
| `pe-select`、`pe-cascader`、`pe-dropdown` | `pe-phone-select`、`pe-phone-cascader`、`pe-phone-dropdown`，共用 `pe-phone-picker` | 已落地 |
| `pe-date-picker` | `pe-phone-date-picker` | 已落地（原生日期输入） |
| `pe-calendar` | `pe-phone-calendar` | 已落地 |
| `pe-tree`、`pe-tree-select`、`pe-checkbox-tree` | `pe-phone-tree`、`pe-phone-tree-select`、`pe-phone-checkbox-tree` | 已落地 |
| `pe-course-page`、`pe-course-tree` | `pe-phone-course-page`、`pe-phone-course-tree` | 已落地 |
| `pe-grid`、`pe-layout` | `pe-phone-grid`、`pe-phone-layout` | 已落地（手机简化版） |
| `pe-splitter` | 手机不做分栏拖拽，改为上下堆叠或 sheet 切换 | 不实现 |
| `pe-transfer` | `pe-phone-transfer` 单列选择 | 已落地 |


### 桌面编辑/复杂录入类，手机端暂不提供

`pe-editor`、`pe-md-editor`、`pe-mentions`。这些组件依赖桌面工具栏、键盘快捷键和大画布，手机端不复制，后续如确需录入，改用轻量文本域或独立移动编辑页。

### 备份/临时文件，不纳入正式清单

`pe-editor.js.bak`、`pe-editor1.js`、`tmpSelect.js` 不作为正式组件判断依据，也不在 phone 目录复制。

## 新增组件 API 摘要

### `pe-phone-picker`

| 属性 | 类型 | 说明 |
| --- | --- | --- |
| `open` | Boolean | 是否打开 |
| `title` | String | 弹层标题 |
| `columns` | Array | 单列选项数组或多列数组 |
| `value` | Array | 统一用数组表达当前选择 |
| `multiple` | Boolean | 是否多选 |
| `confirm-text` / `cancel-text` | String | 按钮文案 |
| `show-close` / `mask-closable` | Boolean | 关闭按钮 / 遮罩关闭 |

事件：`pe-confirm`（detail `{value,labels}`）、`pe-cancel`、`pe-change`。方法：`show()`、`close()`。

### `pe-phone-select`

属性：`value`、`options`（`{label,value,disabled}`）、`multiple`、`disabled`、`clearable`、`placeholder`、`title`、`label`、`help`、`required`、`error`。事件：`pe-change`，detail 为当前 value。

### `pe-phone-cascader`

属性：`options`、`value`（数组）、`props`（默认 `{label:'label',value:'value',children:'children'}`）、`placeholder`、`title`、`disabled`、`clearable`、`change-on-select`。事件：`pe-change`，detail 为 value 数组。

### `pe-phone-dropdown`

属性：`items`（`{label,value,icon,danger,disabled,divider}`）、`title`、`trigger-text`、`disabled`、`show-close`。事件：`pe-select`，detail `{value,item}`。可选 `trigger` slot。

### `pe-phone-date-picker`

属性：`value`、`label`、`placeholder`、`min`、`max`、`disabled`、`clearable`、`required`、`error`、`name`。使用原生 `input[type=date]`，事件：`pe-change`，detail `{value}`。

### `pe-phone-tree`

属性：`data`、`node-key`、`props`、`selected-keys`、`checked-keys`、`expanded-keys`、`default-expand-all`、`default-expanded-keys`、`multiple`、`checkable`、`disabled`、`empty-text`。

事件：`pe-node-click`（`{key,node,selected}`）、`pe-expand-change`（`{key,node,expanded}`）、`pe-check-change`（`{key,node,checked,checkedKeys}`）。

### `pe-phone-tree-select`

属性：`options`、`value`（数组）、`props`、`node-key`、`multiple`、`show-checkbox`、`default-expand-all`、`disabled`、`clearable`、`placeholder`、`title`。事件：`pe-change`，detail 为 value 数组。

### `pe-phone-checkbox-tree`

属性：`data`、`value`（数组）、`name`、`label`、`help`、`error`、`required`、`disabled`、`default-expand-all`、`collect-mode`（默认 `leaf`）、`node-key`、`node-label`。事件：`pe-change`，detail `{name,value}`；`getValue()` 返回 value。

### `pe-phone-calendar`

属性：`value`（`YYYY-MM-DD`）、`month`（`YYYY-MM`）、`first-day`、`show-header`、`min`、`max`、`disabled`。事件：`pe-change`，detail `{value,date}`。

### `pe-phone-course-tree`

属性：`data`、`node-key`、`props`、`active-key`、`expanded-keys`、`default-expand-all`、`show-practice`、`disabled`、`empty-text`。事件：`pe-node-click`（`{key,node}`）、`pe-practice`（`{key,node}`）。

### `pe-phone-course-page`

属性：`course`、`autoplay`、`no-seek`、`loop`、`muted`、`empty-text`。字段沿用 base：`coursetitle`、`coursetype`、`coursepath`、`coursedescribe`、`coursemeta`。

### `pe-phone-transfer`

属性：`data`（`{key,label,disabled}`）、`value`（数组）、`titles`、`filterable`、`disabled`、`empty-text`。事件：`pe-change`，detail `{value,movedKeys,direction}`。

### `pe-phone-grid` / `pe-phone-layout`

`pe-phone-grid`：`columns`（默认 2）、`gap`（默认 `12px`）。
`pe-phone-layout`：`padding`、`max-width`、`background`；slots 为 `header`、默认、`footer`。

## 后续批次建议

1. 手机页面接入时先替换底部导航、顶部栏和弹层，再按页面替换选择器、树、日历和课程组件。
2. `pe-phone-table` 如需兼容极宽表格，再加一个可横向滚动的 `mode="scroll"` 变体，不改变现有卡片模式。
3. 手机端不复制 `pe-editor`、`pe-md-editor`、`pe-mentions` 的桌面工具栏；如确需编辑，另做轻量文本页。
4. `pe-phone-sheet` 在真实页面接入后，需确认它始终高于底部 `pe-phone-tabbar`，避免弹层底部被导航遮挡。
