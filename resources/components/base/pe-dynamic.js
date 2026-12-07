import {html, nothing} from 'lit';

class PeDynamic extends Pe.LitElement {
    static properties = {
        data: {type: Object},
        rend: {type: Function},
    };

    constructor() {
        super();
    }

    createRenderRoot() {
        return this;
    }

    render() {
        if (this.data == null || typeof this.rend !== 'function') {
            return nothing;   // 保留静态内容（首屏 SEO）
        }
        return this.rend(this.data, this);
    }
}

Pe.define('pe-dynamic', PeDynamic);