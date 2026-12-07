<?php

namespace PHPEMS\Lib\Core\Request;

class Request extends BaseRequest implements RequestInterface
{
    private string $type = 'request';
    public function __construct()
    {
        $route = $_SERVER['PATH_INFO'] ?? $_SERVER['ORIG_PATH_INFO'] ?? null;
        if($route !== null)
        {
            $route = explode('/', trim($route, '/'));
            $route = array_map(function($item){
                if(preg_match('/^\w+$/', $item))return strtolower($item);
                return null;
            }, $route);
            $route[0] = $route[0]??'core';
            $route[1] = $route[1]??'app';
            $route[2] = $route[2]??'index';
        }
        else
        {
            $route = ['core','app','index'];
        }
        $this->request['route'] = $route;
        $this->request['data'] = $_REQUEST;
        $this->request['files'] = $this->parseFiles($_FILES);
    }
}