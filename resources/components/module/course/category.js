import request from '../../core/pe-request.js';
class TablePager{
    #table;
    #pager;
    #search;
    #urls;
    #cloumns;

    constructor(table,pager,urls) {
        this.#pager = pager;
        this.#table = table;
        this.#urls = urls??{};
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

    async getDataList()
    {
        if(!this.#urls?.data)throw new Error('缺少url');
        const res = await request.post(this.#urls.data, this.#search);
        if(res.data?.length > 0 || res.page <= 1){
            this.#table.data = res.data;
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

    async add(params){
        if(!this.#urls?.add)throw new Error('缺少url');
        await request.post(this.#urls?.add, params);
    }

    async modify(params){
        if(!this.#urls?.modify)throw new Error('缺少url');
        await request.post(this.#urls?.modify, params);
    }
    async delete(ids){
        if(!this.#urls?.delete)throw new Error('缺少url');
        await request.post(this.#urls?.delete, {ids});
    }
}
export default CategoryTablePager;