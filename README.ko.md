[English](./README.md) | [日本語](./README.ja.md) | [简体中文](./README.zh-CN.md) | [繁體中文](./README.zh-TW.md) | [한국어](./README.ko.md) | [Español](./README.es.md) | [Français](./README.fr.md) | [Deutsch](./README.de.md) | [Italiano](./README.it.md) | [Português (Brasil)](./README.pt-BR.md) | [Русский](./README.ru.md) | [العربية](./README.ar.md)

> 이 문서는 [영어 README](./README.md)의 번역본입니다. 내용이 다를 경우 영어판이 기준입니다.

<div align="center">

# Rails Mermaid ERD

**Rails 앱의 Mermaid ERD를 하나의 독립된 HTML 파일로 생성합니다.**

<a href="https://koedame.github.io/rails-mermaid_erd/example.html"><img alt="기본 키와 외래 키를 가진 모델 다섯 개가 관계선으로 연결된 Rails Mermaid ERD 뷰어." src="docs/images/hero.png" width="880"></a>

[![test](https://github.com/koedame/rails-mermaid_erd/actions/workflows/run-test.yml/badge.svg)](https://github.com/koedame/rails-mermaid_erd/actions/workflows/run-test.yml)
[![Gem Version](https://img.shields.io/gem/v/rails-mermaid_erd?color=dc2626)](https://rubygems.org/gems/rails-mermaid_erd)
![Rails 5.2 – 8.1](https://img.shields.io/badge/rails-5.2%20%E2%80%93%208.1-dc2626)
![License: MIT](https://img.shields.io/badge/license-MIT-dc2626)

[데모 페이지](https://koedame.github.io/rails-mermaid_erd/example.html) · [설치](#설치) · [사용 방법](#사용-방법) · [지원 버전](#지원-버전) · [설정](#설정)

</div>

`rails mermaid_erd`를 실행하면 Rails 스키마가 하나의 독립된 HTML 파일로 만들어집니다. 추가 gem이나 서비스는 필요하지 않습니다. Tailwind, Mermaid, Vue가 내장되어 있어 오프라인이나 사내 프록시 환경에서도 열 수 있습니다. 브라우저에서 원하는 테이블을 선택해 Mermaid 코드, SVG, PNG로 내보낼 수 있으며, 공유할 때는 HTML 파일을 전달하거나 웹 서버에 올려 두기만 하면 됩니다.

## 주요 기능

- **파일 하나로 끝.** Tailwind, Mermaid, Vue가 내장된 약 4MB의 HTML 파일 하나라서 오프라인이나 사내 프록시 환경에서도 열 수 있습니다.
- **필요한 부분만 그리기.** 모델을 고르고, 컬럼은 전체·키만·숨김 중에서 선택하며, 주석과 관계 라벨도 추가할 수 있습니다.
- **내보내기와 공유.** Mermaid나 Markdown 코드를 복사하고, SVG나 PNG를 내려받고, 현재 화면을 복원하는 링크를 복사할 수 있습니다.
- **폭넓은 Rails 지원.** CI는 Rails 5.2부터 8.1까지, Ruby 2.7부터 4.0까지를 검증합니다.
- **12개 언어.** 브라우저 언어에 맞춰 표시하며, 오른쪽에서 왼쪽으로 쓰는 아랍어도 지원합니다.

## 설치

애플리케이션의 Gemfile에 다음 줄을 추가하세요:

```ruby
gem "rails-mermaid_erd", group: :development, require: false
```

그런 다음 실행하세요:

```bash
bundle install
```

애플리케이션의 Rakefile에서 `Rails.application.load_tasks` **위에** 다음을 추가하세요 (태스크는 태스크를 로드할 때 등록되므로, 그 줄 뒤에 `require`를 두면 `rails mermaid_erd`가 인식되지 않습니다):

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

## 사용 방법

Rake 태스크 `mermaid_erd`를 실행하면 `<app_root>/mermaid_erd/index.html`이 생성됩니다.

```bash
bundle exec rails mermaid_erd
# or
bundle exec rake mermaid_erd
```

생성된 `<app_root>/mermaid_erd/index.html`을 브라우저에서 열기만 하면 됩니다.

이 파일은 Git 관리가 필요하지 않으므로 필요한 경우 `.gitignore`에 추가할 수 있습니다.

```.gitignore
mermaid_erd
```

`<app_root>/mermaid_erd/index.html`은 자체 포함된 단일 HTML 파일입니다. 모든 프론트엔드 의존성(Tailwind, Mermaid, Vue)이 인라인으로 포함되어 있어 오프라인 환경과 엄격한 기업 프록시 뒤에서도 동작합니다——열람 시 CDN 접근이 필요하지 않습니다. 번들이 파일 내에 포함되어 있어 파일 크기는 약 4 MB입니다.

이 파일을 공유하면 Ruby on Rails 환경이 없는 사람도 사용할 수 있습니다. 또는 파일을 웹 서버에 업로드하여 동일한 URL로 공유할 수도 있습니다.

생성된 파일에는 테이블 및 컬럼 이름과 코멘트를 포함한 애플리케이션의 스키마가 그대로 들어 있습니다. 스키마 자체를 공유해도 되는 범위에서만 공유하거나 호스팅하세요.

CI를 사용하여 자동으로 생성하는 것이 매우 효율적입니다.

### Mermaid 소스를 표준 출력으로 출력

Rake 태스크 `mermaid_erd:print`를 실행하면 HTML 뷰어를 생성하는 대신 원시 `erDiagram` 소스를 표준 출력으로 인쇄합니다. 다른 도구로 바로 파이프할 수 있습니다:

```bash
bundle exec rails mermaid_erd:print
bundle exec rails mermaid_erd:print > er.mmd
bundle exec rails mermaid_erd:print | mmdc -i - -o er.svg
```

출력은 모든 테이블, 컬럼, 키, 주석, 관계를 포함한 완전한 다이어그램으로, HTML 뷰어의 모든 세부 정보 토글을 활성화한 상태와 동일합니다.

## 언어

뷰어 UI는 12개 언어를 지원합니다: English, 日本語, 简体中文, 繁體中文, 한국어, Español, Français, Deutsch, Italiano, Português (Brasil), Русский, 그리고 العربية(오른쪽에서 왼쪽). 로드 시 브라우저 언어(`navigator.language`)를 자동으로 감지하고, 지원되지 않는 언어의 경우 영어로 대체되며, 오른쪽 상단의 선택기에서 수동으로 전환할 수도 있습니다.

## 지원 버전

모든 푸시 및 풀 리퀘스트마다 CI에서 검증하는 Ruby × Rails 조합:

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

다른 조합도 작동할 수 있지만 검증되지 않았습니다.

## 설정

`./config/mermaid_erd.yml`로 설정을 사용자 정의할 수 있습니다.
설정 예시는 [./docs/example.yml](./docs/example.yml)을 참고하세요.

설정 항목은 다음과 같습니다:

| 키 | 설명 | 기본값 |
| --- | --- | --- |
| `result_path` | 생성된 파일의 저장 경로. | `mermaid_erd/index.html` |
| `ignore_tables` | 정규식 문자열의 배열. `table_name`이 패턴 중 하나와 일치하는 테이블은 해당 테이블을 가리키는 모든 관계와 함께 생성된 ERD에서 제외됩니다. 감사 로그 모델, 소프트 삭제/레거시 테이블, 또는 렌더링하고 싶지 않은 대량의 노이즈를 제외하는 데 유용합니다. 패턴은 `Regexp.new`로 컴파일되므로 YAML 문자열 내에서 백슬래시를 이스케이프해야 합니다(예: `"\\Aaudit_"`). | `[]` |
| `viewer_defaults` | URL에 저장된 상태가 없을 때 뷰어가 처음 여는 화면이자 **초기화**를 눌렀을 때 돌아가는 화면입니다. 자체 상태를 담은 링크가 항상 우선합니다. `models`: 처음에 선택해 둘 모델 이름의 배열(ERD에 없는 이름은 파일을 생성할 때 경고를 출력하고 무시됩니다). `columns`: `all` / `keys`(기본 키와 외래 키만) / `none`. 사이드바의 "컬럼"과 같은 선택지입니다. 큰 애플리케이션에서 자주 보는 모델부터 열고 싶을 때 사용합니다. | `models: []`(선택 없음), `columns: all` |

## 기여하기

이슈와 풀 리퀘스트를 환영합니다. 대상 브랜치, 개발 환경 구성, 기여물의 라이선스(MIT, CLA 없음)는 [CONTRIBUTING.md](CONTRIBUTING.md)를 참고하세요.

보안 문제는 공개 이슈로 올리지 마세요. 비공개로 제보하는 방법은 [SECURITY.md](SECURITY.md)를 참고하세요.

## 상표

이 프로젝트는 Rails, The Rails Foundation, Mermaid 프로젝트, Mermaid Chart Inc.와 제휴 관계가 없으며, 이들의 승인이나 후원을 받지 않았습니다. Rails와 Ruby on Rails는 David Heinemeier Hansson의 등록 상표입니다. Mermaid Chart Inc.는 미국에서 MERMAID CHART와 MERMAID 상표를 등록했거나 출원했습니다. 그 밖의 상표는 각 권리자의 자산입니다.

## 라이선스
이 gem은 [MIT License](https://opensource.org/licenses/MIT) 조건에 따라 오픈 소스로 제공됩니다.
