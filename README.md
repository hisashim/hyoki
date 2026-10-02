# Hyoki

  * English | [Japanese](README_ja.md)

Hyoki helps authors and editors to find variants (異表記, 表記ゆれ) in Japanese language text.

![screenshot](doc/screenshot.png)

It shows words (morphemes) whose dictionary forms have the same yomi but have different representations, regardless of their meanings. It may make it easier to check variants, either intentional or unintentional.

## Usage

### Synopsis

```
hyoki [OPTIONS]... [FILE]...
```

### Options

Type `hyoki --help` to show command line options.

```
Hyoki helps finding variants in Japanese text

Usage:
  hyoki [OPTIONS]... [FILE]...

Options:
    --report-type=TYPE       Choose report type
                             (variants|heteronyms) (default: variants)
    --report-format=FORMAT   Choose report format
                             (text|markdown|tsv) (default: text)
    --highlight=WHEN         Enable/disable excerpt highlighting
                             (auto|always|never) (default: auto)
    --excerpt-context-length=N|N,M
                             Set excerpt context length to N characters
                             (or preceding N and succeeding M) (default: 5)
    --sort-order=HOW         Specify how report items should be sorted
                             (alphabetical|appearance) (default: alphabetical)
    --exclude-ascii-only-items=BOOL
                             Exclude ASCII-only items in the output
                             (true|false) (default: true)
    --pager=PAGER            Specify pager
                             (default: ""; falls back to $HYOKI_PAGER or $PAGER)
    --mecab-dict-dir=DIR     Specify MeCab dictionary directory
                             (e.g. /var/lib/mecab/dic/ipadic-utf8)
    --help                   Show help message
    --version                Show version
```

### Examples

Hyoki suggests possible variants.

```
$ echo "暖かい部屋で温かい食事をとる。" > test.txt
$ hyoki test.txt
* アタタカイ: 暖かい (1) | 温かい (1)
  - test.txt    L1, C1  暖かい  暖かい部屋で温か
  - test.txt    L1, C7  温かい  かい部屋で温かい食事をとる
$
```

```
$ echo "人が云うには、彼がそう言ったのだという。" > test.txt
$ hyoki test.txt
* イウ: 云う (1) | 言う (1) | いう (1)
  - test.txt    L1, C3  云う    人が云うには、彼が
  - test.txt    L1, C12 言う    、彼がそう言ったのだとい
  - test.txt    L1, C18 いう    ったのだという。
$
```

```
$ echo "行う（本則）・行なう（許容）" > test.txt
$ hyoki test.txt
* オコナウ: 行う (1) | 行なう (1)
  - test.txt    L1, C1  行う    行う（本則）・
  - test.txt    L1, C8  行なう  （本則）・行なう（許容）
$
```

```
$ echo "その区切り方のほうがいい。" > a.txt
$ echo "その区切りかたの方がいい。" > b.txt
$ hyoki a.txt b.txt
* カタ: 方 (1) | かた (1)
  - a.txt       L1, C6  方      その区切り方のほうがい
  - b.txt       L1, C6  かた    その区切りかたの方がいい
* ホウ: ほう (1) | 方 (1)
  - a.txt       L1, C8  ほう    区切り方のほうがいい。
  - b.txt       L1, C9  方      切りかたの方がいい。
$
```

### More examples and tips

**Heteronyms**: In addition to variants, it can suggest possible heteronyms (同綴異音異義語).

```
$ echo "その区切り方のほうがいい。" > a.txt
$ echo "その区切りかたの方がいい。" > b.txt
$ hyoki --report-type=variants a.txt b.txt
* カタ: 方 (1) | かた (1)
  - a.txt       L1, C6  方      その区切り方のほうがい
  - b.txt       L1, C6  かた    その区切りかたの方がいい
* ホウ: ほう (1) | 方 (1)
  - a.txt       L1, C8  ほう    区切り方のほうがいい。
  - b.txt       L1, C9  方      切りかたの方がいい。
$ hyoki --report-type=heteronyms a.txt b.txt
* 方: カタ (1) | ホウ (1)
  - a.txt       L1, C6  カタ    その区切り方のほうがい
  - b.txt       L1, C9  ホウ    切りかたの方がいい。
$
```

**Markdown output**: It can print brief Markdown that has less information but (hopefully) has better readability in non-tty environment.

```
$ echo "その区切り方のほうがいい。" > a.txt
$ echo "その区切りかたの方がいい。" > b.txt
$ hyoki --report-format=markdown a.txt b.txt
* カタ: 方 (1) | かた (1)
  - a.txt: `その区切り方のほうがい`
  - b.txt: `その区切りかたの方がいい`
* ホウ: ほう (1) | 方 (1)
  - a.txt: `区切り方のほうがいい。`
  - b.txt: `切りかたの方がいい。`
$
```

**TSV output**: It can print TSV for ease of further processing.

```
$ echo "その区切り方のほうがいい。" > a.txt
$ echo "その区切りかたの方がいい。" > b.txt
$ hyoki --report-format=tsv a.txt b.txt
lexical form yomi       source  line    character       lexical form    surface excerpt
カタ    a.txt   1       6       方      方      その区切り方のほうがい
カタ    b.txt   1       6       かた    かた    その区切りかたの方がいい
ホウ    a.txt   1       8       ほう    ほう    区切り方のほうがいい。
ホウ    b.txt   1       9       方      方      切りかたの方がいい。
$
```

**Exclude ASCII-only words**: The `--exclude-ascii-only-items` option controls whether ASCII-only items should be excluded from the output (`true` to exclude, `false` to include). You may find this useful when you are examining Japanese text that contains a substantial number of English words. Since Hyoki is primarily a tool for Japanese text, this option is set to `true` by default.

```
$ echo 'UNIXとUnix。思考と試行。' | hyoki --exclude-ascii-only-items=true | grep '^\*'
* シコウ: 思考 (1) | 試行 (1)
$ echo 'UNIXとUnix。思考と試行。' | hyoki --exclude-ascii-only-items=false | grep '^\*'
* unix: UNIX (1) | Unix (1)
* シコウ: 思考 (1) | 試行 (1)
$
```

**Tab width**: In text report format, fields are separated horizontally by tab characters, which may cause awkward appearance in some situations. It can be worked around by untabifying the output using utilities such like `expand` (included in GNU coreutils).

```
$ hyoki i_am_a_cat.txt
...
  - i_am_a_cat.txt      L4, C7  ある    吾輩は猫である。名前はま
  - i_am_a_cat.txt      L5, C104        ある    悪な種族であったそうだ。
...
$ hyoki i_am_a_cat.txt | expand --tabs=10
...
  - i_am_a_cat.txt  L4, C7    ある    吾輩は猫である。名前はま
  - i_am_a_cat.txt  L5, C104  ある    悪な種族であったそうだ。
...
$
```

## Installation

```
$ git clone https://github.com/hisashim/hyoki.git && cd hyoki
$ sudo apt install crystal shards libmecab-dev mecab-ipadic-utf8 asciidoctor md2html
$ make
$ cp bin/hyoki ~/bin/
```

### Requirements

  * Runtime requirements:
    - Unix-like operating system (Tested mostly on Debian GNU/Linux)
    - libmecab2
    - mecab-ipadic-utf8 or mecab-naist-jdic
  * Build requirements:
    - Unix-like operating system (Tested mostly on Debian GNU/Linux)
    - [Crystal](https://crystal-lang.org)
    - [Shards](https://github.com/crystal-lang/shards) (Dependency manager for Crystal)
    - [crystal-fucoidan](https://github.com/lpm11/crystal-fucoidan) (See [`shard.yml`](shard.yml))
    - libmecab-dev
    - [AsciiDoctor](https://asciidoctor.org) (for building manual pages)
    - [md2html](https://github.com/mity/md4c) (for building HTML documents)
    - [Git](https://git-scm.com)
    - [GNU Make](https://www.gnu.org/software/make/)

## Notes

### Limitations and known problems

  * It can not detect “variants” with different yomi in dictionary forms, e.g.:
    - サーバ and サーバー
    - 1つ and 一つ
    - 誤り and 謝る:
      ```
      $ echo "誤りがあった。謝りがあった。" | hyoki
      $ echo "誤りがあった。謝りがあった。" | mecab
      誤り    名詞,一般,*,*,*,*,誤り,アヤマリ,アヤマリ
      ...
      謝り    動詞,自立,*,*,五段・ラ行,連用形,謝る,アヤマリ,アヤマリ
      ...
      $
      ```
  * Results may be incorrect, most likely because of bugs.
  * Input text must be UTF-8/LF.
  * MeCab dictionary must be encoded in UTF-8.

For serious purposes, please use professionally developed production-ready tools.

### Motivation

This software was written as a simple proof-of-concept to see if and how situational applications can aid authors.

### See also

The following may be of your interest.

  * [Just Right!](https://www.justsystems.com/jp/products/justright/): A commercial copyediting helper software for Japanese language, with features to find variants.
  * [Report on Iji-doukun Usage Examples](https://www.bunka.go.jp/seisaku/bunkashingikai/kokugo/hokoku/pdf/ijidokun_140221.pdf) (Agency for Cultural Affairs, 2014) (Japanese): Examples and usage suggestions of iji-doukun (different kanji characters for same reading).

## License

This software is distributed under the terms of the [MIT license](LICENSE).

## Acknowledgments

Many thanks to:

  * Taku Kudo (MeCab author)
  * T. Tsunoda (crystal-mecab and crystal-fucoidan author)
  * Crystal and its community

## Contributors

  * [Hisashi Morita](https://github.com/hisashim) - creator and maintainer
