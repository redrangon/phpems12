// components/data/pe-timeline.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-timeline 时间线
 *
 * @prop {Boolean} reverse - 是否逆序
 * @prop {String}  mode    - 布局模式：left | right | alternate
 *
 * @slot default - 放置 pe-timeline-item
 */
export class PeTimeline extends Pe.LitElement {
  static properties = {
    reverse: { type: Boolean },
    mode: { type: String }
  };

  static styles = css`
    :host {
      display: block;
      font-family: inherit;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
    }

    .pe-timeline {
      list-style: none;
      margin: 0;
      padding: 0;
    }

    .pe-timeline--alternate ::slotted(pe-timeline-item) {
      --pe-timeline-mode: alternate;
    }

    .pe-timeline--right ::slotted(pe-timeline-item) {
      --pe-timeline-mode: right;
    }
  `;

  constructor() {
    super();
    this.reverse = false;
    this.mode = 'left';
  }

  updated(changed) {
    if (changed.has('reverse') || changed.has('mode')) {
      this._syncItems();
    }
  }

  _syncItems() {
    const slot = this.renderRoot.querySelector('slot');
    if (!slot) return;

    const items = slot
      .assignedElements({ flatten: true })
      .filter((el) => el.localName === 'pe-timeline-item');

    const ordered = this.reverse ? [...items].reverse() : items;

    ordered.forEach((item, index) => {
      item.setAttribute('data-index', String(index));
      item.setAttribute('data-last', String(index === ordered.length - 1));
      item.setAttribute('data-mode', this.mode);
    });
  }

  render() {
    const classes = {
      'pe-timeline': true,
      'pe-timeline--alternate': this.mode === 'alternate',
      'pe-timeline--right': this.mode === 'right'
    };

    return html`
      <div class=${classMap(classes)}>
        <slot @slotchange=${this._syncItems}></slot>
      </div>
    `;
  }
}

Pe.define('pe-timeline', PeTimeline);