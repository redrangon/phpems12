import request from '../core/pe-request.js';
class TablePager{
    #table;
    #pager;
    #search;
    #urls;
    #columns;

    constructor(table,pager,urls,columns) {
        this.#pager = pager;
        this.#table = table;
        this.#urls = urls??{};
        this.#search = {
            page:1,
            limit:10
        };
        this.setColumns(columns);
    }

    setColumns(columns){
        this.#columns = columns;
        this.#table.columns = columns;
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

    getSelectedKeys(){
        return this.#table.getSelectedKeys();
    }

    clearSelectedKeys(){
        this.#table.clearSelection();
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

    async fetch(url,params){
        return await request.post(url,params);
    }
}
export default TablePager;