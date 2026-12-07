// components/module/desktop.core.js
// 桌面端核心入口：运行时内核、请求层、工具函数与图标。
// 由 Style.php 统一注入，模板不再逐个 import；其它 desktop.* 入口都应先 import 本文件。

import '../core/pe-core.js';
import '../core/pe-dom.js';
import request from '../core/pe-request.js';
import '../core/pe-utils.js';
import '../base/pe-icon.js';
import '../base/pe-loading.js';

// 统一挂载请求单例，页面内无需再手写 Pe.request = peRequest
window.Pe.request = request;

export {request};
