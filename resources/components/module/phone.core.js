// components/module/phone.core.js
// 手机端核心入口：运行时内核、请求层、图标与手机端通用工具。
// 由 Style.php 统一注入，模板不再逐个 import。

import '../core/pe-core.js';
import '../core/pe-dom.js';
import request from '../core/pe-request.js';
import '../base/pe-icon.js';
import '../phone/pe-phone-utils.js';

// 统一挂载请求单例，页面内无需再手写 Pe.request
window.Pe.request = request;

export {request};
