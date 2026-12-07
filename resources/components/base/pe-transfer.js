// components/form/pe-transfer.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-transfer 穿梭框
 *
 * @prop {Array}  data       - 数据源 [{ key, label, disabled? }]
 * @prop {Array}  value      - 右侧已选中的 key 数组（v-model 风格）
 * @prop {Array}  titles     - 左右标题 ['左侧标题', '右侧标题']
 * @prop {Boolean} filterable - 是否可搜索
 * @prop {Boolean} disabled   - 是否禁用
 *
 * @event pe-change - detail: { value, movedKeys, direction }
 */
export class PeTransfer extends Pe.LitElement {
  static properties = {
    data:       { type: Array },
    value:      { type: Array },
    titles:     { type: Array },
    filterable: { type: Boolean },
    disabled:   { type: Boolean, reflect: true },

    // 内部状态
    _leftChecked:  { state: true },
    _rightChecked: { state: true },
    _leftQuery:    { state: true },
    _rightQuery:   { state: true },
  };

  static styles = css`
    :host {
      display: inline-flex;
      align-items: center;
      font-family: inherit;
      font-size: 14px;
    }
    :host([disabled]) { opacity: 0.6; pointer-events: none; }

    .pe-transfer__panel {
      width: 200px;
      border: 1px solid var(--pe-border-color, #dcdfe6);
      border-radius: 4px;
      background: #fff;
      display: flex;
      flex-direction: column;
      overflow: hidden;
    }

    .pe-transfer__header {
      padding: 0 15px;
      height: 40px;
      line-height: 40px;
      background: var(--pe-bg-hover, #f5f7fa);
      border-bottom: 1px solid var(--pe-border-color, #e4e7ed);
      display: flex;
      align-items: center;
      gap: 8px;
    }
    .pe-transfer__header input[type="checkbox"] { cursor: pointer; }
    .pe-transfer__header-title { flex: 1; color: var(--pe-text-color, #303133); }
    .pe-transfer__header-count { font-size: 12px; color: var(--pe-text-placeholder, #909399); }

    .pe-transfer__filter {
      padding: 8px 10px;
      border-bottom: 1px solid var(--pe-border-color, #e4e7ed);
    }
    .pe-transfer__filter input {
      width: 100%;
      height: 28px;
      border: 1px solid var(--pe-border-color, #dcdfe6);
      border-radius: 3px;
      padding: 0 8px;
      font-size: 13px;
      outline: none;
      box-sizing: border-box;
    }
    .pe-transfer__filter input:focus { border-color: var(--pe-color-primary, #409eff); }

    .pe-transfer__body {
      height: 200px;
      overflow-y: auto;
      padding: 6px 0;
    }

    .pe-transfer__item {
      padding: 4px 15px;
      display: flex;
      align-items: center;
      gap: 8px;
      cursor: pointer;
      line-height: 28px;
      color: var(--pe-text-color, #606266);
    }
    .pe-transfer__item:hover { background: var(--pe-bg-hover, #f5f7fa); }
    .pe-transfer__item--disabled {
      cursor: not-allowed;
      color: var(--pe-text-disabled, #c0c4cc);
    }

    .pe-transfer__buttons {
      padding: 0 10px;
      display: flex;
      flex-direction: column;
      gap: 8px;
    }
    .pe-transfer__button {
      width: 32px;
      height: 32px;
      border-radius: 50%;
      border: 1px solid var(--pe-border-color, #dcdfe6);
      background: #fff;
      cursor: pointer;
      display: flex;
      align-items: center;
      justify-content: center;
      color: var(--pe-text-placeholder, #909399);
      font-size: 14px;
      transition: all 0.2s;
    }
    .pe-transfer__button:hover:not(:disabled) {
      color: var(--pe-color-primary, #409eff);
      border-color: var(--pe-color-primary, #409eff);
    }
    .pe-transfer__button:disabled {
      cursor: not-allowed;
      opacity: 0.5;
    }
  `;

  constructor() {
    super();
    this.data = [];
    this.value = [];
    this.titles = ['列表1', '列表2'];
    this.filterable = false;
    this.disabled = false;

    this._leftChecked = new Set();
    this._rightChecked = new Set();
    this._leftQuery = '';
    this._rightQuery = '';
  }

  // ---- 数据计算 ----

  get _leftData() {
    const rightKeys = new Set(this.value || []);
    return this.data.filter(item => !rightKeys.has(item.key));
  }

  get _rightData() {
    const rightKeys = new Set(this.value || []);
    return this.data.filter(item => rightKeys.has(item.key));
  }

  _filter(list, query) {
    if (!query) return list;
    const q = query.toLowerCase();
    return list.filter(item => String(item.label).toLowerCase().includes(q));
  }

  // ---- 全选逻辑 ----

  _getCheckableKeys(list) {
    return list.filter(item => !item.disabled).map(item => item.key);
  }

  _isAllChecked(checkedSet, list) {
    const checkable = this._getCheckableKeys(list);
    return checkable.length > 0 && checkable.every(key => checkedSet.has(key));
  }

  _toggleAll(side, checked) {
    const list = side === 'left' ? this._leftData : this._rightData;
    const checkable = this._getCheckableKeys(list);
    const next = new Set(side === 'left' ? this._leftChecked : this._rightChecked);

    if (checked) {
      checkable.forEach(key => next.add(key));
    } else {
      checkable.forEach(key => next.delete(key));
    }

    if (side === 'left') this._leftChecked = next;
    else this._rightChecked = next;
  }

  _toggleItem(side, key, disabled, checked) {
    if (disabled) return;
    const target = side === 'left' ? '_leftChecked' : '_rightChecked';
    const next = new Set(this[target]);
    if (checked) next.add(key);
    else next.delete(key);
    this[target] = next;
  }

  // ---- 移动逻辑 ----

  _moveToRight() {
    if (this._leftChecked.size === 0) return;
    const movedKeys = [...this._leftChecked];
    const nextValue = [...(this.value || []), ...movedKeys];

    this.value = nextValue;
    this._leftChecked = new Set();

    this.dispatchEvent(new CustomEvent('pe-change', {
      detail: { value: this.value, movedKeys, direction: 'right' },
      bubbles: true, composed: true,
    }));
  }

  _moveToLeft() {
    if (this._rightChecked.size === 0) return;
    const removed = new Set(this._rightChecked);
    const movedKeys = [...removed];
    const nextValue = (this.value || []).filter(key => !removed.has(key));

    this.value = nextValue;
    this._rightChecked = new Set();

    this.dispatchEvent(new CustomEvent('pe-change', {
      detail: { value: this.value, movedKeys, direction: 'left' },
      bubbles: true, composed: true,
    }));
  }

  // ---- 渲染 ----

  _renderPanel(side, title, list, checkedSet, query, onQuery) {
    const filtered = this._filter(list, query);
    const allChecked = this._isAllChecked(checkedSet, filtered);

    return html`
      <div class="pe-transfer__panel">
        <div class="pe-transfer__header">
          <input
            type="checkbox"
            .checked=${allChecked}
            @change=${e => this._toggleAll(side, e.target.checked)}
          />
          <span class="pe-transfer__header-title">${title}</span>
          <span class="pe-transfer__header-count">${checkedSet.size}/${list.length}</span>
        </div>

        ${this.filterable ? html`
          <div class="pe-transfer__filter">
            <input
              placeholder="请输入搜索内容"
              .value=${query}
              @input=${e => onQuery(e.target.value)}
            />
          </div>
        ` : nothing}

        <div class="pe-transfer__body">
          ${filtered.map(item => {
            const checked = checkedSet.has(item.key);
            const disabled = !!item.disabled;

            return html`
              <div
                class=${classMap({
                  'pe-transfer__item': true,
                  'pe-transfer__item--disabled': disabled,
                })}
                @click=${() => this._toggleItem(side, item.key, disabled, !checked)}
              >
                <input
                  type="checkbox"
                  .checked=${checked}
                  .disabled=${disabled}
                  @click=${e => e.stopPropagation()}
                  @change=${e => this._toggleItem(side, item.key, disabled, e.target.checked)}
                />
                <span>${item.label}</span>
              </div>
            `;
          })}
        </div>
      </div>
    `;
  }

  render() {
    return html`
      ${this._renderPanel(
        'left',
        this.titles?.[0] || '列表1',
        this._leftData,
        this._leftChecked,
        this._leftQuery,
        v => this._leftQuery = v
      )}

      <div class="pe-transfer__buttons">
        <button
          class="pe-transfer__button"
          ?disabled=${this._leftChecked.size === 0}
          @click=${this._moveToRight}
        >&gt;</button>

        <button
          class="pe-transfer__button"
          ?disabled=${this._rightChecked.size === 0}
          @click=${this._moveToLeft}
        >&lt;</button>
      </div>

      ${this._renderPanel(
        'right',
        this.titles?.[1] || '列表2',
        this._rightData,
        this._rightChecked,
        this._rightQuery,
        v => this._rightQuery = v
      )}
    `;
  }
}

Pe.define('pe-transfer', PeTransfer);