// components/module/desktop.rich.js
// 桌面端富媒体入口：编辑器、Markdown、课程页与视频。
// 体积较大（编辑器两个文件合计约 110KB），只在确实需要的页面挂载。
// 实人认证相机（pe-camera）不在本包内，按需单件引入。

import './desktop.core.js';
import '../base/pe-editor.js';
import '../base/pe-md-editor.js';
import '../base/pe-course-page.js';
import '../base/pe-video.js';
import '../base/pe-clipboard.js';
import '../base/pe-carousel.js';
