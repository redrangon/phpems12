<?php

namespace PHPEMS\Lib\Utils;

/**
 * 极简 DOCX 生成器。
 *
 * 当前运行环境没有 PHPWord，使用 ZipArchive 手工拼出 Word 能打开的最小 docx。
 * 只支持普通段落、粗体、字号、居中和分页，满足打印版错题本即可。
 */
class DocxProvider
{
    /**
     * @param array<int, array{text:string, bold?:bool, size?:int, align?:string, pageBreak?:bool, spacingAfter?:int}> $paragraphs
     */
    public static function build(array $paragraphs): string
    {
        $body = '';
        foreach ($paragraphs as $paragraph) {
            $text = (string)($paragraph['text'] ?? '');
            $bold = !empty($paragraph['bold']);
            $size = intval($paragraph['size'] ?? 21);
            $align = (string)($paragraph['align'] ?? '');
            $pageBreak = !empty($paragraph['pageBreak']);
            $spacingAfter = intval($paragraph['spacingAfter'] ?? 120);

            $pPr = '<w:pPr><w:spacing w:after="' . $spacingAfter . '" w:line="360" w:lineRule="auto"/>';
            if ($align === 'center') {
                $pPr .= '<w:jc w:val="center"/>';
            }
            if ($pageBreak) {
                $pPr .= '<w:pageBreakBefore/>';
            }
            $pPr .= '</w:pPr>';

            $body .= '<w:p>' . $pPr . self::run($text, $bold, $size) . '</w:p>';
        }

        $document = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
            . ' xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            . '<w:body>' . $body
            . '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
            . '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="720" w:footer="720" w:gutter="0"/>'
            . '</w:sectPr></w:body></w:document>';

        $contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            . '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            . '<Default Extension="xml" ContentType="application/xml"/>'
            . '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
            . '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
            . '</Types>';

        $rootRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
            . '</Relationships>';

        $documentRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
            . '</Relationships>';

        $styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            . '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
            . '<w:docDefaults><w:rPrDefault><w:rPr>'
            . '<w:rFonts w:ascii="Microsoft YaHei" w:eastAsia="Microsoft YaHei" w:hAnsi="Microsoft YaHei"/>'
            . '<w:sz w:val="21"/><w:szCs w:val="21"/><w:lang w:val="zh-CN" w:eastAsia="zh-CN"/>'
            . '</w:rPr></w:rPrDefault></w:docDefaults>'
            . '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>'
            . '</w:styles>';

        $zip = new \ZipArchive();
        $tmp = tempnam(sys_get_temp_dir(), 'docx_');
        if ($tmp === false) {
            throw new \RuntimeException('无法创建临时文件');
        }
        if ($zip->open($tmp, \ZipArchive::CREATE | \ZipArchive::OVERWRITE) !== true) {
            @unlink($tmp);
            throw new \RuntimeException('无法创建 Word 文件');
        }
        $zip->addFromString('[Content_Types].xml', $contentTypes);
        $zip->addFromString('_rels/.rels', $rootRels);
        $zip->addFromString('word/document.xml', $document);
        $zip->addFromString('word/styles.xml', $styles);
        $zip->addFromString('word/_rels/document.xml.rels', $documentRels);
        $zip->close();

        $content = file_get_contents($tmp);
        @unlink($tmp);
        if ($content === false) {
            throw new \RuntimeException('读取 Word 文件失败');
        }
        return $content;
    }

    private static function run(string $text, bool $bold, int $size): string
    {
        $rPr = '<w:rPr><w:rFonts w:ascii="Microsoft YaHei" w:eastAsia="Microsoft YaHei" w:hAnsi="Microsoft YaHei"/>'
            . '<w:sz w:val="' . $size . '"/><w:szCs w:val="' . $size . '"/>'
            . ($bold ? '<w:b/><w:bCs/>' : '')
            . '</w:rPr>';

        $lines = preg_split('/\r\n|\r|\n/', $text);
        $run = '<w:r>' . $rPr;
        foreach ($lines as $index => $line) {
            if ($index > 0) {
                $run .= '<w:br/>';
            }
            $run .= '<w:t xml:space="preserve">' . self::escape($line) . '</w:t>';
        }
        $run .= '</w:r>';
        return $run;
    }

    private static function escape(string $text): string
    {
        return htmlspecialchars($text, ENT_QUOTES | ENT_XML1, 'UTF-8');
    }
}
