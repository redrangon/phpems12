<?php

namespace PHPEMS\Lib\Core\Flow;

use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;

use PHPEMS\Lib\Plugin\Hook\Hook;
use PHPEMS\Lib\Tpl\TplProvider;
use PHPEMS\Lib\Utils\Style;

readonly class Tpl {
    public function __construct(
        private RequestInterface $request
    ){}
    public function handle(callable $next): void
    {
        $result = $next();
        $tpl = $result['tpl'] ?? null;
        $data = $result['data'] ?? [];
        $ModuleConfigClass = MCC($this->request->getRoute('app'));
        $style = new Style($this->request->getRoute('endpoint'));
        $moduleStyle = $ModuleConfigClass::getStyle($this->request->getRoute('endpoint'));
        $data['style'] = [
            'css' => $style->addCssFile($moduleStyle['css'])->exportCss(),
            'js' => $style->addJsFile($moduleStyle['js'])->exportJs(),
            'baseUrl' => Site::getConfig('basePath'),
        ];
        // 电脑端前台统一注入顶栏用户信息：Auth 流已把用户放进 request，未登录为空模型
        if ($this->request->getRoute('endpoint') === 'app') {
            $user = $this->request->getUser();
            $data['user'] = $user->userid ? [
                'userid' => intval($user->userid),
                'username' => (string)$user->username,
                'userphoto' => (string)$user->userphoto,
            ] : null;
        }
        $filtered = Hook::applyFilters('template.data', $data, $result, $tpl);
        if (is_array($filtered)) {
            $data = $filtered;
        }
        Hook::doAction('template.before_render', $tpl, $data);
        TplProvider::Create()->render($tpl, $data);
		exit();
    }
}
