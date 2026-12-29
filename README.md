# Gilenson

Обработчик типографских символов в HTML согласно общепринятым правилам. Посвящается П.Г.Гиленсону, благодаря
которому русские правила тех. редактуры еще как минимум 20 лет останутся бессмысленно старомодными.

Gilenson расставит в тексте "умные" правильные кавычки (русские - для кириллицы, английские - для латиницы),
заменит "хитрые" пунктуационные символы на типографские и отформатирует знаки типа (c), (tm), телефоны и адреса.

Происходит от [Typografica](http://pixel-apes.com/typografica) от PixelApes. Разметку разбирает HTML5-парсер из
Nokogiri, а текст - парсер с состоянием, поэтому кавычка, открытая до `<b>`, закроется там где нужно.

## Установка

```ruby
gem "gilenson"
```

Нужен Ruby 3.2 или новее. JRuby не поддерживается, потому что в Nokogiri для JRuby нет HTML5-парсера.

## Использование

```ruby
Gilenson.new.process('И вот они таки "приехали"')
# => "И\u00A0вот они\u00A0таки «приехали»"

Gilenson.new(laquo: false).process('И вот они таки "приехали"')
# => "И\u00A0вот они\u00A0таки \"приехали\""
```

На выходе - обычные символы UTF-8, поэтому неразрывные пробелы глазами не видны. `&amp;`, `&lt;`, `&gt;`
и `&quot;` остаются экранированными, а entities, которых нет в таблице глифов (например `&eacute;`), не меняются.
Если нужны entities, отключите `raw_output`:

```ruby
Gilenson.new(raw_output: false).process('И вот они таки "приехали"')
# => "И&#160;вот они&#160;таки &#171;приехали&#187;"
```

Форматтер помнит свои настройки, и их можно менять:

```ruby
formatter = Gilenson.new(dash: false)
formatter.dashglue = false
formatter.configure!(raw_output: false, quotes: false)
formatter.process(text)
```

Настройки, переданные в `process`, действуют только на этот вызов. Ключ `:all` включает или выключает все фильтры
сразу, остальные ключи применяются после него:

```ruby
formatter.process(text, all: false, wordglue: true)
```

Отдельный фильтр можно применить через `apply`:

```ruby
formatter.apply(:wordglue, "Вот так") # => "Вот\u00A0так"
```

Глифы, которые форматтер подставляет, можно менять:

```ruby
formatter.glyph[:nob_open] = "<nobr>"
formatter.glyph[:nob_close] = "</nobr>"
```

Из командной строки:

```
gilensize текст.html > красивый_текст.html
cat текст.txt | gilensize --plain
gilensize --no-raw текст.html > текст_с_entities.html
```

## Фильтры

| Настройка | По умолчанию | Что делает |
|---|---|---|
| `"laquo"` | да | кавычки-ёлочки |
| `"quotes"` | да | кавычки-английские лапки |
| `"inches"` | да | знак дюйма: `17"` |
| `"dash"` | да | короткое тире из отдельно стоящего дефиса |
| `"emdash"` | да | длинное тире из двух дефисов |
| `"arrows"` | да | стрелки из `<-` и `->` |
| `"initials"` | да | тонкие шпации в инициалах |
| `"(c)"` | да | `(c)`, `(r)`, `(tm)` и `(p)` |
| `"+-"` | да | плюс-минус |
| `"degrees"` | да | знак градуса: `+5^C` |
| `"acronyms"` | да | `БСЭ(Большая советская энциклопедия)` станет `<abbr>` с пояснением |
| `"wordglue"` | да | приклеивание коротких слов и сокращений неразрывным пробелом, троеточия |
| `"dashglue"` | да | слова с дефисом не разрываются |
| `"phones"` | да | телефоны, даты и диапазоны чисел |
| `"spacing"` | да | перестановка пробелов и знаков препинания |
| `"copypaste"` | нет | замена "специальных" юникодных символов на глифы из таблицы, при `raw_output: false` - на entities |

## Режимы

| Настройка | По умолчанию | Что делает |
|---|---|---|
| `"html"` | да | при `false` вход считается простым текстом и таги экранируются |
| `"raw_output"` | да | при `false` глифы выводятся как entities, а не как символы UTF-8 |
| `"skip_attr"` | нет | не трогать атрибуты `title` и `alt` |
| `"skip_code"` | да | не трогать содержимое `<code>`, `<tt>`, `<pre>` и `<object>` |
| `"enforce_ru_quotes"` | нет | только русские кавычки |
| `"enforce_en_quotes"` | нет | только английские кавычки |

`<script>`, `<style>`, `<textarea>`, `<svg>`, `<math>`, комментарии и CDATA не обрабатываются никогда.

Gilenson не чистит HTML от опасных тагов и не заменяет санитайзер.

## Markdown и Textile

Прогоните через Gilenson готовый HTML. Кавычки, которые генератор уже расставил или вывел как `&quot;`, Gilenson не
меняет, так что "умные" кавычки в генераторе лучше отключить:

```ruby
html = Kramdown::Document.new(text, smart_quotes: "quot,quot,quot,quot").to_html
Gilenson.new.process(html)
```

## Разработка

`bundle exec rake` запускает тесты и линтер, `bundle exec rake release` ставит таг, собирает и публикует гем.

## Лицензия

Copyright (c) 2004-2026 Julik Tarkhanov, Danil Ivanov, Yaroslav Markin and contributors

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION
WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Данная лицензия разрешает, безвозмездно, лицам, получившим копию данного программного обеспечения и сопутствующей
документации (в дальнейшем именуемыми "Программное Обеспечение"), использовать Программное Обеспечение без
ограничений, включая неограниченное право на использование, копирование, изменение, добавление, публикацию,
распространение, сублицензирование и/или продажу копий Программного Обеспечения, также как и лицам, которым
предоставляется данное Программное Обеспечение, при соблюдении следующих условий:

Вышеупомянутый копирайт и данные условия должны быть включены во все копии или значимые части данного Программного
Обеспечения.

ДАННОЕ ПРОГРАММНОЕ ОБЕСПЕЧЕНИЕ ПРЕДОСТАВЛЯЕТСЯ «КАК ЕСТЬ», БЕЗ ЛЮБОГО ВИДА ГАРАНТИЙ, ЯВНО ВЫРАЖЕННЫХ ИЛИ
ПОДРАЗУМЕВАЕМЫХ, ВКЛЮЧАЯ, НО НЕ ОГРАНИЧИВАЯСЬ ГАРАНТИЯМИ ТОВАРНОЙ ПРИГОДНОСТИ, СООТВЕТСТВИЯ ПО ЕГО КОНКРЕТНОМУ
НАЗНАЧЕНИЮ И НЕНАРУШЕНИЯ ПРАВ. НИ В КАКОМ СЛУЧАЕ АВТОРЫ ИЛИ ПРАВООБЛАДАТЕЛИ НЕ НЕСУТ ОТВЕТСТВЕННОСТИ ПО ИСКАМ О
ВОЗМЕЩЕНИИ УЩЕРБА, УБЫТКОВ ИЛИ ДРУГИХ ТРЕБОВАНИЙ ПО ДЕЙСТВУЮЩИМ КОНТРАКТАМ, ДЕЛИКТАМ ИЛИ ИНОМУ, ВОЗНИКШИМ ИЗ, ИМЕЮЩИМ
ПРИЧИНОЙ ИЛИ СВЯЗАННЫМ С ПРОГРАММНЫМ ОБЕСПЕЧЕНИЕМ ИЛИ ИСПОЛЬЗОВАНИЕМ ПРОГРАММНОГО ОБЕСПЕЧЕНИЯ ИЛИ ИНЫМИ ДЕЙСТВИЯМИ С
ПРОГРАММНЫМ ОБЕСПЕЧЕНИЕМ.
