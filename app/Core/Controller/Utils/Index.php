<?php

namespace PHPEMS\App\Core\Controller\Utils;

use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\Captcha;
use PHPEMS\Lib\Utils\Messenger\MessengerProvider;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];

    static public function getRoutes():array
    {
        return [
            'captcha' => 'Captcha',
            'send' => 'SendMessage',
        ];
    }

    public function SendMessage():array
    {
        $to = $this->request->email??null;
        $message = [
            'subject' => '',
            'content' => '',
        ];
        $result = MessengerProvider::sendMessage($to,$message);
        if($result === true)return [];
        else return $result;
    }

    public function captcha():array
    {
        $captcha = new Captcha();
        $image = $captcha->create();
        $id = $captcha->getId();
        return ['id' => $id, 'image' => $image];
    }

    public function index(): array
    {
        return [];
    }
}