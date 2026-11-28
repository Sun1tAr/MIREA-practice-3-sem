# mirea-mtp-practice-3-sem

Технологическая (проектно-технологическая) практика, 3 семестр магистратуры РТУ МИРЭА
(09.04.02, «Индустриальное программирование»).

## Отчёт (`report/`)

LaTeX-проект отчёта. PDF начинается с содержания (стр. 2): титул, задание и рабочий график
готовятся в Word и подкладываются вручную. Требуется TeX Live 2024+ (XeLaTeX, biber) и шрифты Times New Roman / Courier New.

```bash
cd report
latexmk            # → report/build/main.pdf
latexmk -c         # очистить вспомогательные файлы
```

### Структура

```
report/
├─ .latexmkrc            параметры сборки: XeLaTeX, каталог build/, схемы Mermaid
├─ main.tex              порядок частей отчёта (единственное место)
├─ mireareport.cls       класс оформления: реализует ключи \mireasetup
├─ config/
│  ├─ style.tex          ВСЕ параметры оформления (поля, шрифты, интервалы, заголовки…)
│  └─ meta.tex           тема, название ИС и т. п. → \meta{ключ}
├─ content/
│  ├─ introduction.tex   раздел одним файлом
│  ├─ 1-review.tex
│  ├─ 2-concept/         раздел папкой: index.tex + файлы подразделов
│  ├─ 3-implementation/
│  ├─ conclusion.tex
│  └─ appendices/
├─ bib/references.bib    источники (ГОСТ, biblatex-gost)
├─ figures/              рисунки; *.mermaid – схемы Mermaid (см. ниже)
└─ tools/mermaid/        Mermaid CLI для сборки схем
```

### Как писать

| Уровень | Команда | Номер |
|---|---|---|
| Раздел | `\chapter{…}` | 1 |
| Подраздел | `\section{…}` | 1.1 |
| Пункт | `\subsection{…}` | 1.1.1 |
| Подпункт | `\subsubsection{…}` | 1.1.1.1 |
| Ненумерованный раздел в оглавлении | `\structchapter{Введение}` | – |
| Ненумерованный подраздел в оглавлении | `\structsection{Актуальность}` | – |
| Приложения | `\appendices`, затем `\appendixitem{Название}` | А, Б, В… |

Уровни можно пропускать, текст пишется на любом уровне. Регистр заголовков (например, ПРОПИСНЫЕ
у разделов) задаётся настройкой, в исходнике заголовки пишутся обычным образом.

Раздел растёт – превращаем файл в папку: `content/N-name/index.tex` с `\chapter{…}` и
`\subimport{}{файл}` для подразделов, в `main.tex` – `\subimport{content/N-name/}{index}`.
Вложенность папок любая, пути относительные.

Также: `\cite{key}`, `\mireabibliography`, `\mireaplaceholder{текст}` (заглушка рисунка),
`\mireainsertpdf{файл}{подпись заглушки}` (вставка скана или заглушка, если файла нет).

### Диаграммы Mermaid

Схема пишется в текстовом формате Mermaid в файле `report/figures/<имя>.mermaid`. При сборке
`latexmk` файл превращается в `report/figures/<имя>.png` (создаётся автоматически). Вставка:

```latex
\begin{figure}[htbp]
  \mermaid{architecture}              % или \mermaid[0.7\textwidth]{architecture}
  \caption{Системная архитектура проекта}
  \label{fig:arch}
\end{figure}
```

Однократная установка (нужен Node.js 20+):

```bash
cd report/tools/mermaid
npm ci
```

Версия Mermaid CLI зафиксирована в `package.json`. Если `mmdc` не найден, `latexmk` выводит подсказку
об установке. Путь к своей установке задаётся переменной окружения `MMDC`.

### Настройка оформления

Всё в `config/style.tex`, ключами `\mireasetup{группа/параметр = значение}`:

- `page/*` – поля, колонтитулы, положение и размер номера страницы;
- `font/*` – основной, рубленый и моноширинный шрифты;
- `body/*` – кегль, межстрочный интервал (как в Word), красная строка, интервал между абзацами, выравнивание;
- `chapter/*`, `section/*`, `subsection/*`, `subsubsection/*` – для каждого уровня заголовка:
  `font size line-spacing bold italic upper align indent before after newpage prefix number-sep toc-indent`;
- `figure/* table/* listing/*`, `caption/separator` – подписи;
- `table/*`, `listing/*`, `equation/skip`, `list/*`, `toc/*`, `bib/*`, `appendix/*`.

Места, где нормативные документы кафедры расходятся, помечены в `style.tex` словом «СПОРНО».

## Автосборка PDF (GitHub Actions)

Workflow `.github/workflows/report.yml` собирает отчёт при каждом попадании кода в ветку
`build` (push, merge, PR). В `main` ничего не собирается. Готовый PDF публикуется как
релиз (вкладка Releases) с тегом `report-ГГГГ-ММ-ДД-<коммит>`. Перед сборкой workflow ставит Mermaid CLI
(`npm ci` в `report/tools/mermaid`) для схем.

Имя – `REPORT_TITLE AUTHOR_FIRSTNAME AUTHOR_LASTNAME (ГГГГ-ММ-ДД)` (дата по Москве) из
переменных репозитория: Settings → Secrets and variables → Actions → Variables. Пустые
переменные пропускаются, без всех получится `Report (<дата>)`. Это имя – заголовок релиза
и подписи файлов в нём.

GitHub в именах скачиваемых файлов оставляет только латиницу, цифры, `.`, `-`, `_`, поэтому в релизе два файла:

- `.pdf` – имя в транслите: `Otchet_po_praktike_Ivan_Ivanov_2026-10-31.pdf`;
- `.zip` – внутри PDF с точным именем: `Отчёт по практике Иван Иванов (2026-10-31).pdf`.

Выпустить отчёт:

```bash
git push origin main:build
```