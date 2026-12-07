// components/core/pe-core.js

import {LitElement} from 'lit';

if (!window.Pe) {
    window.Pe = {
        version: '2.0.0',

        config: {
            apiPrefix: '',
            theme: 'default',
            lang: 'zh-CN',
        },

        registry: {},

        define(name, constructor) {
            if (customElements.get(name)) return;

            customElements.define(name, constructor);
            this.registry[name] = constructor;
        },

        emit(element, eventName, detail = {}) {
            element.dispatchEvent(
                new CustomEvent(eventName, {
                    bubbles: true,
                    composed: true,
                    detail,
                })
            );
        },
    };
}

window.Pe.LitElement = LitElement;