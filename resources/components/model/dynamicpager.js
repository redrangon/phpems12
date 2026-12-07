import request from '../core/pe-request.js';
class DynamicPager {
    #dom;
    #pager;
    #search;
    #urls;
    #render;

    constructor(dom,pager,urls,render) {
        this.#pager = pager;
        this.#dom = dom;
        this.#urls = urls??{};
        this.#search = {
            page:1,
            limit:10
        };
        this.setRender(render);
    }

    setRender(render){
        this.#render = render;
        this.#dom.rend = render;
    }

    setSearch(search) {
        this.#search = { ...this.#search, ...search };
    }

    resetSearch(search) {
        this.#search = search;
    }

    getSearch() {
        return this.#search;
    }

    async getData(params){
        if(!this.#urls?.data)throw new Error('缺少url');
        return await request.post(this.#urls.data, params);
    }

    async getDataList()
    {
        if(!this.#urls?.dataList)throw new Error('缺少url');
        const res = await request.post(this.#urls.dataList, this.#search);
        if(res.data?.length > 0 || res.page <= 1){
            this.#dom.data = res.data;
            this.#pager.current = res.page;
            this.#pager.total = res.total;
            this.#pager.pageSize = res.limit;
            this.#search.page = res.page;
            this.#search.limit = res.limit;
        }
        else
        {
            this.#pager.current--;
            this.#search.page = res.page;
            this.#search.limit = res.limit;
            await this.getDataList();
        }
    }

    async fetch(url,params){
        return await request.post(url,params);
    }
}
export default DynamicPager;