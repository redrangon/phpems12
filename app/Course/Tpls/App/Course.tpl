{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
<div class="page-main">
    <pe-card thin>
        <pe-breadcrumb id="courseCrumb" data-catid="{$subject.cscatid}" data-noseek="{$subject.csprogress}" data-facemode="{$subject.csfacetime}"></pe-breadcrumb>
    </pe-card>
    <div class="page-main">
        <div style="display: grid; grid-template-columns: minmax(0, 1fr) 360px; gap: 24px;">
            <!-- 左侧播放器 -->
            <div class="course-main">
                <div class="course-player">
                    <div style="width: 100%;">
                        <pe-course-page id="coursePage"{if $subject.csprogress > 0} no-seek{/if}></pe-course-page>
                    </div>
                    <div class="player-info">
                        <h1 id="courseTitle">请选择要学习的内容</h1>
                        <div class="player-meta" id="courseMeta"></div>
                        <div class="player-actions">
                            <button id="finishLesson" class="player-btn finish-btn" type="button" style="display: none;">标记本课时已学完</button>
                        </div>
                    </div>
                </div>
                <div class="course-info-panel" style="display: none;">
                    <pe-tabs active-key="teacher">
                        <pe-tab-pane key="teacher" label="讲师介绍">
                        </pe-tab-pane>
                        <pe-tab-pane key="member" label="学员评价">
                        </pe-tab-pane>
                    </pe-tabs>
                </div>
            </div>

            <!-- 右侧课件列表 -->
            <div class="sidebar course-sidebar">
                <div class="sidebar-header">
                    <h3>课程目录</h3>
                </div>
                <pe-course-tree id="lesson-items" data-subjectid="{$subject.csid}"></pe-course-tree>
            </div>
        </div>
    </div>
</div>
<pe-camera id="cameraBox" verify-url="index.php/course/app/course/verify" field-name="face"></pe-camera>
{/block}
<script type="module">
    {block name="appScript"}
    import peRequest from './resources/components/core/pe-request.js';
    import CourseRender from "./resources/components/module/course/course.js";

    Pe.dom.ready(async function () {
        layOutInit();
        const courseCrumb = document.getElementById("courseCrumb");
        const lessonItems = document.getElementById("lesson-items");
        const coursePage = document.getElementById("coursePage");
        const courseTitle = document.getElementById("courseTitle");
        const courseMeta = document.getElementById("courseMeta");
        const finishBtn = document.getElementById("finishLesson");
        const cameraBox = document.getElementById('cameraBox');
        const noSeek = courseCrumb.dataset.noseek === '1';
        const faceMode = Number(courseCrumb.dataset.facemode) > 0;
        let currentCourse = null;
        let finished = false;

        // 与手机端一致：允许拖动时可手动完成，也保留播放结束自动完成；
        // 不允许拖动或开启实人认证时隐藏手动入口，只保留自动完成。
        const syncFinish = function () {
            if (!currentCourse) {
                if (finishBtn) finishBtn.style.display = 'none';
                return;
            }
            const module = String(currentCourse.coursetype ?? currentCourse.coursemodule ?? '').toLowerCase();
            const autoFinish = module === 'video' && Boolean(currentCourse.coursepath);
            const showFinishBtn = !autoFinish || (!noSeek && !faceMode);
            if (finishBtn) {
                finishBtn.style.display = showFinishBtn ? '' : 'none';
                finishBtn.disabled = finished;
                finishBtn.classList.toggle('done', finished);
                finishBtn.textContent = finished ? '已学完' : '标记本课时已学完';
            }
        };
        cameraBox?.addEventListener('pe-camera-success', () => Pe.utils.success('实人认证通过'));
        await Pe.utils.withMessage(async () => {
            const catId = Number(courseCrumb.dataset.catid) || 0;
            const breadCrumb = await peRequest.post('index.php/course/app/category/bread',{
                catId
            });
            courseCrumb.items = [
                {
                    label: "首页", "href": "index.php"
                },
                {
                    label: "课程", "href": "index.php/course/app"
                },
                ...(breadCrumb??[]).map(item => {
                    return {
                        label: item.title,
                        href: 'index.php/course/app?catId=' + item.id
                    };
                })
            ];
            const courseItems = await peRequest.post('index.php/course/app/course/data',{
                csId:lessonItems.dataset.subjectid
            })
            const courseRender = new CourseRender(courseItems??[]);
            lessonItems.data = courseRender.getCourseTree() ?? [];

            const refreshOutline = function () {
                setTimeout(async() => {
                    const items = await peRequest.post('index.php/course/app/course/data',{
                        csId:lessonItems.dataset.subjectid
                    })
                    courseRender.update(items);
                    lessonItems.data = courseRender.getCourseTree() ?? [];
                },1500)
            };

            const submitFinish = async function (payload) {
                await peRequest.post('index.php/course/app/course/finish', payload);
                coursePage.markCompleted?.();
                finished = true;
                syncFinish();
                refreshOutline();
            };

            finishBtn?.addEventListener('click', async () => {
                if (!currentCourse || finished) return;
                finishBtn.disabled = true;
                try {
                    const payload = {
                        courseid: currentCourse.courseid,
                        coursetype: currentCourse.coursetype,
                        type: 'complete'
                    };
                    if (String(currentCourse.coursetype ?? currentCourse.coursemodule ?? '').toLowerCase() === 'video') {
                        payload.time = Math.floor(Number(coursePage.getCurrentTime?.() ?? 0));
                    }
                    await submitFinish(payload);
                    Pe.utils.success('本课时已学完');
                } catch (err) {
                    finishBtn.disabled = false;
                    Pe.utils.error(err.message || '保存学习进度失败');
                }
            });

            // 类型文案，与 pe-course-tree 的展示保持一致
            const typeLabels = {video: '视频', md: 'MarkDown', html: '图文'};

            // 选中某个课件：把节点交给 pe-course-page，由它按 coursetype 决定渲染视频还是正文
            const selectCourse = async(node) => {
                if (!node || node.coursetype === 'dir') return;   // 目录节点只做展开，不渲染内容
                const course = await peRequest.post('index.php/course/app/course/item',{courseId:node.courseid});
                coursePage.course = course;
                currentCourse = course;
                finished = Number(course.logstatus) > 0;
                syncFinish();
                cameraBox.extraData = {courseid: course.courseid};
                lessonItems.activeKey = course.courseid;
                courseTitle.textContent = course.coursetitle ?? '';
                const label = typeLabels[node.coursetype] ?? node.coursetype ?? '';
                courseMeta.innerHTML = '';
                if (label) {
                    const span = document.createElement('span');
                    span.textContent = label;
                    courseMeta.appendChild(span);
                }
                if (course.coursedescribe && course.coursetype === 'video') {
                    // 视频类型正文不展示，简介放到元信息里
                    const desc = document.createElement('span');
                    desc.textContent = course.coursedescribe;
                    courseMeta.appendChild(desc);
                }
            };

            lessonItems.addEventListener('pe-node-click', e => selectCourse(e.detail?.node));

            coursePage.onProgress = async (payload) => {
                const result = await peRequest.post('index.php/course/app/course/progress',payload);
                if(result.faceVerify === 1)cameraBox.open = true;
            }
            coursePage.onComplete = async (payload) => {
                await submitFinish(payload);
            }


            // 默认打开第一个课件
            const firstCourse = courseRender.findFirstNonDirDeep();
            if (firstCourse) selectCourse(firstCourse);
        });
    });
    {/block}
</script>