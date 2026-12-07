import request from '../../core/pe-request.js';
class CourseRender {
    #courseList;
    #courseTree;
    constructor(courseList) {
        this.update(courseList);
    }

    update(courseList) {
        this.#courseList = courseList;
        this.#courseTree = this._buildCourseTree(courseList);
    }

    _buildCourseTree(data){
        const items = data.map(item =>{
            return {
                ...item,
                coursetype:item.coursemodule??'unknown',
                children: []
            };
        });

        // 创建一个以 courseid 为 key 的映射，便于快速查找
        const itemMap = {};
        items.forEach(item => {
            itemMap[item.courseid] = item;
        });

        // 根节点数组
        const roots = [];

        // 遍历所有节点，将其加入父节点的 children 中
        items.forEach(item => {
            if (item.coursedirid === 0) {
                // 根节点
                roots.push(item);
            } else {
                // 找到父节点
                const parent = itemMap[item.coursedirid];
                let thisNode = item;
                while(thisNode.coursetype === 'dir')
                {
                    let parentNode = itemMap[thisNode.coursedirid];
                    if(parentNode?.coursedirid >= 0)
                    {
                        thisNode = parentNode;
                    }
                    else break;
                }
                if (parent) {
                    parent.children.push(item);
                } else {
                    roots.push(item);
                }
            }
        });
        return roots;
    }

    findFirstNonDirDeep(nodes = this.#courseTree) {
        for (const n of nodes || []) {
            if (!n) continue;
            if (n.coursetype !== 'dir') return n;
            if (Array.isArray(n.children) && n.children.length) {
                const found = this.findFirstNonDirDeep(n.children); // 传入子数组
                if (found) return found;
            }
        }
        return null;
    }

    getCourseTree() {
        return this.#courseTree;
    }
}

export default CourseRender;