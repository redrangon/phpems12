<?php

namespace PHPEMS\Lib\Utils;

class Style
{
    protected $cssFiles = array();

    protected $jsFiles = array();

    protected $globalCssFiles = array(
        [
            'path' => './resources/components/core/pe-theme.css',
            'weight' => 1
        ]
    );
    protected $globalJsFiles = array(
        [
            'path' => '
                    {
                        "imports": {
                            "lit": "./resources/components/core/lit.min.js",
                            "lit/decorators.js": "./resources/components/core/lit.min.js",
                            "lit/directives/style-map.js": "./resources/components/core/lit.min.js",
                            "lit/directives/class-map.js": "./resources/components/core/lit.min.js",
                            "lit/directives/unsafe-html.js": "./resources/components/core/lit.min.js",
                            "lit/directives/repeat.js": "./resources/components/core/lit.min.js"
                        }
                    }
                ',
            'weight' => 0,
            'type' => 'importmap'
        ]
    );

    protected $defaultCssFiles = array(
        'app' => [
            [
                'path' => './resources/styles/css/app/style.css',
                'weight' => 0
            ],
            [
                'path' => './resources/styles/css/app/layout.css',
                'weight' => 10
            ]
        ],
        'phone' => [
            [
                'path' => './resources/styles/css/phone/layout.css',
                'weight' => 10
            ]
        ],
        'master' => [
            [
                'path' => './resources/styles/css/master/layout.css',
                'weight' => 10
            ]
        ]
    );
    /**
     * 按端注入的聚合入口，组件分组见 resources/components/module/
     */
    protected $defaultJsFiles = array(
        'app' => [
            [
                'path' => './resources/components/module/desktop.core.js',
                'weight' => 1,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.base.js',
                'weight' => 5,
                'type' => 'module'
            ]
        ],
        'phone' => [
            [
                'path' => './resources/components/module/phone.core.js',
                'weight' => 1,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/phone.base.js',
                'weight' => 5,
                'type' => 'module'
            ]
        ],
        'master' => [
            [
                'path' => './resources/components/module/desktop.core.js',
                'weight' => 1,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.base.js',
                'weight' => 5,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.form.js',
                'weight' => 10,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.picker.js',
                'weight' => 11,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.data.js',
                'weight' => 12,
                'type' => 'module'
            ],
            [
                'path' => './resources/components/module/desktop.rich.js',
                'weight' => 13,
                'type' => 'module'
            ]
        ]
    );

    /**
     * 类型: app | master | mobile
     * @var string
     */
    private $UA = 'app';

    public function __construct(string $UA = null)
    {
        $this->setUA($UA);
    }

    public function setUA(string $UA): void
    {
        $this->UA = match ($UA){
            'phone','master' => $UA,
            default => 'app'
        };
    }

    /**
     * @param $file = ['path' => '','weight' => 10]
     * @return void
     */
    public function addCssFile(array $file): static
    {
        $this->cssFiles = array_merge($this->cssFiles,$file);
        return $this;
    }
    /**
     * @param $file = ['path' => '','weight' => 10]
     * @return void
     */
    public function addJsFile(array $file): static
    {
        $this->jsFiles = array_merge($this->jsFiles,$file);;
        return $this;
    }

    public function exportCss(): string
    {
        $cssFiles = array_merge($this->cssFiles,$this->globalCssFiles, $this->defaultCssFiles[$this->UA]);
        usort($cssFiles, function($a, $b) {
            return ($a['weight']??0) <=> ($b['weight']??0);
        });
        $css = '';
        foreach ($cssFiles as $file) {
            if($file['path']??false)$css .= '<link rel="stylesheet" href="' . $file['path'] . '" />' . "\n";
        }
        return $css;
    }

    public function exportJs(): string
    {
        $jsFiles = array_merge($this->jsFiles,$this->globalJsFiles, $this->defaultJsFiles[$this->UA]);
        usort($jsFiles, function($a, $b) {
            return ($a['weight']??0) <=> ($b['weight']??0);
        });
        $js = '';
        foreach ($jsFiles as $file) {
            if(!($file['path']??false))continue;
            if($file['type'] === 'importmap')$js .= '<script type="importmap">'. "\n". $file['path']. "\n" .'</script>'. "\n";
            else $js .= '<script type="'.($file['type']??'text/javascript').'" src="' . $file['path'] . '"></script>' . "\n";
        }
        return $js;
    }
}