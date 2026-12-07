---
name: compe12-components
description: compe12 项目 resources/components 组件库速查。开发页面时先查本文档定位组件目录、标签、功能、依赖、属性、事件、方法与典型用法，只有需要确认细节时才打开对应源码。
---

# compe12 组件库速查

本文档面向开发与 AI 助手，目标是**先查表、后读源码**，避免为了找一个组件而遍历整个 `resources/components`。

- 组件根目录：`resources/components/`
- 组件文件命名规则：一个文件通常注册一个同名自定义元素，例如 `base/pe-table.js` → `<pe-table>`
- 文档更新日期：2026-11-22

## 0. 先看这 8 条结论

1. **桌面端优先用 `base/`，手机端优先用 `phone/` 的替代组件**。手机替代关系见 6.2。
2. **复杂数据一律用 JS 属性赋值**，不要写成 HTML 属性：
   ```js
   table.columns = [...];
   table.data = rows;
   select.options = [...];
   ```
   数组、对象、函数属性无法可靠地通过 HTML 字符串传入。
3. 所有组件事件默认是 `CustomEvent`。使用 `Pe.emit` 派发的事件默认 `bubbles: true`、`composed: true`，可以跨 Shadow DOM 冒泡；少数手写 `dispatchEvent` 的组件**不冒泡**，监听要直接绑在组件上。
4. 表单组件只有带 `name` 的元素会被 `pe-form` 收集。自定义表单控件建议提供 `getValue()`，否则 `pe-form` 读取它的 `.value`。
5. **不要同时加载 `base/pe-card.js` 和 `phone/pe-phone-card.js`**：两者都注册 `<pe-card>`，后注册会被 `Pe.define` 跳过，实际样式取决于先加载者。
6. 动态加载组件时，`Pe.dom` 的 API 对名字有“自动补 `pe-` 前缀”的行为，容易踩坑，见 2.3。
7. `core/slotParser.js` 目前是**经典脚本**，没有 ESM 导出；要用全局 `SlotParser`，不要 `import`。
8. 备份与临时文件不进入正式组件清单：`base/pe-editor.js.bak`、`base/pe-editor1.js`、`base/tmpSelect.js`、`core/pe-request2.js`。

## 1. 目录结构

| 目录 | 内容 | 说明 |
| --- | --- | --- |
| `base/` | 桌面端及双端通用组件，62 个正式 JS 文件 | 大部分注册 `pe-*` 标签；`pe-icon`、`pe-card`、`pe-form` 等最常用 |
| `phone/` | 手机端专用组件 | `index.js` 为统一入口，导入 22 个组件文件 |
| `core/` | 基础设施 | `pe-core.js`、`pe-dom.js`、`pe-utils.js`、`pe-request.js`、`pe-theme.css`、`slotParser.js`、`pe-site-menu.js`、`lit.min.js` |
| `model/` | 数据分页辅助类 | `dynamicpager.js`、`tablepager.js`，不注册标签 |
| `module/course/` | 课程业务辅助类 | `category.js`、`course.js`，不注册标签，供课程页面使用 |
| `base/icon.html` | 图标预览页 | 查可用图标名时打开它，不要逐个猜 |
| `phone/preview.html` | 手机组件预览页 | `http://127.0.0.1/compe12/resources/components/phone/preview.html` |
| `phone/README.md` | 手机端既有说明 | 分层规则、替代关系、部分 API 摘要，可与本文档配合阅读 |

## 2. 加载与初始化

### 2.1 必需的 importmap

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
```

项目把多个 lit 入口都指向同一个 `lit.min.js`。如果页面出现 `Failed to resolve module specifier "lit"`，先检查 importmap 是否存在、路径是否相对页面正确。

### 2.2 三种加载方式

**方式 A：页面静态加载（桌面/通用）**

```html
<script type="module" src="./resources/components/core/pe-core.js"></script>
<script type="module" src="./resources/components/core/pe-dom.js"></script>
<script type="module" src="./resources/components/base/pe-icon.js"></script>
<script type="module" src="./resources/components/base/pe-card.js"></script>
<script type="module" src="./resources/components/base/pe-form.js"></script>
```

顺序要求：

1. `pe-core.js` 必须最先加载，它建立 `window.Pe`、`Pe.LitElement` 并注入主题。
2. `pe-dom.js` 依赖 `window.Pe`，放在 `pe-core.js` 之后。
3. `pe-icon.js` 建议尽早加载，很多组件内部会渲染 `<pe-icon>`。
4. 其余组件按页面需要加载；组件自身的 `import` 会自动带上依赖。

**方式 B：手机端统一入口**

```html
<script type="module" src="./resources/components/core/pe-core.js"></script>
<script type="module" src="./resources/components/base/pe-icon.js"></script>
<script type="module" src="./resources/components/module/phone.base.js"></script>
```

`module/phone.base.js` 会一次性导入 tabbar、header、sheet、drawer、card、pagination、tabs、table、picker、select、cascader、dropdown、date-picker、tree、tree-select、checkbox-tree、calendar、course-tree、course-page、transfer、grid、layout。

**方式 C：页面模块内按需 import**

```js
import '../../resources/components/core/pe-core.js';
import '../../resources/components/core/pe-dom.js';
import '../../resources/components/phone/pe-phone-table.js';

Pe.dom.ready(async () => {
    await customElements.whenDefined('pe-phone-table');
    initPage();
});
```

手机组件不要依赖 `Pe.dom.componentBase` 的默认值去拼路径，直接显式 `import` 最稳。

### 2.3 `Pe.dom` API 与已知坑

`core/pe-dom.js` 提供：

| API | 作用 |
| --- | --- |
| `Pe.dom.componentBase` | 动态加载组件的基础目录，默认 `../base/pe-` |
| `Pe.dom.resolveUrl(name)` | 把组件名解析成 URL |
| `Pe.dom.ready(init)` | DOM 就绪后执行一次 |
| `Pe.dom.whenDefined(names)` | 等待自定义元素注册；**内部会自动加 `pe-` 前缀** |
| `Pe.dom.readyWithComponents(names, init)` | `ready` + `whenDefined` |
| `Pe.dom.load(names)` | 动态 `import` 组件模块 |
| `Pe.dom.bootstrap(names, init)` | 加载 → 等待注册 → 执行初始化 |
| `Pe.dom.on(target, type, handler, options)` | 绑定事件并返回解绑函数 |

**最重要的坑：名字前缀不一致。**

```js
// 正确：load 把 'table' 拼成 ../base/pe-table.js
await Pe.dom.load('table');

// 错误：会去加载 ../base/pe-pe-table.js
await Pe.dom.load('pe-table');
```

而 `whenDefined` 又会自动给名字补 `pe-`：

```js
// 正确：等待的是 pe-table
await Pe.dom.whenDefined('table');

// 错误：等待的是 pe-pe-table
await Pe.dom.whenDefined('pe-table');
```

因此 `Pe.dom.bootstrap(['table'], init)` 才是自洽写法；源码 JSDoc 中 `['pe-table']` 的示例与实际行为不一致，不要照抄。

另一个坑：默认 `componentBase` 是 `../base/pe-`，它是相对当前页面解析的。页面层级较深时会拼错，建议页面显式设置绝对路径：

```js
Pe.dom.componentBase = '/compe12/resources/components/base/pe-';
```

`Pe.dom.load('phone/pe-phone-table')` 不会自动切到 `phone/` 目录，只会拼成 `../base/pe-phone/pe-phone-table.js`，属于错误用法。

## 3. 核心基础设施

### 3.1 `core/pe-core.js`

建立全局 `window.Pe`：

| API | 说明 |
| --- | --- |
| `Pe.version` | 当前为 `2.0.0` |
| `Pe.config` | `{apiPrefix, theme, lang}` |
| `Pe.registry` | `Pe.define` 注册过的组件表 |
| `Pe.define(name, ctor)` | 幂等注册：已存在同名元素时直接跳过 |
| `Pe.emit(el, eventName, detail)` | 派发 `bubbles`、`composed` 的 `CustomEvent` |
| `Pe.injectTheme()` | 注入 `core/pe-theme.css`，只注入一次 |
| `Pe.LitElement` | 指向 `LitElement`，所有组件继承它 |

注意：`pe-breadcrumb`、`pe-date-picker`、`pe-switch` 等少数组件直接调用 `customElements.define`，不会出现在 `Pe.registry` 中。不要用 `Pe.registry` 判断“组件是否全部已注册”。

### 3.2 `core/pe-utils.js`

`import '../core/pe-utils.js'` 后会得到 `Pe.utils`：

| API | 说明 |
| --- | --- |
| `escape(str)` | HTML 转义 |
| `debounce(fn, delay)` | 防抖，默认 300ms |
| `uid()` | 生成 `pe-xxxxxxx` 形式的 id |
| `clone(obj)` | JSON 深拷贝 |
| `showLoading(text)` / `hideLoading(force)` | 全屏 loading，引用计数配对 |
| `withLoading(fn, {text,message,errorText})` | 自动 loading + 失败提示，异常被吞掉 |
| `withMessage(fn)` | 同样带 loading，失败时 `Message.error` |
| `success(msg)` / `error(msg)` | 顶部消息提示 |
| `confirm(options)` | 基于 `pe-modal` 的确认框，返回 `Promise<boolean>` |

`Pe.utils.confirm` 常用参数：`title`、`content`、`okText`、`cancelText`、`width`、`maskClosable`、`okType`、`beforeConfirm`。

### 3.3 `core/pe-request.js`

默认导出请求单例：

```js
import request from '../../resources/components/core/pe-request.js';

const list = await request.get('index.php/exam/app/list', {page: 1, limit: 10});
const saved = await request.post('index.php/exam/app/save', {title: '...'});

// 需要完整业务响应时
const res = await request.get('index.php/exam/app/detail', {id: 1}, {raw: true});
```

要点：

- 默认返回业务 `result.data`，`{raw: true}` 返回完整 result。
- 默认 `method` 为 `POST`。
- 业务 `code === 301` 会自动跳转登录页，并处理 redirect 防循环。
- 错误类型为 `PeRequestError`，`type` 可能是 `NETWORK`、`HTTP`、`PARSE`、`BUSINESS`、`ABORT`。
- 支持 `baseURL`、`timeout`、`headers`、`getToken`、统一 `onError`、请求/响应拦截器。
- 上传场景把 `FormData` 作为 `body` 传给 `post`。

### 3.4 `core/slotParser.js`

用于把 DOM 中的 `data-role` 结构解析成 `{schema, rows}`：

```html
<div id="tableSource">
  <div data-role="schema">
    <span data-role="col" data-field="id" data-label="ID" data-width="80"></span>
    <span data-role="col" data-field="title" data-label="标题"></span>
  </div>
  <div data-role="rows">
    <div data-role="row">
      <span data-cell="id"><data value="1">1</data></span>
      <span data-cell="title">第一题</span>
    </div>
  </div>
</div>
```

```html
<script src="./resources/components/core/slotParser.js"></script>
<script>
const {schema, rows} = SlotParser.parse(document.getElementById('tableSource'));
const flat = SlotParser.flatten(rows);
</script>
```

注意：文件末尾没有 `export default`，只能按经典脚本加载。`data-cell` 值会生成 `__html_字段名`，树形子行会挂到 `children`。

### 3.5 `core/pe-theme.css`

主要主题变量：

| 变量 | 默认 |
| --- | --- |
| `--pe-color-primary` | `#02756e` |
| `--pe-color-primary-light` | `#eef2ff` |
| `--pe-text-color` | 深色正文 |
| `--pe-bg-color` | 白色背景 |
| `--pe-border-color` | 浅灰边框 |
| `--pe-border-radius` | 6px 左右 |
| `--pe-font-family` | 站点字体 |
| `--pe-font-size` | 14px |
| `--pe-spacing-sm/md/lg/xl` | 间距梯度 |
| `--pe-shadow-md/lg` | 阴影 |
| `--pe-transition` | 过渡时间 |

`.pe-dark` 下提供暗色覆盖。页面级定制优先覆盖这些变量，不要改组件内部颜色。

### 3.6 `core/pe-site-menu.js`

```js
import {siteMenuItems, initSiteMenu} from '../../resources/components/core/pe-site-menu.js';

initSiteMenu('testMenu'); // 会等待 pe-menu-horizontal 注册后填充 items
```

内置五个入口：

| index | label | icon | href |
| --- | --- | --- | --- |
| 1 | 首页 | home | `index.php` |
| 2 | 内容 | file | `index.php/content` |
| 3 | 考试 | edit | `index.php/exam` |
| 4 | 课程 | grid | `index.php/course` |
| 5 | 个人 | user | `index.php/user` |

## 4. base 组件总表

路径均相对于 `resources/components/`。表中“事件”只列对外事件，内部 `_` 开头属性不列入。

### 4.1 容器、布局、装饰

| 标签 | 文件 | 功能 | 核心属性 / 用法 |
| --- | --- | --- | --- |
| `pe-card` | `base/pe-card.js` | 卡片容器 | `title`、`shadow=always / hover / never`、`bordered`、`thin`；slot `header`、默认 |
| `pe-layout` | `base/pe-layout.js` | 页面骨架 | 配合 `<pe-header>`、`<pe-main>`、`<pe-footer>`、`<pe-aside>`；有 aside 时自动横排 |
| `pe-row` / `pe-col` / `pe-grid` | `base/pe-grid.js` | 24 栅格 | `row`: `gutter`、`justify`、`align`、`wrap`；`col`: `span`、`offset`、`sm/md/lg/xl` 及对应 offset |
| `pe-splitter` | `base/pe-splitter.js` | 可拖拽分栏 | `min`；slot `first`、`second`；事件 `pe-resize` |
| `pe-affix` | `base/pe-affix.js` | 固钉 | `offset`、`position`、`target`、`zIndex`；事件 `pe-change`、`pe-scroll` |
| `pe-back-top` | `base/pe-back-top.js` | 回到顶部 | `visibilityHeight`、`right`、`bottom`、`target`、`duration`；事件 `pe-click` |
| `pe-dynamic` | `base/pe-dynamic.js` | 动态渲染插槽 | `data`、`rend`；两者有效时调用 `rend(data, element)`；light DOM |
| `pe-watermark` | `base/pe-watermark.js` | 水印覆盖层 | `content`（默认 `Confidential`）、`fontSize`、`color`、`rotate`、`gapX`、`gapY` |
| `pe-card`（手机版） | `phone/pe-phone-card.js` | 手机卡片 | 额外 `clickable`、`loading`、`variant`、`padding`、`radius`、`background`、`border`；slot `overlay` |

### 4.2 导航、弹层、切换

| 标签 | 文件 | 功能 | 核心属性 / 事件 / 方法 |
| --- | --- | --- | --- |
| `pe-menu` | `base/pe-menu.js` | 纵向菜单 | `items` `[{index,label,icon,href,children}]`、`bgColor`、`color`、`activeIndex`；事件 `pe-select` |
| `pe-menu-horizontal` | `base/pe-menu-horizontal.js` | 横向菜单 | 继承 `pe-menu`；可配 `active-index`；事件 `pe-select` |
| `pe-breadcrumb` | `base/pe-breadcrumb.js` | 面包屑 | `items` `[{label,href}]`、`separator`；`items` 未声明为响应式属性，赋值后需 `requestUpdate()` |
| `pe-tabs` / `pe-tab-pane` | `base/pe-tabs.js` | 标签页 | `activeKey`、`type=line / card`、`align`；子项 `key`、`label`；事件 `change`（`detail.key`，不冒泡） |
| `pe-steps` | `base/pe-steps.js` | 步骤条 | 声明 `current`、`direction`、`status`；**当前渲染使用固定示例数据，未读取子节点，status 也未参与计算** |
| `pe-pagination` | `base/pe-pagination.js` | 分页 | `current`、`pageSize`、`total`、`pageSizeOptions`、`showTotal`、`showSizeChanger`、`showQuickJumper`、`disabled`；事件 `pe-change` `{current,pageSize}` |
| `pe-dropdown` / `pe-dropdown-item` | `base/pe-dropdown.js` | 下拉菜单 | `trigger`、`placement`；子项 `value`、`disabled`、`danger`；事件 `pe-select`；slot `trigger`、默认 |
| `pe-modal` | `base/pe-modal.js` | 模态框 | `open`、`title`、`width`、`draggable`、`maskClosable`；事件 `pe-open`/`pe-close`/`pe-confirm`；方法 `openModal()`、`close()`；slot 默认、`footer` |
| `pe-drawer` | `base/pe-drawer.js` | 抽屉 | `open`、`title`、`placement`、`width`、`height`、`maskClosable`、`zIndex`；事件 `pe-open`/`pe-close`/`pe-confirm`；方法 `close()`；slot 默认、`footer` |
| `pe-popup` | `base/pe-popup.js` | 可拖拽浮层 | `open`、`title`、`width`、`draggable`、`maskClosable`；slot 默认、`footer` |
| `pe-overlay` | `base/pe-overlay.js` | 遮罩层 | `open`；事件 `pe-open`/`pe-close`；slot 默认 |

### 4.3 表单与数据录入

| 标签 | 文件 | 功能 | 核心属性 / 事件 / 方法 |
| --- | --- | --- | --- |
| `pe-button` | `base/pe-button.js` | 按钮 | `type=primary / danger`、`size=sm / lg`、`disabled`、`loading`、`block`；事件 `pe-click`；slot 默认 |
| `pe-form` | `base/pe-form.js` | 表单容器与校验 | `labelWidth`、`labelPosition`、`disabled`、`submitBar`、`scrollToError`；事件 `pe-submit`/`pe-submit-error`/`pe-reset`；详见 5.2 |
| `pe-input` | `base/pe-input.js` | 单行输入 | `type`、`placeholder`、`value`、`disabled`、`required`、`name`、`autocomplete`、`label`、`labelPosition`、`labelWidth`、`help`、`error`、`rules`；事件 `pe-input`/`pe-blur`/`pe-change` |
| `pe-textarea` | `base/pe-textarea.js` | 多行输入 | `value`、`placeholder`、`disabled`、`required`、`readonly`、`name`、`maxlength`、`minlength`、`resize`、`maxRows`、`minRows`、`label*`、`help`、`error`；事件 `pe-input`/`pe-change` |
| `pe-select` | `base/pe-select.js` | 单选/多选下拉 | `options` `[{label,value,disabled}]`、`value`、`multiple`、`clearable`、`filterable`、`placeholder`、`disabled`、`name`、`label*`、`rules`；事件 `pe-change`（detail 为 value）、`pe-search`、`pe-visible-change`；方法 `open/close/clear/focus/blur` |
| `pe-cascader` | `base/pe-cascader.js` | 级联选择 | `options`、`value`、`disabled`、`placeholder`、`props`（默认 label/value/children）；事件 `pe-change` |
| `pe-date-picker` | `base/pe-date-picker.js` | 原生日期输入 | `value`、`label`、`placeholder`、`disabled`、`min`、`max`、`error`；事件 `pe-change`；**无 `name/required`，不作为标准表单字段** |
| `pe-calendar` | `base/pe-calendar.js` | 月历 | `value`（YYYY-MM-DD）、`month`（YYYY-MM）、`firstDay`（0=周日/1=周一）、`showHeader`；事件 `pe-change` `{value,date}` |
| `pe-checkbox` | `base/pe-checkbox.js` | 单个复选 | `checked`、`value`、`indeterminate`、`label`、`disabled`、`name` |
| `pe-checkbox-group` | `base/pe-checkbox-group.js` | 复选组 | `value`（数组）、`name`、`disabled`、`required`、`label*`、`direction`；事件 `pe-change` `{name,value}`；方法 `validate()` |
| `pe-checkbox-tree` | `base/pe-checkbox-tree.js` | 复选树表单 | `data`、`value`、`name`、`rules`、`label*`、`required`、`collectMode`、`showLine`、`disabled`、`nodeKey`、`nodeLabel`；事件 `pe-change` `{name,value}`；`getValue()` |
| `pe-radio` | `base/pe-radio.js` | 单个单选 | `checked`、`value`、`label`、`disabled`、`name` |
| `pe-radio-group` | `base/pe-radio-group.js` | 单选组 | `value`、`name`、`disabled`、`required`、`label*`、`direction`；事件 `pe-change` `{name,value}`；`validate()` |
| `pe-switch` | `base/pe-switch.js` | 开关 | `checked`、`disabled`、`size`；事件 `pe-change` |
| `pe-slider` | `base/pe-slider.js` | 滑块 | `value`、`min`、`max`、`step`、`disabled`、`showTooltip`、`showInput`；事件 `pe-change` |
| `pe-rate` | `base/pe-rate.js` | 评分 | `value`、`max`、`disabled`、`allowHalf`、`showText`、`texts`；事件 `pe-change` |
| `pe-thumb` | `base/pe-thumb.js` | 图片上传/缩略图字段 | `value`、`placeholder`、`accept`、`maxSize`、`disabled`、`required`、`name`、`label*`、`help`、`error`、`rules`；事件 `pe-change`/`pe-error`/`pe-remove` |
| `pe-captcha-input` | `base/pe-captcha-input.js` | 图形验证码输入 | `captchaUrl`、`captchaId`、`captchaWidth`、`captchaHeight` + 标准输入属性；事件 `pe-change`/`pe-input`/`pe-blur`/`pe-captcha-loaded`/`pe-captcha-error`；方法 `fetchCaptcha`、`reloadCaptcha` |
| `pe-transfer` | `base/pe-transfer.js` | 双栏穿梭 | `data` `[{key,label,disabled}]`、`value`（key 数组）、`titles`、`filterable`、`disabled`；事件 `pe-change` |
| `pe-tree` / `pe-tree-node` | `base/pe-tree.js` | 树 | `data`、`node-key`（默认 `id`）、`props`（`label/children` 字段映射）、`selected-keys`、`checked-keys`、`expanded-keys`、`multiple`、`checkable`、`show-checkbox`、`disabled`；事件 `pe-node-click`/`pe-expand-change`/`pe-check-change`/`pe-change`；方法 `getSelectedKeys`、`getCheckedKeys`、`setCheckedKeys`、`expandAll`、`collapseAll` |
| `pe-tree-select` | `base/pe-tree-select.js` | 树选择 | `options`、`multiple`、`showCheckbox`、`filterable`、`disabled`、`placeholder`、`clearable`、`props`、`label*`、`rules`；事件 `pe-change`；`getValue()` |
| `pe-upload` | `base/pe-upload.js` | 通用文件上传壳 | `accept`、`multiple`、`maxSize`、`disabled`、`fileList`；事件 `pe-change`/`pe-error`/`pe-remove`；方法 `removeFile()` |
| `pe-clipboard` | `base/pe-clipboard.js` | 复制/剪切 | `text`、`target`、`action=copy / cut`、`disabled`；事件 `pe-copy`/`pe-change` `{text,success}`；方法 `copy()` |
| `pe-camera` | `base/pe-camera.js` | 拍照上传/核验 | `open`、`title`、`verifyUrl`、`fieldName`、`extraData`、`videoWidth`、`videoHeight`、`allowRetry`；事件 `pe-camera-success`/`pe-camera-fail`/`pe-open`/`pe-close` |

### 4.4 表格与数据展示

| 标签 | 文件 | 功能 | 核心属性 / 事件 / 方法 |
| --- | --- | --- | --- |
| `pe-table` | `base/pe-table.js` | 桌面表格 | `columns`、`data`、`loading`、`selectable`、`rowKey`、`emptyText`；事件 `pe-sort` `{key,order}`、`pe-select` `{selectedKeys,selectedRows}`；方法 `getSelectedKeys`、`clearSelection` |

列对象：

```js
{
  key: 'questionid',        // 取值字段
  title: 'ID',              // 表头，兼容 label 语义但不作为取值字段
  width: '80px',            // 可选
  sortable: true,           // 可选
  render(value, row, index) // 可选，返回 lit 模板或字符串
}
```

### 4.5 反馈、状态、折叠

| 标签 | 文件 | 功能 | 核心属性 / 事件 |
| --- | --- | --- | --- |
| `pe-alert` | `base/pe-alert.js` | 警告条 | `type`、`title`、`closable`、`showIcon`；事件 `pe-close`；slot 默认 |
| `pe-badge` | `base/pe-badge.js` | 徽标 | `value`、`max`、`dot`、`hidden`；slot 默认 |
| `pe-message` | `base/pe-message.js` | 顶部消息提示，非自定义元素 | 默认导出 `Message`：`success/error/warning/info(content,duration)`、`config({top})` |
| `pe-loading` | `base/pe-loading.js` | 加载态 | `loading`、`text`、`fullscreen`；slot `content` |
| `pe-skeleton` | `base/pe-skeleton.js` | 骨架屏 | `loading`、`animated`、`rows`、`avatar`；slot `template`、默认 |
| `pe-tooltip` | `base/pe-tooltip.js` | 文字提示 | `content`、`placement`；slot 默认 |
| `pe-tag` | `base/pe-tag.js` | 标签 | `type`、`closable`、`disabled`；事件 `pe-close`；slot 默认 |
| `pe-collapse` | `base/pe-collapse.js` | 折叠面板 | `open`、`disabled`；事件 `pe-change`；方法 `toggle()`；slot `title`、默认 |
| `pe-timeline` | `base/pe-timeline.js` | 时间线容器 | `reverse`、`mode`；slot 默认 |
| `pe-timeline-item` | `base/pe-timeline-item.js` | 时间线节点 | `timestamp`、`type`、`color`、`size`、`hollow`、`center`、`placement`；slot `dot`、默认 |

### 4.6 媒体、编辑器、内容

| 标签 | 文件 | 功能 | 核心属性 / 事件 / 方法 |
| --- | --- | --- | --- |
| `pe-video` | `base/pe-video.js` | 视频播放器 | `src`、`poster`、`type`、`autoplay`、`controls`、`loop`、`muted`、`fluid`、`aspectRatio`、`playsinline`、`preload`、`crossorigin`、`currentTime`、`options`、`shadow`、`bordered`、`noSeek`；事件 `player-ready` 及 `video-play/pause/ended/timeupdate/...`；方法 `play/pause/seekTo/seekAndPlay/getCurrentTime/getPlayer` |
| `pe-course-page` | `base/pe-course-page.js` | 课程内容区 | `course`、`autoplay`、`noSeek`、`loop`、`muted`、`progressUrl`、`completeUrl`、`reportInterval`、`onProgress`、`onComplete`；事件 `pe-course-play`/`pe-course-pause`/`pe-course-progress`/`pe-course-complete`；方法 `play/pause/toggle` |
| `pe-course-tree` / `pe-course-tree-node` | `base/pe-course-tree.js` | 课程目录树 | `data`、`defaultExpandedKeys`、`defaultExpandDir`、`activeKey`、`onPractice`；事件 `pe-node-click`/`pe-expand-change`/`pe-practice`；方法 `expandAll/collapseAll/getExpandedKeys` |
| `pe-carousel` | `base/pe-carousel.js` | 轮播 | `activeIndex`、`autoplay`、`interval`、`loop`、`showArrows`、`showDots`、`trigger`；事件 `pe-change`；方法 `prev/next/goTo`；slot 默认 |
| `pe-editor` | `base/pe-editor.js` | 富文本编辑器 | `value`、`placeholder`、`disabled`、`readonly`、`name`、`label*`、`rules`、`height`；事件 `pe-change`/`pe-error`；图片上传优先调用外部注入的 `uploadImage(file)` |
| `pe-md-editor` | `base/pe-md-editor.js` | Markdown 编辑器 | `value`、`placeholder`、`disabled`、`readonly`、`name`、`label*`、`height`、`mode`；方法 `getText/getHTML/setValue/clear/focus` |
| `pe-mentions` | `base/pe-mentions.js` | @ 提及面板 | `options` `[{id,name,avatar}]`、`trigger`（默认 `@`）、`editor`；事件 `mention-select` |
| `pe-icon` | `base/pe-icon.js` | 内联 SVG 图标 | `name`、`size`、`color` |

## 5. 高频组件展开

### 5.1 `pe-card`

**桌面版**：`base/pe-card.js`

| 属性 | 类型 | 说明 |
| --- | --- | --- |
| `title` | String | 没有 `slot="header"` 时作为标题 |
| `shadow` | String | `always`（默认）、`hover`、`never` |
| `bordered` | Boolean | 显示边框、去掉默认阴影 |
| `thin` | Boolean | 不渲染 header，适合手机列表/纯内容卡片 |

插槽：`header`、默认。
常用 CSS 变量：`--pe-card-bg`、`--pe-card-body-padding`、`--pe-card-header-padding`、`--pe-card-wrapper-border`、`--pe-card-wrapper-shadow`。

```html
<pe-card title="考试信息" shadow="hover" bordered>
  <div>内容</div>
</pe-card>

<pe-card thin>
  <div>无 header 的视频卡片</div>
</pe-card>
```

**手机版**：`phone/pe-phone-card.js`，同样注册 `<pe-card>`，在桌面属性基础上增加：

| 属性 | 说明 |
| --- | --- |
| `clickable` | 可点击态/键盘交互 |
| `loading` | 卡片加载态 |
| `variant` | 卡片视觉变体 |
| `padding` | 内边距 |
| `radius` | 圆角 |
| `background` | 背景 |
| `border` | 边框 |

插槽：`header`、默认、`overlay`。

**不要同时引入两个文件。** 手机页面用 `module/phone.base.js` 或只引 `phone/pe-phone-card.js`。

### 5.2 `pe-form`

`pe-form` 是表单容器，不是字段组件。字段仍用 `pe-input`、`pe-select`、`pe-thumb` 等。

| 属性 | 默认 | 说明 |
| --- | --- | --- |
| `labelWidth` | `80px` | 统一标签宽度 |
| `labelPosition` | `right` | `left/right/top` 等 |
| `disabled` | `false` | 禁用态 |
| `submitBar` | `false` | 是否渲染底部操作区 |
| `scrollToError` | `true` | 校验失败后滚动到首个错误字段 |

插槽：默认、`actions`（覆盖默认提交/重置按钮）。

事件：

| 事件 | detail | 说明 |
| --- | --- | --- |
| `pe-submit` | `values` | 校验通过 |
| `pe-submit-error` | `{errors, values}` | 校验失败 |
| `pe-reset` | 无 | 重置 |

方法：`getValues()`、`setValues(obj)`、`validate()`、`validateField(name)`、`clearValidate()`、`reset()`。

字段规则支持三种写法：

```html
<pe-input name="email" label="邮箱" rules="required|email|max:50"></pe-input>
```

```js
input.rules = ['required', 'email', {max: 50, message: '最多 50 个字符'}];
```

```js
input.rules = {required: true, email: true, max: 50};
```

内置规则：`required`、`nullable`、`email`、`phone`、`url`、`numeric`、`integer`、`string`、`boolean`、`array`、`min:n`、`max:n`、`in:a,b,c`、`not_in:a,b,c`。

前端会跳过 `regex`、`unique`、`exists`、`active_url`、`confirmed`，这些交给 PHP 后端校验。

自定义规则注意：源码注释写了 `Pe.validator.extend('ruleName', fn)`，但项目内**没有实现 `Pe.validator`**。组件只会在 `window.Pe.validator` 存在时调用其 `has(name)` 和 `run(name,value,params,field)`。要用自定义规则，必须自行提供：

```js
Pe.validator = {
  has: name => name === 'even',
  run: async (name, value) => ({valid: Number(value) % 2 === 0, message: '必须是偶数'})
};
```

完整示例：

```html
<pe-form id="examForm" label-width="90px" submit-bar>
  <pe-input name="title" label="标题" rules="required|max:50"></pe-input>
  <pe-select name="category" label="分类" rules="required"></pe-select>
  <pe-thumb name="cover" label="封面" accept="image/*"></pe-thumb>
</pe-form>
```

```js
const form = document.getElementById('examForm');
form.setValues({title: '模拟考试', category: '1'});

form.addEventListener('pe-submit', async event => {
  const values = event.detail;      // 已按 name 收集
  await Pe.utils.withLoading(() => request.post('index.php/exam/app/save', values));
});

form.addEventListener('pe-submit-error', event => {
  console.warn(event.detail.errors);
});
```

字段收集细节：

- 只有带 `name` 的子元素会被收集。
- 字段有 `getValue()` 时优先调用。
- `name` 支持 `a.b`、`a[b]` 路径写法，`getValues()` 会生成嵌套对象。
- `pe-thumb` 是 `formAssociated` 元素，但 `pe-form` 仍按上述规则读取它的值。

### 5.3 `pe-table` 与 `pe-phone-table`

**桌面版 `pe-table`：**

```js
const table = document.getElementById('questionTable');
table.rowKey = 'questionid';
table.selectable = true;
table.columns = [
  {key: 'questionid', title: 'ID', width: '80px'},
  {key: 'questiontitle', title: '题目'},
  {key: 'questiontime', title: '时间', sortable: true},
  {
    key: 'status',
    title: '状态',
    render: value => value === '1' ? '已发布' : '草稿'
  }
];
table.data = rows;

table.addEventListener('pe-select', event => {
  console.log(event.detail.selectedKeys, event.detail.selectedRows);
});
table.addEventListener('pe-sort', event => {
  console.log(event.detail.key, event.detail.order); // asc / desc / ''
});
```

要点：

- `rowKey` 必须真实存在于每行数据，否则选择功能会警告并可能异常。
- 点击可排序列会在组件内部对 `data` 做本地排序，同时派发 `pe-sort`。
- `getSelectedKeys()` 返回当前选中 key 数组；`clearSelection()` 清空。
- `emptyText` 为空时显示默认空态。

**手机版 `pe-phone-table`：**

沿用同一套 `columns/data/rowKey` 约定，把桌面表格改成纵向卡片列表，不渲染表头与列宽。

- 事件：`pe-select` `{selectedKeys,selectedRows}`、`pe-row-click` `{row,index,key}`
- 方法：`getSelectedKeys()`、`clearSelection()`
- 列仍支持 `render(value,row,index)`；`title` 会作为卡片字段标签。

### 5.4 `pe-select`、`pe-phone-select`、`pe-phone-picker`

**`pe-select`（桌面）：**

```js
const select = document.getElementById('category');
select.options = [
  {label: '一级', value: '1'},
  {label: '二级', value: '2', disabled: true}
];
select.multiple = true;
select.value = ['1'];
select.clearable = true;

select.addEventListener('pe-change', event => {
  console.log(event.detail); // 单选为值，多选为数组
});
```

常用方法：`open()`、`close()`、`clear()`、`focus()`、`blur()`。

**`pe-phone-select`：** 手机表单外壳，内部复用 `pe-phone-picker`。属性：`value`、`options`、`multiple`、`disabled`、`clearable`、`placeholder`、`title`、`label`、`help`、`required`、`error`。事件 `pe-change`，detail 是当前 value。

**`pe-phone-picker`：** 通用底部选择面板。

| 属性 | 说明 |
| --- | --- |
| `open` | 是否打开 |
| `title` | 标题 |
| `columns` | 单列或多列选项 |
| `value` | 统一用数组表示当前选择 |
| `multiple` | 多选 |
| `confirmText` / `cancelText` | 按钮文案 |
| `showClose` / `maskClosable` | 关闭按钮 / 遮罩关闭 |

事件：`pe-confirm` `{value,labels}`、`pe-cancel`、`pe-change`。方法：`show()`、`close()`。

### 5.5 弹层：`pe-modal`、`pe-drawer`、`pe-phone-sheet`

**桌面确认/编辑框：**

```html
<pe-modal id="editModal" title="编辑" width="560px">
  <div>正文</div>
  <div slot="footer">
    <pe-button id="cancelBtn">取消</pe-button>
    <pe-button id="saveBtn" type="primary">保存</pe-button>
  </div>
</pe-modal>
```

```js
const modal = document.getElementById('editModal');
modal.open = true;

document.getElementById('cancelBtn').addEventListener('pe-click', () => modal.close());
document.getElementById('saveBtn').addEventListener('pe-click', save);
modal.addEventListener('pe-confirm', save);
```

`pe-modal` 也提供 `openModal()` 方法；`pe-drawer`、`pe-phone-sheet` 提供 `close()`。`open` 属性是最稳妥的开关方式。

**手机底部弹层：`pe-phone-sheet`**

- 属性：`open`、`title`、`height`、`showClose`
- 插槽：`header`、默认、`footer`
- 事件：`pe-open`、`pe-close`
- 方法：`close()`
- 打开时会锁定页面滚动

### 5.6 树与课程树

**`pe-tree` 数据：**

```js
tree.nodeKey = 'id';
tree.checkable = true;
tree.showCheckbox = true;
tree.data = [
  {
    id: 1,
    label: '第一章',
    children: [
      {id: 11, label: '第一节'},
      {id: 12, label: '第二节'}
    ]
  }
];
```

默认字段映射为 `id`、`label`、`children`。字段不同名时用 `props`：

```js
tree.props = {label: 'name', children: 'items'};
```

事件：

- `pe-node-click` `{key,node,selected}`
- `pe-expand-change` `{key,node,expanded}`
- `pe-check-change` `{key,node,checked,checkedKeys}`

**`pe-course-tree` / `pe-phone-course-tree` 使用课程节点字段，不是通用 `label`：**

| 字段 | 说明 |
| --- | --- |
| `courseid` | 节点 key |
| `coursetitle` | 显示标题 |
| `coursetype` | `dir` 为目录；`video` 为视频；其他为内容 |
| `children` | 子节点 |
| `coursemeta` | 时长文案 |
| `logstatus` | 学习状态，`>=1` 时显示完成 |
| `logprogress` | 进度文本，如 `1/5` |

`pe-course-tree` 根属性：`data`、`defaultExpandedKeys`、`defaultExpandDir`、`activeKey`、`onPractice`。
`pe-phone-course-tree` 根属性：`data`、`nodeKey`、`props`、`activeKey`、`expandedKeys`、`defaultExpandAll`、`disabled`、`showPractice`、`emptyText`。

课程树事件：`pe-node-click` `{key,node}`、`pe-expand-change`、`pe-practice` `{key,node}`。

### 5.7 `pe-video` 与课程内容区

`pe-video` 关键属性：

- 基础：`src`、`poster`、`type`、`controls`、`autoplay`、`loop`、`muted`
- 布局：`fluid`、`aspectRatio`、`shadow`、`bordered`
- 播放控制：`currentTime`、`noSeek`、`playsinline`、`preload`、`crossorigin`
- 高级：`options` 透传给播放器

事件：

- `player-ready` `{player}`
- 转发 `video-play`、`video-pause`、`video-ended`、`video-timeupdate`、`video-volumechange`、`video-seeked`、`video-seeking`、`video-waiting`、`video-canplay`、`video-error`

方法：`play()`、`pause()`、`seekTo(seconds)`、`seekAndPlay(seconds)`、`getCurrentTime()`、`getPlayer()`。

`pe-course-page` 根据 `course.coursetype` 渲染：

- `video`：使用 `pe-video`，`src=course.coursepath`
- `md`：把 `course.coursedescribe` 当 Markdown
- 其他：把 `course.coursedescribe` 当 HTML 片段

视频进度上报：

```html
<pe-course-page
  id="coursePage"
  progress-url="index.php/course/app/progress"
  complete-url="index.php/course/app/complete"
  report-interval="20">
</pe-course-page>
```

```js
coursePage.course = {
  coursetitle: '第一节',
  coursetype: 'video',
  coursepath: '/uploads/xxx.mp4',
  coursedescribe: ''
};
```

它还会派发 `pe-course-progress`、`pe-course-complete`，payload 含 `type`、`at`、播放进度等字段；`onProgress` / `onComplete` 回调优先于 URL 上报。

## 6. 手机端组件

### 6.1 组件清单

| 标签 | 文件 | 功能 | 关键 API |
| --- | --- | --- | --- |
| `pe-phone-tabbar` | `phone/pe-phone-tabbar.js` | 底部导航 | `items` `[{index,label,icon,href,badge,dot}]`、`activeIndex`、`inline`；事件 `pe-select` |
| `pe-phone-header` | `phone/pe-phone-header.js` | 顶部栏 | `title`、`subtitle`、`back`、`back-href`、`home`、`menu`、`more`、`inline`；slot `left`、`sub`、`actions`；事件 `pe-back`/`pe-header-action` |
| `pe-phone-sheet` | `phone/pe-phone-sheet.js` | 底部弹层 | `open`、`title`、`height`、`showClose`；slot `header`、默认、`footer`；事件 `pe-open`/`pe-close` |
| `pe-phone-drawer` | `phone/pe-phone-drawer.js` | 侧滑抽屉 | `open`、`title`、`width`、`maskClosable`、`showClose`；事件 `pe-open`/`pe-close` |
| `pe-card` | `phone/pe-phone-card.js` | 手机卡片 | 见 5.1；与 base 同标签 |
| `pe-phone-pagination` | `phone/pe-phone-pagination.js` | 加载更多 | `current`、`pageSize`、`total`、`loading`、`finished`、`text`、`loadingText`、`finishedText`；事件 `pe-load-more` |
| `pe-phone-tabs` / `pe-phone-tab-pane` | `phone/pe-phone-tabs.js` | 横向滚动 Tabs | `activeKey`、`type`；子项 `key`、`label`；事件 `change` |
| `pe-phone-table` | `phone/pe-phone-table.js` | 卡片表格 | 见 5.3 |
| `pe-phone-picker` | `phone/pe-phone-picker.js` | 通用底部选择 | 见 5.4 |
| `pe-phone-select` | `phone/pe-phone-select.js` | 手机下拉 | 见 5.4 |
| `pe-phone-cascader` | `phone/pe-phone-cascader.js` | 级联选择 | `options`、`value`、`props`、`placeholder`、`title`、`disabled`、`clearable`、`changeOnSelect`；事件 `pe-change` |
| `pe-phone-dropdown` | `phone/pe-phone-dropdown.js` | 底部动作面板 | `items` `[{label,value,icon,danger,disabled,divider}]`、`title`、`triggerText`、`disabled`、`showClose`；slot `trigger`；事件 `pe-select` `{value,item}` |
| `pe-phone-date-picker` | `phone/pe-phone-date-picker.js` | 原生日期表单 | `value`、`label`、`placeholder`、`min`、`max`、`disabled`、`clearable`、`required`、`error`、`name`；事件 `pe-change` `{value}` |
| `pe-phone-tree` | `phone/pe-phone-tree.js` | 手机树 | `data`、`nodeKey`、`props`、`selectedKeys`、`checkedKeys`、`expandedKeys`、`defaultExpandAll`、`multiple`、`checkable`、`disabled`；事件 `pe-node-click`/`pe-expand-change`/`pe-check-change` |
| `pe-phone-tree-select` | `phone/pe-phone-tree-select.js` | 树选择 | `options`、`value`、`props`、`nodeKey`、`multiple`、`showCheckbox`、`defaultExpandAll`、`disabled`、`clearable`、`placeholder`、`title`；事件 `pe-change` |
| `pe-phone-checkbox-tree` | `phone/pe-phone-checkbox-tree.js` | 复选树表单 | `data`、`value`、`name`、`label`、`help`、`error`、`required`、`disabled`、`defaultExpandAll`、`collectMode`（默认 `leaf`）、`nodeKey`、`nodeLabel`；事件 `pe-change` `{name,value}` |
| `pe-phone-calendar` | `phone/pe-phone-calendar.js` | 手机月历 | `value`、`month`、`firstDay`、`showHeader`、`min`、`max`、`disabled`；事件 `pe-change` `{value,date}` |
| `pe-phone-course-tree` | `phone/pe-phone-course-tree.js` | 课程目录 | 见 5.6；事件 `pe-node-click`、`pe-practice` |
| `pe-phone-course-page` | `phone/pe-phone-course-page.js` | 手机课程内容 | `course`、`autoplay`、`noSeek`、`loop`、`muted`、`emptyText` |
| `pe-phone-transfer` | `phone/pe-phone-transfer.js` | 单列穿梭 | `data` `[{key,label,disabled}]`、`value`、`titles`、`filterable`、`disabled`、`emptyText`；事件 `pe-change` `{value,movedKeys,direction}` |
| `pe-phone-grid` | `phone/pe-phone-grid.js` | 等分网格 | `columns`（默认 2）、`gap`（默认 `12px`） |
| `pe-phone-layout` | `phone/pe-phone-layout.js` | 三段式骨架 | `padding`、`maxWidth`、`background`；slot `header`、默认、`footer` |

### 6.2 base → phone 替代关系

| 桌面 | 手机替代 |
| --- | --- |
| `pe-menu-horizontal` / `pe-menu` | `pe-phone-header` + `pe-phone-tabbar` |
| `pe-modal` / `pe-drawer` / `pe-popup` | `pe-phone-sheet` |
| `pe-pagination` | `pe-phone-pagination` |
| `pe-breadcrumb` | `pe-phone-header` 返回按钮/标题 |
| `pe-tabs` | `pe-phone-tabs` |
| `pe-table` | `pe-phone-table` |
| `pe-select` / `pe-cascader` / `pe-dropdown` | `pe-phone-select` / `pe-phone-cascader` / `pe-phone-dropdown`，底层共用 `pe-phone-picker` |
| `pe-date-picker` | `pe-phone-date-picker` |
| `pe-calendar` | `pe-phone-calendar` |
| `pe-tree` / `pe-tree-select` / `pe-checkbox-tree` | `pe-phone-tree` / `pe-phone-tree-select` / `pe-phone-checkbox-tree` |
| `pe-course-tree` / `pe-course-page` | `pe-phone-course-tree` / `pe-phone-course-page` |
| `pe-grid` / `pe-layout` | `pe-phone-grid` / `pe-phone-layout` |
| `pe-transfer` | `pe-phone-transfer` |
| `pe-splitter` | 不做分栏拖拽，改上下堆叠或 sheet 切换 |

桌面编辑/复杂录入类 `pe-editor`、`pe-md-editor`、`pe-mentions` 手机端不提供。

### 6.3 手机页面的实际接入方式

考试模块手机布局 `app/Exam/Tpls/Phone/Layout.tpl` 的实际顺序：

```html
<base href="/compe12/" />
<script type="module" src="./resources/components/core/pe-core.js"></script>
<script type="module" src="./resources/components/core/pe-dom.js"></script>
<script type="module" src="./resources/components/base/pe-icon.js"></script>
<script type="module" src="./resources/components/base/pe-card.js"></script>
<script type="module" src="./resources/components/base/pe-form.js"></script>
<script type="module" src="./resources/components/phone/pe-phone-utils.js"></script>
```

页面模块脚本通常这样初始化：

```js
Pe.dom.ready(function () {
  // 页面逻辑
});
```

手机页面普遍使用 `<pe-card thin>`、空态卡片和 `<pe-form>`。新增手机页时优先沿用这个骨架，不要重复搭一套。

## 7. 工具与业务辅助类

### 7.1 `phone/pe-phone-utils.js`

默认导出 `Phone`，并挂到 `window.Phone`；同时具名导出 `toast`、`loading`、`confirm`。

| API | 说明 |
| --- | --- |
| `Phone.toast(msg, {type,duration})` | 轻提示，默认 2200ms |
| `toast.success/error/warning/info(msg,duration)` | 分类型提示 |
| `toast.hide()` | 隐藏 |
| `Phone.loading(text)` / `loading.show/hide` | 手机 loading，引用计数，120ms 延迟显示 |
| `loading.withLoading(fn,text)` | 自动 loading 包裹异步 |
| `Phone.confirm(message, options)` | 底部确认框，返回 `Promise<boolean>` |
| `Phone.request(url,data)` | 封装 POST |
| `Phone.upload(url,file,fields)` | `FormData` 上传 |
| `Phone.text(value,fallback)` | 空值兜底 |
| `Phone.userStatusText(status)` | `0未实名/1审核中/2审核驳回/3已实名` |
| `Phone.openSheet(id)` / `closeSheet(id)` | 开关 sheet |
| `Phone.fail(error)` | 错误 toast |
| `Phone.hide()` | 同时隐藏 toast、loading、confirm |

`confirm` 支持 `{title,message,confirmText,cancelText,maskClosable}`。

### 7.2 `model/dynamicpager.js`

默认导出 `DynamicPager`，用于“列表 HTML 容器 + 分页器 + 接口”的通用加载。

```js
import DynamicPager from '../../resources/components/model/dynamicpager.js';

const pager = new DynamicPager(
  document.getElementById('listBox'),
  document.getElementById('pager'),
  {
    data: 'index.php/exam/app/list',
    dataList: 'index.php/exam/app/list'
  },
  (data, element) => {
    element.innerHTML = renderRows(data);
  }
);
```

主要方法：

- `setRender(fn)`：同时写 `dom.rend`
- `setSearch(obj)` / `resetSearch()` / `getSearch()`
- `getData(params)`：需要 `urls.data`
- `getDataList()`：需要 `urls.dataList`，自动写 `dom.data`、分页器状态和 `search.page/limit`
- `fetch(url, params)`

`getDataList` 在返回空页且 `page > 1` 时会回退重取。

### 7.3 `model/tablepager.js`

默认导出 `TablePager`，在 `DynamicPager` 基础上绑定 `pe-table`：

```js
import TablePager from '../../resources/components/model/tablepager.js';

const pager = new TablePager(
  document.getElementById('questionTable'),
  document.getElementById('pager'),
  {data: 'index.php/exam/app/list'},
  columns
);
```

额外方法：`getSelectedKeys()`、`clearSelectedKeys()`、`add()`、`modify()`、`delete(ids)`、`fetch()`。
`setColumns(cols)` 会同时写 `table.columns`。

### 7.4 `module/course/category.js`

文件内类名为 `TablePager`，但默认导出 `CategoryTablePager`。构造：`(table, pager, urls)`。
方法：`setSearch`、`resetSearch`、`getSearch`、`getDataList`（使用 `urls.data`）、`add`、`modify`、`delete`。

### 7.5 `module/course/course.js`

默认导出 `CourseRender`，用于把课程列表构建成树。

- 构造：`new CourseRender(courseList)`
- `update(list)` 重新构建树
- `getCourseTree()` 获取树
- 把 `coursemodule ?? 'unknown'` 映射为 `coursetype`
- 按 `courseid` / `coursedirid` 组树
- `findFirstNonDirDeep` 找第一个非目录节点

## 8. 常用组合模式

### 8.1 桌面“列表 + 分页 + 批量操作”

```html
<pe-card thin>
  <pe-table id="listTable" row-key="id" selectable></pe-table>
</pe-card>
<pe-pagination id="listPager" show-total show-size-changer></pe-pagination>
```

```js
const table = document.getElementById('listTable');
const pager = document.getElementById('listPager');

table.columns = columns;
table.data = rows;
pager.total = total;
pager.current = page;
pager.addEventListener('pe-change', event => load(event.detail.current, event.detail.pageSize));
```

### 8.2 桌面“编辑表单 + 弹窗”

```js
Pe.utils.confirm({
  title: '删除确认',
  content: '删除后不可恢复，确定继续？',
  okType: 'danger'
}).then(ok => {
  if (ok) request.post('index.php/exam/app/delete', {id});
});
```

### 8.3 手机“导航 + 卡片列表 + 加载更多”

```html
<pe-phone-header title="我的考试"></pe-phone-header>
<pe-phone-tabs active-key="all">
  <pe-phone-tab-pane key="all" label="全部"></pe-phone-tab-pane>
  <pe-phone-tab-pane key="done" label="已完成"></pe-phone-tab-pane>
</pe-phone-tabs>
<pe-phone-table id="examList"></pe-phone-table>
<pe-phone-pagination id="examPager"></pe-phone-pagination>
```

```js
const table = document.getElementById('examList');
table.rowKey = 'examid';
table.columns = [
  {key: 'examname', title: '考试'},
  {key: 'score', title: '成绩'},
  {key: 'status', title: '状态', render: v => v === '1' ? '已完成' : '未完成'}
];
table.data = rows;

document.getElementById('examPager').addEventListener('pe-load-more', loadMore);
```

### 8.4 手机“底部选择”

```js
const picker = document.getElementById('picker');
picker.columns = [
  {label: '选项 A', value: 'a'},
  {label: '选项 B', value: 'b'}
];
picker.value = ['a'];
picker.show();

picker.addEventListener('pe-confirm', event => {
  console.log(event.detail.value, event.detail.labels);
});
```

### 8.5 手机提示与确认

```js
Phone.toast.success('保存成功');
Phone.loading.show('提交中...');
try {
  await Phone.request('index.php/exam/app/save', values);
} catch (error) {
  Phone.fail(error);
} finally {
  Phone.loading.hide();
}

const ok = await Phone.confirm('确定删除这条记录？', {confirmText: '删除'});
```

## 9. 已知问题与避坑清单

1. **`Pe.dom.whenDefined` 会自动补 `pe-`**，传 `'table'` 而不是 `'pe-table'`；`load` 则依赖 `componentBase` 拼接 `pe-` 前缀。
2. **`componentBase` 默认是相对路径 `../base/pe-`**，深层页面容易拼错，建议设置 `/compe12/resources/components/base/pe-`。
3. **`pe-card` 双实现冲突**：`base/pe-card.js` 与 `phone/pe-phone-card.js` 同注册 `<pe-card>`，只保留一个。
4. **`slotParser.js` 不是 ESM**：只能经典脚本加载，使用全局 `SlotParser`。
5. **`pe-breadcrumb.items` 不是响应式属性**：赋值后调用 `requestUpdate()` 才会重新渲染。
6. **`pe-steps` 当前是半成品**：渲染固定三步示例，没有读取 slot，`status` 属性也未参与状态计算；需要真实步骤条时先改组件。
7. **`pe-date-picker`（base）不是标准表单字段**：没有 `name/required`，需要手机表单能力用 `pe-phone-date-picker`。
8. **`pe-tabs` / `pe-menu` 的 `change`、`pe-select` 是手写 `dispatchEvent`，不冒泡**：监听要直接绑定到组件，不要指望在 `document` 上代理。
9. **`pe-table` 的 `rowKey` 必须存在**：缺失时不会自动回退索引，选择功能会异常。
10. **`pe-form` 的自定义规则没有内置实现**：`Pe.validator` 需要外部提供 `has/run`。
11. **手机端不要用 `Pe.dom.bootstrap` 加载 `phone/` 组件**：`whenDefined` 会再补一次 `pe-`，且 `componentBase` 不含 phone 路径；直接 `import` + `customElements.whenDefined('pe-phone-table')`。
12. **不要遍历备份文件找 API**：`pe-editor.js.bak`、`pe-editor1.js`、`tmpSelect.js`、`pe-request2.js` 不是正式实现。

## 10. 新增组件时的最小检查

1. 继承 `Pe.LitElement`，用 `Pe.define('pe-xxx', Class)` 注册。
2. 文件放在正确目录：桌面/通用放 `base/`，手机专用放 `phone/`。
3. 对外事件用 `Pe.emit(this, 'pe-xxx', detail)`，detail 用对象，避免位置参数。
4. 表单字段提供 `name`、`label`、`error`、`rules`，并尽量实现 `getValue()`。
5. 手机端如替代桌面组件，接入 `module/phone.base.js`，并在本文档第 6 节补一行。
6. 组件完成后更新本文档：总表补一行，高频组件补“属性/事件/方法/示例”，已知问题补一条。

## 11. 快速索引

- 找组件：先在第 4、6 节按功能分组表搜索标签名。
- 找图标名：打开 `base/icon.html`。
- 找手机端替代：看 6.2。
- 找主题变量：看 3.5。
- 找表单规则：看 5.2。
- 找请求封装：看 3.3。
- 找分页类：看 7.2–7.5。
- 找真实页面写法：参考 `app/Exam/Tpls/Phone/Layout.tpl` 及对应页面模板。
