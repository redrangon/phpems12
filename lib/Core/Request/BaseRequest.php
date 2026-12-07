<?php

namespace PHPEMS\Lib\Core\Request;

use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Utils\FileService\FileUploader;

abstract class BaseRequest
{
    private string $type = 'json';
    protected array $request = [
        'route' => [],
        'data' => [],
        'files' => [],
        'user' => null,
        'store' => []
    ];

    protected function parseFiles($rawFiles): array
    {
        $files = [];
        foreach($rawFiles as $key => $file)
        {
            if(is_array($file['name']))
            {
                foreach($file['name'] as $i => $name)
                {
                    $files[$key][$i] = new FileUploader([
                        'name' => $name,
                        'type' => $file['type'][$i],
                        'tmp_name' => $file['tmp_name'][$i],
                        'error' => $file['error'][$i],
                        'size' => $file['size'][$i],
                    ]);
                }
            }
            else
            {
                $files[$key] = new FileUploader([
                    'name' => $file['name'],
                    'type' => $file['type'],
                    'tmp_name' => $file['tmp_name'],
                    'error' => $file['error'],
                    'size' => $file['size'],
                ]);
            }
        }
        return $files;
    }

    public function getRoute(mixed $key = null):mixed
    {
        if($key !== null && ($this->request['route'][$key]??false))return $this->request['route'][$key];
        return match ($key) {
            'controller' => $this->request['route'][2],
            'action' => $this->request['route'][3],
            'endpoint' => $this->request['route'][1],
            'app' => $this->request['route'][0],
            default => $this->request['route'],
        };
    }

    public function getRawInput():string
    {
        return $this->request['raw']??'';
    }

    public function getRaw():array
    {
        return $this->request['data']??[];
    }

    public function getUser():User
    {
        return $this->request['user']??(new User([]));
    }

    public function setUser(User $user):User
    {
        return $this->request['user'] = $user;
    }

    public function get(mixed $key = null):mixed
    {
        return $this->request['data'][$key] ?? null;
    }

    public function getFile(mixed $key):mixed
    {
        return $this->request['files'][$key] ?? null;
    }

    public function getFiles():array
    {
        return $this->request['files']??[];
    }

    public function __get($key):mixed
    {
        return $this->get($key);
    }

    public function __set($key, $value):void
    {
        $this->request['data'][$key] = $value;
    }

    public function getStore(string $key):mixed
    {
        return $this->request['store'][$key]??null;
    }

    public function setStore(string $key, mixed $value = null): void
    {
        $this->request['store'][$key] = $value;
    }

    public function getType(): string
    {
        return $this->type;
    }
}