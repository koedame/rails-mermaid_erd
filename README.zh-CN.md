[English](./README.md) | [日本語](./README.ja.md) | [简体中文](./README.zh-CN.md) | [繁體中文](./README.zh-TW.md) | [한국어](./README.ko.md) | [Español](./README.es.md) | [Français](./README.fr.md) | [Deutsch](./README.de.md) | [Italiano](./README.it.md) | [Português (Brasil)](./README.pt-BR.md) | [Русский](./README.ru.md) | [العربية](./README.ar.md)

> 本文档是 [英文 README](./README.md) 的翻译版本。如有差异，以英文版为准。

<div align="center">

# Rails Mermaid ERD

**将你的 Rails 应用生成为单个自包含 HTML 文件形式的交互式 Mermaid ERD。**

<a href="https://koedame.github.io/rails-mermaid_erd/example.html"><img alt="Rails Mermaid ERD 查看器，显示五个带有主键和外键的模型，并用关系线连接。" src="docs/images/hero.png" width="880"></a>

[![test](https://github.com/koedame/rails-mermaid_erd/actions/workflows/run-test.yml/badge.svg)](https://github.com/koedame/rails-mermaid_erd/actions/workflows/run-test.yml)
[![Gem Version](https://img.shields.io/gem/v/rails-mermaid_erd?color=dc2626)](https://rubygems.org/gems/rails-mermaid_erd)
![Rails 5.2 – 8.1](https://img.shields.io/badge/rails-5.2%20%E2%80%93%208.1-dc2626)
![License: MIT](https://img.shields.io/badge/license-MIT-dc2626)

[演示页面](https://koedame.github.io/rails-mermaid_erd/example.html) · [安装](#安装) · [使用方法](#使用方法) · [支持的版本](#支持的版本) · [配置](#配置)

</div>

运行 `rails mermaid_erd`，即可将你的 Rails 数据库结构生成为单个自包含的 HTML 文件，无需额外的 gem 或服务。Tailwind、Mermaid 和 Vue 都已内嵌其中，因此可以离线打开，在企业代理之内也能正常使用。在浏览器中选择需要的表，即可导出为 Mermaid 代码、SVG 或 PNG；分享时只需发送该 HTML 文件，或将其放到 Web 服务器上。

## 亮点

- **一个文件，无需其他安装。** 输出是约 4 MB 的单个 HTML 文件，内嵌了 Tailwind、Mermaid 和 Vue，因此可以离线打开，在企业代理之内也能使用。
- **只画你需要的部分。** 可选择模型，显示全部列、仅键或不显示列，还可添加注释和关系标签。
- **导出与分享。** 可复制 Mermaid 或 Markdown 代码，下载 SVG 或 PNG，也可复制能还原当前视图的链接。
- **广泛支持 Rails。** CI 覆盖 Rails 5.2 到 8.1，以及 Ruby 2.7 到 4.0。
- **12 种语言。** 查看器会跟随浏览器语言，并支持从右到左书写的阿拉伯语。

## 安装

将以下行添加到你的应用 Gemfile 中：

```ruby
gem "rails-mermaid_erd", group: :development, require: false
```

然后执行：

```bash
bundle install
```

将以下内容添加到你的应用 Rakefile 中 `Rails.application.load_tasks` 的**上方**（任务在加载任务时注册，因此把 `require` 放在该行之后会导致 `rails mermaid_erd` 无法识别）：

```ruby
# Rakefile
require_relative "config/application"

begin
  require "rails-mermaid_erd"
rescue LoadError
  # Do nothing.
end

Rails.application.load_tasks
```

## 使用方法

运行 Rake 任务 `mermaid_erd` 将生成 `<app_root>/mermaid_erd/index.html`。

```bash
bundle exec rails mermaid_erd
# or
bundle exec rake mermaid_erd
```

直接在浏览器中打开生成的 `<app_root>/mermaid_erd/index.html` 即可。

该文件不需要纳入 Git 管理，如有需要可以将其添加到 `.gitignore`

```.gitignore
mermaid_erd
```

`<app_root>/mermaid_erd/index.html` 是一个自包含的单 HTML 文件。所有前端依赖（Tailwind、Mermaid、Vue）均已内联，因此在离线环境和严格的企业代理后面也能正常工作——查看时无需访问 CDN。由于捆绑包内嵌其中，文件大小约为 4 MB。

如果你分享此文件，没有 Ruby on Rails 环境的人也可以使用。或者，你可以将文件上传到 Web 服务器，通过同一 URL 进行共享。

生成的文件包含应用的 schema，包括表名、列名和注释。请仅在可以公开 schema 本身的范围内分享或托管它。

使用 CI 自动生成是非常明智的做法。

### 将 Mermaid 源码输出到标准输出

运行 Rake 任务 `mermaid_erd:print`，将原始 `erDiagram` 源码输出到标准输出，而不是生成 HTML 查看器。这可以直接管道传输给其他工具：

```bash
bundle exec rails mermaid_erd:print
bundle exec rails mermaid_erd:print > er.mmd
bundle exec rails mermaid_erd:print | mmdc -i - -o er.svg
```

输出包含完整的图表——所有表、列、键、注释和关联——相当于启用了 HTML 查看器所有详细信息切换后的状态。

## 语言

查看器 UI 支持 12 种语言：English、日本語、简体中文、繁體中文、한국어、Español、Français、Deutsch、Italiano、Português (Brasil)、Русский 和 العربية（从右到左）。加载时自动检测浏览器语言（`navigator.language`），不支持的语言回退到英语，也可以从右上角的选择器手动切换。

## 支持的版本

每次推送和拉取请求时 CI 验证的 Ruby × Rails 组合：

| Rails | Ruby                             |
| ----- | -------------------------------- |
| 5.2   | 2.7                              |
| 6.0   | 2.7, 3.0                         |
| 6.1   | 2.7, 3.0, 3.1, 3.2, 3.3          |
| 7.0   | 2.7, 3.0, 3.1, 3.2, 3.3          |
| 7.1   | 3.1, 3.2, 3.3, 3.4               |
| 7.2   | 3.1, 3.2, 3.3, 3.4               |
| 8.0   | 3.2, 3.3, 3.4, 4.0               |
| 8.1   | 3.2, 3.3, 3.4, 4.0               |

其他组合可能也能运行，但未经验证。

## 配置

通过 `./config/mermaid_erd.yml` 自定义配置。
配置示例请参阅 [./docs/example.yml](./docs/example.yml)。

配置项如下：

| 键 | 说明 | 默认值 |
| --- | --- | --- |
| `result_path` | 生成文件的输出路径。 | `mermaid_erd/index.html` |
| `ignore_tables` | 正则表达式字符串数组。`table_name` 与任意模式匹配的表，连同指向它们的所有关联，都将从生成的 ERD 中排除。适用于排除审计日志模型、软删除/遗留表或其他不想渲染的大量噪声。模式通过 `Regexp.new` 编译，因此在 YAML 字符串中需要转义反斜杠（例如 `"\\Aaudit_"`）。 | `[]` |
| `viewer_defaults` | URL 中没有已保存状态时查看器打开的初始视图,也是点击**重置**后恢复到的视图;带有自身状态的链接始终优先。`models`:初始选中的模型名称数组(不在 ERD 中的名称会在生成文件时给出警告并被忽略)。`columns`:`all` / `keys`(仅主键和外键)/ `none`,与侧边栏「字段」的选项相同。适合在大型应用中从常用模型开始查看。 | `models: []`(不选中任何模型),`columns: all` |

## 参与贡献

欢迎提交 Issue 和 Pull Request。目标分支、开发环境搭建以及贡献内容的许可方式（MIT，无需 CLA）请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。

请不要在公开的 Issue 中报告安全问题；私下报告的方法请参阅 [SECURITY.md](SECURITY.md)。

## 商标

本项目与 Rails、The Rails Foundation、Mermaid 项目、Mermaid Chart Inc. 均无关联，也未获得它们的认可或赞助。Rails 和 Ruby on Rails 是 David Heinemeier Hansson 的注册商标。Mermaid Chart Inc. 已在美国注册或申请注册 MERMAID CHART 和 MERMAID 商标。其他商标归各自权利人所有。

## 许可证
该 gem 以开源形式提供，遵循 [MIT License](https://opensource.org/licenses/MIT) 条款。
