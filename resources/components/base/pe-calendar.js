// components/data/pe-calendar.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-calendar 日历
 *
 * @prop {String}  value      - 当前选中日期，格式 YYYY-MM-DD
 * @prop {String}  month      - 当前展示月份，格式 YYYY-MM
 * @prop {Number}  firstDay   - 每周起始日：0=周日，1=周一
 * @prop {Boolean} showHeader - 是否显示头部
 *
 * @event pe-change - detail: { value, date }
 */
export class PeCalendar extends Pe.LitElement {
  static properties = {
    value: { type: String },
    month: { type: String },
    firstDay: { type: Number },
    showHeader: { type: Boolean },

    _viewDate: { state: true }
  };

  static styles = css`
    :host {
      display: block;
      font-family: inherit;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
    }

    .pe-calendar {
      background: var(--pe-bg-color, #fff);
      border: 1px solid var(--pe-border-color, #e4e7ed);
      border-radius: 4px;
      overflow: hidden;
    }

    .pe-calendar__header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 12px 16px;
      border-bottom: 1px solid var(--pe-border-color, #e4e7ed);
    }

    .pe-calendar__title {
      font-size: 16px;
      font-weight: 500;
      color: var(--pe-text-color, #303133);
    }

    .pe-calendar__nav {
      display: flex;
      gap: 8px;
    }

    .pe-calendar__nav-btn {
      width: 28px;
      height: 28px;
      border: 1px solid var(--pe-border-color, #dcdfe6);
      border-radius: 4px;
      background: #fff;
      color: var(--pe-text-color, #606266);
      cursor: pointer;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 14px;
      transition: border-color 0.2s, color 0.2s;
    }

    .pe-calendar__nav-btn:hover {
      border-color: var(--pe-color-primary, #409eff);
      color: var(--pe-color-primary, #409eff);
    }

    .pe-calendar__table {
      width: 100%;
      border-collapse: collapse;
      table-layout: fixed;
    }

    .pe-calendar__weekday {
      padding: 8px 0;
      text-align: center;
      font-size: 12px;
      color: var(--pe-text-secondary, #909399);
      border-bottom: 1px solid var(--pe-border-color, #ebeef5);
    }

    .pe-calendar__cell {
      padding: 4px;
      text-align: center;
      vertical-align: top;
      height: 80px;
      border: 1px solid var(--pe-border-color, #ebeef5);
      cursor: pointer;
      transition: background 0.2s;
    }

    .pe-calendar__cell:hover {
      background: var(--pe-bg-color-hover, #f5f7fa);
    }

    .pe-calendar__cell--outside {
      color: var(--pe-text-placeholder, #c0c4cc);
    }

    .pe-calendar__cell--today .pe-calendar__day {
      color: var(--pe-color-primary, #409eff);
      font-weight: 600;
    }

    .pe-calendar__cell--selected {
      background: var(--pe-color-primary-light, #ecf5ff);
    }

    .pe-calendar__day {
      font-size: 14px;
      line-height: 1.4;
    }

    .pe-calendar__cell-content {
      margin-top: 4px;
      font-size: 12px;
      color: var(--pe-text-secondary, #909399);
    }
  `;

  constructor() {
    super();
    this.value = '';
    this.month = '';
    this.firstDay = 0;
    this.showHeader = true;

    const now = new Date();
    this._viewDate = new Date(now.getFullYear(), now.getMonth(), 1);
  }

  updated(changed) {
    if (changed.has('month') && this.month) {
      const [y, m] = this.month.split('-').map(Number);
      if (y && m) {
        this._viewDate = new Date(y, m - 1, 1);
      }
    }
  }

  get _year() {
    return this._viewDate.getFullYear();
  }

  get _monthIndex() {
    return this._viewDate.getMonth();
  }

  get _title() {
    return `${this._year}年${this._monthIndex + 1}月`;
  }

  get _weekdays() {
    const labels = ['日', '一', '二', '三', '四', '五', '六'];
    const start = this.firstDay % 7;
    return [...labels.slice(start), ...labels.slice(0, start)];
  }

  get _selectedDate() {
    if (!this.value) return null;
    const [y, m, d] = this.value.split('-').map(Number);
    if (!y || !m || !d) return null;
    return new Date(y, m - 1, d);
  }

  _getDaysInMonth(year, month) {
    return new Date(year, month + 1, 0).getDate();
  }

  _getCalendarDays() {
    const year = this._year;
    const month = this._monthIndex;
    const firstDay = this.firstDay % 7;

    const firstOfMonth = new Date(year, month, 1);
    const startWeekday = firstOfMonth.getDay();

    const leadingDays = (startWeekday - firstDay + 7) % 7;

    const prevMonth = month === 0 ? 11 : month - 1;
    const prevYear = month === 0 ? year - 1 : year;
    const prevMonthDays = this._getDaysInMonth(prevYear, prevMonth);

    const days = [];

    for (let i = leadingDays - 1; i >= 0; i--) {
      days.push({
        date: new Date(prevYear, prevMonth, prevMonthDays - i),
        outside: true
      });
    }

    const currentMonthDays = this._getDaysInMonth(year, month);
    for (let d = 1; d <= currentMonthDays; d++) {
      days.push({
        date: new Date(year, month, d),
        outside: false
      });
    }

    const remaining = 42 - days.length;
    const nextMonth = month === 11 ? 0 : month + 1;
    const nextYear = month === 11 ? year + 1 : year;
    for (let d = 1; d <= remaining; d++) {
      days.push({
        date: new Date(nextYear, nextMonth, d),
        outside: true
      });
    }

    return days;
  }

  _formatDate(date) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  _isToday(date) {
    const now = new Date();
    return (
      date.getFullYear() === now.getFullYear() &&
      date.getMonth() === now.getMonth() &&
      date.getDate() === now.getDate()
    );
  }

  _isSelected(date) {
    const selected = this._selectedDate;
    if (!selected) return false;
    return (
      date.getFullYear() === selected.getFullYear() &&
      date.getMonth() === selected.getMonth() &&
      date.getDate() === selected.getDate()
    );
  }

  _prevMonth() {
    this._viewDate = new Date(this._year, this._monthIndex - 1, 1);
    this._emitMonthChange();
  }

  _nextMonth() {
    this._viewDate = new Date(this._year, this._monthIndex + 1, 1);
    this._emitMonthChange();
  }

  _prevYear() {
    this._viewDate = new Date(this._year - 1, this._monthIndex, 1);
    this._emitMonthChange();
  }

  _nextYear() {
    this._viewDate = new Date(this._year + 1, this._monthIndex, 1);
    this._emitMonthChange();
  }

  _onCellClick(date) {
    const value = this._formatDate(date);
    this.value = value;

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        detail: { value, date: new Date(date) },
        bubbles: true,
        composed: true
      })
    );
  }

  _emitMonthChange() {
    const month = `${this._year}-${String(this._monthIndex + 1).padStart(2, '0')}`;
    this.month = month;

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        detail: { month, year: this._year, monthIndex: this._monthIndex },
        bubbles: true,
        composed: true
      })
    );
  }

  render() {
    const days = this._getCalendarDays();
    const weeks = [];
    for (let i = 0; i < days.length; i += 7) {
      weeks.push(days.slice(i, i + 7));
    }

    return html`
      <div class="pe-calendar">
        ${this.showHeader
          ? html`
              <div class="pe-calendar__header">
                <div class="pe-calendar__title">${this._title}</div>
                <div class="pe-calendar__nav">
                  <button
                    type="button"
                    class="pe-calendar__nav-btn"
                    @click=${this._prevYear}
                    aria-label="上一年"
                  >
                    «
                  </button>
                  <button
                    type="button"
                    class="pe-calendar__nav-btn"
                    @click=${this._prevMonth}
                    aria-label="上个月"
                  >
                    ‹
                  </button>
                  <button
                    type="button"
                    class="pe-calendar__nav-btn"
                    @click=${this._nextMonth}
                    aria-label="下个月"
                  >
                    ›
                  </button>
                  <button
                    type="button"
                    class="pe-calendar__nav-btn"
                    @click=${this._nextYear}
                    aria-label="下一年"
                  >
                    »
                  </button>
                </div>
              </div>
            `
          : nothing}

        <table class="pe-calendar__table">
          <thead>
            <tr>
              ${this._weekdays.map(
                (day) => html`<th class="pe-calendar__weekday">${day}</th>`
              )}
            </tr>
          </thead>
          <tbody>
            ${weeks.map(
              (week) => html`
                <tr>
                  ${week.map((item) => {
                    const date = item.date;
                    const cellClasses = {
                      'pe-calendar__cell': true,
                      'pe-calendar__cell--outside': item.outside,
                      'pe-calendar__cell--today': this._isToday(date),
                      'pe-calendar__cell--selected': this._isSelected(date)
                    };

                    return html`
                      <td
                        class=${classMap(cellClasses)}
                        @click=${() => this._onCellClick(date)}
                      >
                        <div class="pe-calendar__day">${date.getDate()}</div>
                        <div class="pe-calendar__cell-content">
                          <slot name=${this._formatDate(date)}></slot>
                        </div>
                      </td>
                    `;
                  })}
                </tr>
              `
            )}
          </tbody>
        </table>
      </div>
    `;
  }
}

Pe.define('pe-calendar', PeCalendar);