// components/phone/pe-phone-calendar.js
// 手机端日历：保留 base pe-calendar 的 value/month/first-day 语义，
// 但改成适合单手点按的 7 列大格子，不渲染桌面端的小尺寸导航。

import {html, css, nothing} from 'lit';

const WEEK_LABELS = ['日', '一', '二', '三', '四', '五', '六'];

class PePhoneCalendar extends Pe.LitElement {
    static properties = {
        value: {type: String},
        month: {type: String},
        firstDay: {type: Number, attribute: 'first-day'},
        showHeader: {type: Boolean, attribute: 'show-header'},
        min: {type: String},
        max: {type: String},
        disabled: {type: Boolean, reflect: true},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            color: var(--pe-phone-text, #1f2937);
        }

        :host([disabled]) {
            opacity: 0.55;
            pointer-events: none;
        }

        .calendar {
            background: #fff;
            border-radius: 16px;
            overflow: hidden;
        }

        .calendar-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 10px 6px 8px;
        }

        .calendar-title {
            font-size: 17px;
            font-weight: 600;
            letter-spacing: 0.02em;
        }

        .calendar-nav {
            display: flex;
            gap: 8px;
        }

        .calendar-nav button {
            width: 36px;
            height: 36px;
            padding: 0;
            border: 0;
            border-radius: 50%;
            background: #f3f4f6;
            color: #4b5563;
            font-size: 18px;
            line-height: 1;
            cursor: pointer;
        }

        .calendar-weekdays {
            display: grid;
            grid-template-columns: repeat(7, 1fr);
            padding: 2px 4px 6px;
            color: #9ca3af;
            font-size: 12px;
            text-align: center;
        }

        .calendar-grid {
            display: grid;
            grid-template-columns: repeat(7, 1fr);
            gap: 2px;
            padding: 0 4px 8px;
        }

        .calendar-day {
            position: relative;
            min-height: 44px;
            padding: 0;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: #374151;
            font-size: 15px;
            font-family: inherit;
            cursor: pointer;
        }

        .calendar-day:active {
            background: #ecfdf5;
        }

        .calendar-day.is-muted {
            color: #d1d5db;
        }

        .calendar-day.is-today {
            color: #0f766e;
            font-weight: 600;
        }

        .calendar-day.is-selected {
            background: #0f766e;
            color: #fff;
            font-weight: 600;
        }

        .calendar-day:disabled {
            color: #d1d5db;
            cursor: default;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.month = '';
        this.firstDay = 1;
        this.showHeader = true;
        this.min = '';
        this.max = '';
        this.disabled = false;
    }

    _pad(n) {
        return String(n).padStart(2, '0');
    }

    _todayString() {
        const d = new Date();
        return `${d.getFullYear()}-${this._pad(d.getMonth() + 1)}-${this._pad(d.getDate())}`;
    }

    _viewMonth() {
        const source = this.month || this.value || this._todayString();
        const m = String(source).match(/^(\d{4})-(\d{1,2})/);
        if (!m) {
            const d = new Date();
            return {year: d.getFullYear(), month: d.getMonth() + 1};
        }
        return {year: Number(m[1]), month: Number(m[2])};
    }

    _monthString(year, month) {
        return `${year}-${this._pad(month)}`;
    }

    _dateString(year, month, day) {
        return `${year}-${this._pad(month)}-${this._pad(day)}`;
    }

    _isDisabled(date) {
        if (this.min && date < this.min) return true;
        if (this.max && date > this.max) return true;
        return false;
    }

    _changeMonth(delta) {
        if (this.disabled) return;
        const {year, month} = this._viewMonth();
        const d = new Date(year, month - 1 + delta, 1);
        this.month = this._monthString(d.getFullYear(), d.getMonth() + 1);
    }

    _select(date) {
        if (this.disabled || this._isDisabled(date)) return;
        this.value = date;
        this.month = date.slice(0, 7);
        this.dispatchEvent(new CustomEvent('pe-change', {
            detail: {value: date, date},
            bubbles: true,
            composed: true,
        }));
    }

    _renderCells() {
        const {year, month} = this._viewMonth();
        const first = new Date(year, month - 1, 1);
        const offset = (first.getDay() - Number(this.firstDay || 0) + 7) % 7;
        const days = new Date(year, month, 0).getDate();
        const prevDays = new Date(year, month - 1, 0).getDate();
        const today = this._todayString();
        const cells = [];

        for (let i = offset - 1; i >= 0; i -= 1) {
            const day = prevDays - i;
            cells.push(this._cell(year, month - 1, day, true));
        }
        for (let day = 1; day <= days; day += 1) {
            cells.push(this._cell(year, month, day, false));
        }
        while (cells.length % 7 !== 0) {
            const nextDay = cells.length - offset - days + 1;
            cells.push(this._cell(year, month + 1, nextDay, true));
        }
        return cells;
    }

    _cell(year, month, day, muted) {
        const d = new Date(year, month - 1, day);
        const date = this._dateString(d.getFullYear(), d.getMonth() + 1, d.getDate());
        const selected = date === this.value;
        const today = date === this._todayString();
        const disabled = this._isDisabled(date);
        const classes = [
            'calendar-day',
            muted ? 'is-muted' : '',
            selected ? 'is-selected' : '',
            today ? 'is-today' : '',
        ].filter(Boolean).join(' ');

        return html`
            <button
                class="${classes}"
                type="button"
                ?disabled=${disabled || muted}
                @click=${() => this._select(date)}
            >${day}</button>
        `;
    }

    render() {
        const {year, month} = this._viewMonth();
        const weekdayOffset = Number(this.firstDay || 0);
        const weekdays = [...WEEK_LABELS.slice(weekdayOffset), ...WEEK_LABELS.slice(0, weekdayOffset)];

        return html`
            <div class="calendar">
                ${this.showHeader ? html`
                    <div class="calendar-header">
                        <button class="calendar-nav" type="button" aria-label="上个月" @click=${() => this._changeMonth(-1)}>‹</button>
                        <div class="calendar-title">${year} 年 ${month} 月</div>
                        <button class="calendar-nav" type="button" aria-label="下个月" @click=${() => this._changeMonth(1)}>›</button>
                    </div>
                ` : nothing}
                <div class="calendar-weekdays">
                    ${weekdays.map(label => html`<div>${label}</div>`)}
                </div>
                <div class="calendar-grid">
                    ${this._renderCells()}
                </div>
            </div>
        `;
    }
}

Pe.define('pe-phone-calendar', PePhoneCalendar);
