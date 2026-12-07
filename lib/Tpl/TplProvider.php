<?php

namespace PHPEMS\Lib\Tpl;

use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\DI\DI;

class TplProvider
{
    public $tpl;

    private function __construct(Tpl $tpl)
    {
        $this->tpl = $tpl;
    }
    public function render($tpl, $data = []): void
    {
        $this->tpl->display($tpl, $data);
    }

    public static function Create():self
    {
        $route = DI(RequestInterface::class)->getRoute();
        $tplDir = PEPATH . '/app/' . ucfirst($route[0]) . '/Tpls/' . ucfirst($route[1]). '/';
        $comDir = PEPATH . '/storage/templates/app/' . ucfirst($route[0]) . '/' . ucfirst($route[1]). '/';
        $config = [
            'template_dir' => $tplDir,
            'compile_dir' => $comDir
        ];
        $tpl = Tpl::getInstance($config);
        return new self($tpl);
    }
}