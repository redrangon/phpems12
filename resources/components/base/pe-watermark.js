// components/layout/pe-watermark.js
import { html, css } from 'lit';

export class PeWatermark extends Pe.LitElement {
  static properties = {
    content: { type: String },       // 水印文字
    fontSize: { type: Number },      // 字体大小
    color: { type: String },         // 字体颜色
    rotate: { type: Number },        // 旋转角度
    gapX: { type: Number },          // 水平间距
    gapY: { type: Number },          // 垂直间距
    _imgUrl: { state: true }         // 生成的 Base64 图片地址
  };

  static styles = css`
    :host {
      display: block;
      position: absolute; /* 默认绝对定位，覆盖父级 */
      top: 0; left: 0; right: 0; bottom: 0;
      pointer-events: none; /* 关键：不阻挡鼠标点击 */
      z-index: 9999;        /* 保证在最上层 */
      overflow: hidden;
    }

    .watermark-bg {
      width: 100%;
      height: 100%;
      background-repeat: repeat;
      background-position: 0 0;
    }
  `;

  constructor() {
    super();
    this.content = 'Confidential';
    this.fontSize = 16;
    this.color = 'rgba(0, 0, 0, 0.15)';
    this.rotate = -20;
    this.gapX = 100;
    this.gapY = 100;
    this._imgUrl = '';
  }

  /**
   * 核心：使用 Canvas 生成水印图片
   */
  _generateWatermark() {
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    
    // 计算单个水印单元的尺寸
    // 为了旋转后不裁切，画布需要比文字大一些
    const textWidth = this.content.length * this.fontSize * 1.5; 
    const unitSize = Math.max(textWidth, 100) + this.gapX;
    
    canvas.width = unitSize;
    canvas.height = unitSize;

    if (ctx) {
      ctx.font = `${this.fontSize}px sans-serif`;
      ctx.fillStyle = this.color;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      
      // 移动原点到中心并旋转
      ctx.translate(unitSize / 2, unitSize / 2);
      ctx.rotate((this.rotate * Math.PI) / 180);
      
      ctx.fillText(this.content, 0, 0);
      
      this._imgUrl = canvas.toDataURL('image/png');
    }
  }

  willUpdate(changedProperties) {
    // 当任何配置属性变化时，重新生成图片
    if (changedProperties.has('content') || 
        changedProperties.has('fontSize') || 
        changedProperties.has('color') || 
        changedProperties.has('rotate') || 
        changedProperties.has('gapX') || 
        changedProperties.has('gapY')) {
      this._generateWatermark();
    }
  }

  connectedCallback() {
    super.connectedCallback();
    this._generateWatermark();
    this._initObserver();
  }

  /**
   * 防删除机制：如果水印节点被移除，自动重新添加
   */
  _initObserver() {
    // 简单实现：监听自身是否还在 DOM 中
    // 实际项目中通常会挂载在 document.body 或特定容器上
    this._observer = new MutationObserver(() => {
      if (!this.isConnected) {
        // 如果被移除了，可以尝试重新挂载到 body (可选策略)
        console.warn('PeWatermark was removed! Re-mounting...');
        document.body.appendChild(this);
      }
    });
    
    if (this.parentNode) {
      this._observer.observe(this.parentNode, { childList: true });
    }
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    if (this._observer) this._observer.disconnect();
  }

  render() {
    return html`
      <div 
        class="watermark-bg" 
        style="background-image: url('${this._imgUrl}'); background-size: ${100 + this.gapX}px;"
      ></div>
    `;
  }
}

Pe.define('pe-watermark', PeWatermark);