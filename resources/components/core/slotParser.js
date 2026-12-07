/**
 * slotParser.js - 统一树形解析器
 *
 * 设计理念：
 *   扁平结构 = 树形结构无分叉的特例。因此只保留一套树形解析逻辑，
 *   扁平 DOM 自然退化为「所有节点 children 为空」，无需额外判断。
 *
 * DOM 约定（通过 data-role 标识）：
 *   [data-role="schema"]  列定义容器
 *     [data-role="col"]   列定义，data-field / data-label / data-width / data-align / data-type
 *   [data-role="rows"]    行容器
 *     [data-role="row"]   行
 *       [data-cell="field"]  单元格（值来源：<data> / <time> / 文本）
 *       [data-role="rows"]   子行容器（可选，用于树形）
 *
 * 使用：
 *   const { schema, rows } = SlotParser.parse(document.getElementById('test5'));
 *   // rows 始终是树形数组；扁平数据表现为每个节点无 children 字段
 */
class SlotParser {
    /**
     * 解析 DOM 元素，输出 { schema, rows }
     * rows 为树形数组；扁平结构即「无 children 的树」。
     *
     * @param {HTMLElement} root - 要解析的根元素
     * @param {Object} [options] - 解析配置
     * @param {string} [options.schemaSelector='[data-role="schema"]']
     * @param {string} [options.rowsSelector='[data-role="rows"]']
     * @param {string} [options.colSelector='[data-role="col"]']
     * @param {string} [options.rowSelector='[data-role="row"]']
     * @param {string} [options.cellSelector='[data-cell]']
     * @returns {{ schema: Array, rows: Array }}
     */
    static parse(root, options = {}) {
        const {
            schemaSelector = '[data-role="schema"]',
            rowsSelector = '[data-role="rows"]',
            colSelector = '[data-role="col"]',
            rowSelector = '[data-role="row"]',
            cellSelector = '[data-cell]',
        } = options;

        if (!root || typeof root.querySelector !== 'function') {
            return {schema: [], rows: []};
        }

        const schema = this._parseSchema(root, schemaSelector, colSelector);
        const rowsEl = root.querySelector(rowsSelector);
        if (!rowsEl) return {schema, rows: []};

        const typeMap = this._buildTypeMap(schema);
        const rows = this._parseRows(rowsEl, rowSelector, cellSelector, typeMap, rowsSelector);

        return {schema, rows};
    }

    /**
     * 递归解析行。
     * 扁平 DOM 因无子 rows 容器，递归自然终止于第一层。
     *
     * @private
     */
    static _parseRows(rowsEl, rowSelector, cellSelector, typeMap, rowsSelector) {
        return Array.from(rowsEl.querySelectorAll(`:scope > ${rowSelector}`)).map((rowEl) => {
            const rowData = {};

            // 解析当前行的直接子单元格
            rowEl.querySelectorAll(`:scope > ${cellSelector}`).forEach((cellEl) => {
                const key = cellEl.dataset.cell;
                if (!key) return;

                const {value, html} = this._extractCellValue(cellEl, typeMap[key]);
                rowData[key] = value;
                rowData[`__html_${key}`] = html;
            });

            // 检查当前行内是否直接嵌套子 rows
            const childRowsEl = rowEl.querySelector(`:scope > ${rowsSelector}`);
            if (childRowsEl) {
                const children = this._parseRows(
                    childRowsEl,
                    rowSelector,
                    cellSelector,
                    typeMap,
                    rowsSelector
                );
                // 仅在有子行时挂载 children，保持扁平数据"干净"
                if (children.length) rowData.children = children;
            }

            return rowData;
        });
    }

    /**
     * 解析列定义
     * @private
     */
    static _parseSchema(root, schemaSelector, colSelector) {
        const schemaEl = root.querySelector(schemaSelector);
        if (!schemaEl) return [];

        return Array.from(schemaEl.querySelectorAll(colSelector)).map((el) => ({
            field: el.dataset.field,
            label: el.dataset.label || el.textContent.trim(),
            width: el.dataset.width || '',
            align: el.dataset.align || 'left',
            type: el.dataset.type || 'string',
            ...this._extractCustomData(el.dataset),
        }));
    }

    /**
     * 提取单元格值，返回 { value, html }
     *   <data value="...">    → value 用 data.value，回退 textContent
     *   <time datetime="..."> → value 用 datetime，回退 textContent
     *   纯文本                → value 用 textContent
     *
     * @private
     */
    static _extractCellValue(cellEl, type) {
        const dataEl = cellEl.querySelector('data');
        if (dataEl) {
            const raw = dataEl.value || dataEl.textContent.trim();
            return {
                value: this._castValue(raw, type),
                html: dataEl.innerHTML.trim(),
            };
        }

        const timeEl = cellEl.querySelector('time');
        if (timeEl) {
            const raw = timeEl.getAttribute('datetime') || timeEl.textContent.trim();
            return {
                value: raw,
                html: timeEl.innerHTML.trim(),
            };
        }

        return {
            value: this._castValue(cellEl.textContent.trim(), type),
            html: cellEl.innerHTML.trim(),
        };
    }

    /**
     * 按 schema 声明的类型做转换
     * @private
     */
    static _castValue(value, type) {
        switch (type) {
            case 'number': {
                const n = Number(value);
                return Number.isNaN(n) ? value : n;
            }
            case 'boolean':
                return value === true || value === 'true' || value === '1';
            case 'json':
                try {
                    return JSON.parse(value);
                } catch {
                    return value;
                }
            default:
                return value;
        }
    }

    /**
     * 构建 field → type 映射
     * @private
     */
    static _buildTypeMap(schema) {
        const map = {};
        schema.forEach((col) => {
            if (col.field) map[col.field] = col.type;
        });
        return map;
    }

    /**
     * 提取 data-* 中除保留字段外的自定义数据
     * @private
     */
    static _extractCustomData(dataset) {
        const RESERVED = ['role', 'field', 'label', 'width', 'align', 'type', 'cell'];
        const result = {};
        for (const [key, value] of Object.entries(dataset)) {
            if (!RESERVED.includes(key)) result[key] = value;
        }
        return result;
    }

    // ---------------------------------------------------------------------------
    // 工具方法（可选，供消费方按需使用）
    // ---------------------------------------------------------------------------

    /**
     * 将树形 rows 拍平成数组，附带 __depth 字段。
     * 适用于导出 CSV、渲染平表等场景。
     *
     * @param {Array} rows - parse 返回的 rows
     * @param {number} [depth=0] - 起始深度
     * @returns {Array}
     */
    static flatten(rows, depth = 0) {
        const out = [];
        for (const row of rows || []) {
            const {children, ...rest} = row;
            out.push({...rest, __depth: depth});
            if (children && children.length) {
                out.push(...this.flatten(children, depth + 1));
            }
        }
        return out;
    }

    /**
     * 深度优先遍历树形 rows。
     *
     * @param {Array} rows
     * @param {(row: Object, depth: number, parent: Object|null) => void} visitor
     * @param {number} [depth=0]
     * @param {Object|null} [parent=null]
     */
    static walk(rows, visitor, depth = 0, parent = null) {
        for (const row of rows || []) {
            visitor(row, depth, parent);
            if (row.children && row.children.length) {
                this.walk(row.children, visitor, depth + 1, row);
            }
        }
    }
}

// 兼容 CommonJS / ESM 导出（按项目环境保留其一）
// module.exports = SlotParser;
// export default SlotParser;