// components/form/pe-cascader.js
import { html, css } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-cascader 级联选择器
 * 
 * @prop {Array} options - 级联数据源
 * @prop {Array} value - 选中值数组 (例如: ['zh', 'zhejiang', 'hangzhou'])
 * @prop {Object} props - 配置项 { value: 'value', label: 'label', children: 'children' }
 * @prop {Boolean} disabled - 是否禁用
 * @prop {String} placeholder - 占位符
 * 
 * @event pe-change - 值改变时触发，detail 为当前 value 数组
 */
export class PeCascader extends Pe.LitElement {
  static properties = {
    options:     { type: Array },
    value:       { type: Array },
    disabled:    { type: Boolean, reflect: true },
    placeholder: { type: String },
    props:       { type: Object }, // 字段映射配置
    
    // 内部状态
    _visible:    { state: true },
    _activePath: { state: true }, // 每一级选中的索引数组 [0, 1]
    _inputText:  { state: true }, // 输入框显示的文本
  };

  static styles = css`
    :host {
      display: inline-block;
      position: relative;
      width: 220px;
      font-family: inherit;
      font-size: 14px;
    }

    /* ---- 触发器 ---- */
    .pe-cascader__trigger {
      border: 1px solid var(--pe-border-color, #dcdfe6);
      border-radius: 4px;
      padding: 0 30px 0 15px;
      height: 32px;
      line-height: 30px;
      cursor: pointer;
      background: #fff;
      display: flex;
      align-items: center;
      transition: border-color 0.2s;
      box-sizing: border-box;
    }
    .pe-cascader__trigger:hover { border-color: var(--pe-color-primary, #c0c4cc); }
    :host([disabled]) .pe-cascader__trigger {
      background: var(--pe-bg-disabled, #f5f7fa);
      cursor: not-allowed;
      color: var(--pe-text-disabled, #c0c4cc);
    }
    
    .pe-cascader__value {
      flex: 1;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
      color: var(--pe-text-color, #606266);
    }
    .pe-cascader__placeholder { color: var(--pe-text-placeholder, #c0c4cc); }
    
    .pe-cascader__suffix {
      position: absolute;
      right: 10px;
      top: 50%;
      transform: translateY(-50%) rotate(180deg);
      color: var(--pe-text-placeholder, #c0c4cc);
      font-size: 12px;
      transition: transform 0.3s;
	  display: flex;           /* 新增 */
  align-items: center;     /* 新增 */
  line-height: 1;  
	}
    :host([_visible]) .pe-cascader__suffix { transform: translateY(-50%) rotate(180deg);}

    /* ---- 下拉面板 ---- */
    .pe-cascader__panel {
      position: absolute;
      top: calc(100% + 8px);
      left: 0;
      background: #fff;
      border: 1px solid var(--pe-border-color, #e4e7ed);
      box-shadow: 0 2px 12px rgba(0,0,0,0.1);
      border-radius: 4px;
      z-index: 1000;
      display: flex;
      flex-direction: row; /* 横向排列多级菜单 */
    }

    /* ---- 单列菜单 ---- */
    .pe-cascader__menu {
      min-width: 180px;
      max-height: 204px;
      overflow-y: auto;
      border-right: 1px solid var(--pe-border-color, #e4e7ed);
      padding: 6px 0;
      margin: 0;
      list-style: none;
    }
    .pe-cascader__menu:last-child { border-right: none; }

    .pe-cascader__item {
      padding: 8px 20px;
      cursor: pointer;
      font-size: 14px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      color: var(--pe-text-color, #606266);
      transition: background 0.2s;
    }
    .pe-cascader__item:hover { background: var(--pe-bg-hover, #f5f7fa); }
    
    /* 当前层级选中的项 */
    .pe-cascader__item--active {
      color: var(--pe-color-primary, #409eff);
      font-weight: bold;
    }
    /* 路径上的项（非当前层级但属于选中路径） */
    .pe-cascader__item--in-path { background: var(--pe-bg-hover, #f5f7fa); }

    .pe-cascader__arrow { font-size: 12px; color: #c0c4cc; }
  `;

  constructor() {
    super();
    this.options = [];
    this.value = [];
    this.disabled = false;
    this.placeholder = '请选择';
    this.props = { value: 'value', label: 'label', children: 'children' };
    
    this._visible = false;
    this._activePath = []; // 存储每一级被选中的索引 [indexLevel0, indexLevel1...]
    this._inputText = '';
    
    // 绑定文档点击事件
    this._handleDocClick = this._handleDocClick.bind(this);
  }

  connectedCallback() {
    super.connectedCallback();
    document.addEventListener('click', this._handleDocClick);
  }
  
  disconnectedCallback() {
    super.disconnectedCallback();
    document.removeEventListener('click', this._handleDocClick);
  }

  updated(changedProperties) {
    super.updated(changedProperties);
    // 当外部 value 或 options 变化时，重新计算显示状态
    if (changedProperties.has('value') || changedProperties.has('options')) {
      this._syncStateFromValue();
    }
  }

  /**
   * 核心逻辑：根据 value 数组反推 activePath 和 inputText
   */
  _syncStateFromValue() {
    if (!this.value || this.value.length === 0) {
      this._inputText = '';
      this._activePath = [];
      return;
    }

    let currentList = this.options;
    const newPath = [];
    const labels = [];
    const { value: vKey, label: lKey, children: cKey } = this.props;

    for (let i = 0; i < this.value.length; i++) {
      const targetVal = this.value[i];
      // 在当前层级列表中查找匹配的索引
      const index = currentList.findIndex(item => item[vKey] === targetVal);
      
      if (index === -1) break; // 数据不匹配，停止推导

      newPath.push(index);
      labels.push(currentList[index][lKey]);
      
      // 准备下一级的数据列表
      const nextChildren = currentList[index][cKey];
      if (nextChildren && nextChildren.length > 0) {
        currentList = nextChildren;
      } else {
        break; // 没有子级了
      }
    }

    this._activePath = newPath;
    this._inputText = labels.join(' / ');
  }

  render() {
    return html`
      <div 
        class="pe-cascader__trigger" 
        @click="${this._toggleVisible}"
      >
        <span class="pe-cascader__value ${this._inputText ? '' : 'pe-cascader__placeholder'}">
          ${this._inputText || this.placeholder}
        </span>
        <span class="pe-cascader__suffix"><pe-icon name="collapse"/></span>
      </div>

      ${this._visible ? html`
        <div class="pe-cascader__panel" @click="${e => e.stopPropagation()}">
          ${this._renderMenus()}
        </div>
      ` : ''}
    `;
  }

  /**
   * 渲染所有层级的菜单列
   */
  _renderMenus() {
    const menus = [];
    let currentList = this.options;
    const { children: cKey } = this.props;

    // 始终渲染第一级
    menus.push(this._renderMenuColumn(currentList, 0));

    // 根据 activePath 渲染后续层级
    for (let i = 0; i < this._activePath.length; i++) {
      const index = this._activePath[i];
      const parentItem = currentList[index];
      const nextList = parentItem ? parentItem[cKey] : null;

      // 只有当有子级数据时才渲染下一级面板
      if (nextList && nextList.length > 0) {
        menus.push(this._renderMenuColumn(nextList, i + 1));
        currentList = nextList;
      } else {
        break; 
      }
    }

    return menus;
  }

  /**
   * 渲染单个列的列表项
   * @param {Array} list 当前层级的数据列表
   * @param {Number} levelIndex 当前是第几级（0, 1, 2...）
   */
  _renderMenuColumn(list, levelIndex) {
    const { label: lKey, children: cKey } = this.props;

    return html`
      <ul class="pe-cascader__menu">
        ${list.map((item, index) => {
          const hasChildren = item[cKey] && item[cKey].length > 0;
          
          // 判断样式状态
          const isActive = this._activePath[levelIndex] === index; // 当前列选中的项
          const isInPath = !isActive && this._activePath[levelIndex] !== undefined; // 属于路径但不是当前选中（可选优化）

          return html`
            <li 
              class="pe-cascader__item 
                     ${isActive ? 'pe-cascader__item--active' : ''}"
              @mouseenter="${() => this._handleHover(levelIndex, index)}"
              @click="${() => this._handleSelect(item, hasChildren)}"
            >
              <span>${item[lKey]}</span>
              ${hasChildren ? html`<span class="pe-cascader__arrow">&gt;</span>` : ''}
            </li>
          `;
        })}
      </ul>
    `;
  }

  // ==================== 事件处理 ====================

  _toggleVisible() {
    if (this.disabled) return;
    this._visible = !this._visible;
  }

  _handleDocClick(e) {
    if (this._visible && !this.contains(e.target)) {
      this._visible = false;
    }
  }

  /**
   * 鼠标滑过：更新 activePath，实现“滑动展开”效果
   */
  _handleHover(levelIndex, itemIndex) {
    // 截断 path：保留当前层级之前的选择，更新当前层级的索引
    const newPath = [...this._activePath];
    newPath.length = levelIndex; // 截断
    newPath.push(itemIndex);     // 设置当前悬停项
    this._activePath = newPath;
  }

  /**
   * 点击选项：
   * 1. 如果有子级 -> 仅更新路径（展开下一级）
   * 2. 如果是叶子节点 -> 确认选中，更新 value，关闭面板
   */
  _handleSelect(item, hasChildren) {
    const { value: vKey } = this.props;
    
    if (hasChildren) {
      // 有子级时，点击等同于 hover，只负责展开
      // 这里不需要额外代码，因为 hover 已经更新了 _activePath
    } else {
      // 叶子节点：构建完整的 value 数组
      const newValue = [];
      let currentList = this.options;
      
      // 根据当前的 activePath 重新遍历取值，确保数据准确
      for (const index of this._activePath) {
        const currentItem = currentList[index];
        newValue.push(currentItem[vKey]);
        currentList = currentItem[this.props.children] || [];
      }

      this.value = newValue;
      this._visible = false;
      
      // 触发变更事件
      this.dispatchEvent(new CustomEvent('pe-change', { 
        detail: this.value,
        bubbles: true,
        composed: true 
      }));
    }
  }
}

Pe.define('pe-cascader', PeCascader);