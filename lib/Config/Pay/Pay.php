<?php

namespace PHPEMS\Lib\Config\Pay;

use PHPEMS\Lib\Config\Config;

class Pay extends Config
{
    public array $config = [
        'default' => [
            //默认阿里云
            'enable' => true,
            'account' => [
                // 必填-支付宝分配的 app_id
                'appId' => '9021000164635968',
                // 必填-应用私钥 字符串或路径
                'merchantPrivateKey' => 'MIIEogIBAAKCAQEAj8HUXagEnZjmNWSdO7tnikeBhVrM/cuuwNlkXqRUFbK41XB6P7VrDnPgRWKIxdXideLPjfL9I8Y3uWZZGTJ2DmLlfgVPWkU1d4JdrD3gRHmSW3wUVJNF0KPM1HtHoTcH42LGybH7tqLuHrTaufAlq0ir/6EfUGgMmY/1VT+GkBTfL+xlePXBTTMLZZFnIG8XC3NywqhYOyxZSkOKvJo+t4UbvsAPqiDiERalkNKmqBEusupFg9dwxsDbK1X6g0jQimf651qMCAf6IXpzlbRvxKbZOXidSI0meorJ6W7dNMhoRR9iL49MWyTVpGiRx0dhheSZKfdA6UeOyPLCSwU+GQIDAQABAoIBAAVg5yUp6CJNWi+dOBTICjOuQTZQE2Nbf4pPl+XCmDLHoQq7TpebngnIZBe0fBGK0xI+Di3tbXMtM2CIZ8T9klUvdg6k/DcQZ9O02PRczEtDkSpDFi+j4vTPbBZ3FlL90Bm91Fovgo9uwSH8+kICriYebfD+gkFr4yzLqg4qdkplrtF0GcC0fapw9T4Az2RcaoWVckkVNWL4m3JTHDWRbfx1wVd9CyAaXQ2BfVM2RFlqYH8YBjK3TlHLQ4RY48ZS28dgdnCoI+Yj56w+iryETb/N8HTNz6B0oNWhaYLswLZWy5bQCsSwaZurN4J2tkBDQZAe61FlrShBlnTrIi+VaBECgYEA7pIh2B415WmaLsMuiB1s7hNsaDflKk8cQqIR4FZAEsaJ+K5ivF8E1H2vBjelOaL+R8Czfnk+01eaSmk1a9FUQYHDIjjFW0vXiMt8JLoXlMU9+evRR5QMwSOLnBGi/jCI77RZ0Z5svaRaBor2l3dgDDzgyYgxmrsJi0ZVJeGVQ/cCgYEAmkJyGZcR4djh+mTINOs5Zvw0/irDVtR30rJeFhMTORua5YtQGzZ9p7DKTWwDSs7qnHTfxyxEJeFpqkYNVZBFW27vaQ+eUegPQvb2es5ZYeCJ1j83ySYRLLm83grtUYnv7BPxP+Por7KHqIDIWaLaMkU0uyK2WSMY+uVs19j76m8CgYA27XxPVv1PuZWfKJ8hBa1bzysJf70KlbZK/SeigBk2eXGwyO3AsxvYlKtkghFPiOCEwrBQ8Tduz1+dvEVpcoO0pVy5F1sRHxAb1cXaauIdBaC0VwATO9oH6dgt8b2WSrRshBid85zTuPBlSz9lNj3t82JJ5EqPdnrHD0VxeFO2lwKBgBy06M7iUi2ZUtRqFOfkLlZ/8Myr4JY0C+hl0SSCgD1MadL1zf6CcXfXao5l32b4gqiDB3HlRvlVrXhGeQzHQGD3kA4ZHflYGh74Hn5UEEYqpvv738HLF78fAYrAtdFKvh9MxsSBAThRHPW6oY4sxDY+ssVwfEayRV/Leing82B5AoGATLCaSYOP05yXSQZMNoyLT3llPU9ZSwLVL0P57LLLmVmagiJP/4TvS8WVeQIIaK3k8aSUxpzXCB3T/mQF+UFBWjNlp7XzjEZ2o/vcZ2G3lSuuO6FhiO8vb1yEqWbPExrIRcKsUG+V1lHagKkRxIrXGxPylPNjJaH4rF4BEMVnkbk=',
                'alipayPublicKey' => 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA7snTUZRUeIbPQsrPbybLZreXP2SGwjCnbWW0qixzDWbKGzzQ6bOcDc50BrtKNo3krFMfrD/uOHo3A8KNuxcg9aVF8bHvgf7kfiE/NPe5JDNlpN++Dnkdnya98Be/sC/Y56wXpSD3D6tUCjBsBTEd/nu+hcvl99X9eFCOAlx8Xjacw48DH4wsMn0gZFyUf7TB0MiICFbMPEgZK79p6YbJX4e1iowPjPxSLwNYVDu6vHeiZ41xEjNo7LgSxOH2fmU9VD7E6SyNDnbi4mdkBCw2ZyQ5cgmClFzs+DDuAB/e69ThGzUQqQI3GK4TdPtiWIaNfpTf6LCYiR5qAgEC3iae3QIDAQAB',
                // 必填-应用公钥证书 路径
                'merchantCertPath' => PEPATH.'/secret/pay/alipay/appPublicCert.crt',
                // 必填-支付宝公钥证书 路径
                'alipayCertPath' => PEPATH.'/secret/pay/alipay/alipayPublicCert.crt',
                // 必填-支付宝根证书 路径
                'alipayRootCertPath' => PEPATH.'/secret/pay/alipay/alipayRootCert.crt',
                // 选填-默认为正常模式。可选为： NORMAL, SANDBOX
                'mode' => 'SANDBOX',
            ],
            'logger' => [
                'enable' => false,
                'file' => PEPATH . '/storage/logs/alipay.log',
                'level' => 'info', // 建议生产环境等级调整为 info，开发环境为 debug
            ]
        ],
        'wechat' => [
            //微信：证书和商户私钥未配置时保持关闭
            'enable' => false,
            'account' => [
                // 必填-公众号分配的 app_id
                'appId' => 'wx123456789',
                'mchId' => '1414206302',
                'mchSerialNo' => '',
                // 必填-v3商户秘钥
                'apiV3Key' => '72653616204d16975931a46f9296092e',
                // 必填-商户私钥 字符串或路径
                'mchPrivateKeyPath' => PEPATH.'/secret/pay/wechat/merchantPrivateKey.crt',
                // 必填-商户公钥证书路径
                'platformCertPath' => PEPATH.'/secret/pay/wechat/wechatPublicCert.crt',
                // 必填-平台证书序列号，用于校验微信回调请求头
                'platformCertSerial' => '',

                // 选填-默认为正常模式。可选为： NORMAL, SANDBOX
                'mode' => 'SANDBOX',
            ],
            'logger' => [
                'enable' => false,
                'file' => PEPATH . '/storage/logs/wechat.log',
                'level' => 'info', // 建议生产环境等级调整为 info，开发环境为 debug
            ]
        ]
    ];
}