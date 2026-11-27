% =====================================================================
%  mireareport.cls — класс оформления письменных работ РТУ МИРЭА
%  (отчёт по практике, ВКР).
%
%  Класс ничего не «зашивает»: все параметры оформления задаются
%  ключами через \mireasetup{...} (см. config/style.tex) и применяются
%  в начале документа. Значения ниже — только запасные умолчания.
%
%  Компиляция: XeLaTeX или LuaLaTeX (fontspec) + biber.
% =====================================================================
\NeedsTeXFormat{LaTeX2e}[2022/06/01]
\ProvidesClass{mireareport}[2026/10/30 v0.1 RTU MIREA report class]

\LoadClass[a4paper,oneside]{report}

% ---------------------------------------------------------------------
%  Пакеты
% ---------------------------------------------------------------------
\RequirePackage{fontspec}
\RequirePackage[english,russian]{babel}
\RequirePackage{geometry}
\RequirePackage{fancyhdr}
\RequirePackage{titlesec}
\RequirePackage{titletoc}
\RequirePackage{caption}
\RequirePackage{enumitem}
\RequirePackage{indentfirst}
\RequirePackage{xcolor}
\RequirePackage{graphicx}
\RequirePackage{amsmath}
\RequirePackage{array}
\RequirePackage{longtable}
\RequirePackage{xltabular}
\RequirePackage{tabularx}
\RequirePackage{multirow}
\RequirePackage{listings}
\RequirePackage{import}
\RequirePackage{pdfpages}
\RequirePackage{csquotes}
% autolang=other: язык записи из поля langid («Vol.», «P.» у английских)
\RequirePackage[backend=biber,style=gost-numeric,sorting=none,autolang=other]{biblatex}
\RequirePackage[hidelinks,unicode]{hyperref}

\ExplSyntaxOn

% ---------------------------------------------------------------------
%  Вспомогательное: размер шрифта с «вордовским» межстрочным интервалом.
%  baselineskip = размер × интервал × body/line-height
%  (body/line-height ≈ 1.15 — высота одинарной строки Times New Roman
%  в Word; так «1.5» в LaTeX совпадает с «1.5» в Word).
% ---------------------------------------------------------------------
\fp_new:N \l__mirea_line_height_fp
\cs_new_protected:Npn \mirea_set_size:nn #1#2
  {
    \fontsize { \dim_eval:n {#1} }
      { \fp_to_dim:n { (#2) * \l__mirea_line_height_fp * \dim_to_fp:n {#1} } }
    \selectfont
  }
\cs_generate_variant:Nn \mirea_set_size:nn { VV }

% Выравнивание абзаца по ключу: center | left | right | justify
\cs_new_protected:Npn \__mirea_align:n #1
  {
    \str_case:nn {#1}
      {
        { center }  { \centering }
        { left }    { \raggedright }
        { right }   { \raggedleft }
        { justify } { }
      }
  }

% =====================================================================
%  Ключи
% =====================================================================
% Пустые строки внутри \mireasetup{...} / \mireameta{...} допустимы
\cs_new_protected:Npn \__mirea_keys_set:nn #1#2
  {
    \tl_set:Nn \l_tmpa_tl {#2}
    \tl_replace_all:Nnn \l_tmpa_tl { \par } { }
    \keys_set:nV {#1} \l_tmpa_tl
  }
\NewDocumentCommand \mireasetup { +m } { \__mirea_keys_set:nn { mirea } {#1} }

% ---- Страница и колонтитулы -----------------------------------------
\keys_define:nn { mirea }
  {
    page/left         .dim_set:N = \l__mirea_page_left_dim ,
    page/right        .dim_set:N = \l__mirea_page_right_dim ,
    page/top          .dim_set:N = \l__mirea_page_top_dim ,
    page/bottom       .dim_set:N = \l__mirea_page_bottom_dim ,
    page/headheight   .dim_set:N = \l__mirea_page_headheight_dim ,
    page/headsep      .dim_set:N = \l__mirea_page_headsep_dim ,
    page/footskip     .dim_set:N = \l__mirea_page_footskip_dim ,
    page/header       .tl_set:N  = \l__mirea_page_header_tl ,
    page/number-align .choices:nn =
      { left , center , right }
      { \tl_set:Ne \l__mirea_page_number_pos_tl
          { \int_case:nn { \l_keys_choice_int } { {1}{L} {2}{C} {3}{R} } } } ,
    page/number-size  .dim_set:N = \l__mirea_page_number_size_dim ,
  }

% ---- Шрифты ----------------------------------------------------------
\keys_define:nn { mirea }
  {
    font/main .tl_set:N = \l__mirea_font_main_tl ,
    font/sans .tl_set:N = \l__mirea_font_sans_tl ,
    font/mono .tl_set:N = \l__mirea_font_mono_tl ,
  }

% ---- Основной текст --------------------------------------------------
\keys_define:nn { mirea }
  {
    body/size         .dim_set:N  = \l__mirea_body_size_dim ,
    body/line-spacing .fp_set:N   = \l__mirea_body_spacing_fp ,
    body/line-height  .fp_set:N   = \l__mirea_line_height_fp ,
    body/indent       .dim_set:N  = \l__mirea_body_indent_dim ,
    body/parskip      .skip_set:N = \l__mirea_body_parskip_skip ,
    body/align        .tl_set:N   = \l__mirea_body_align_tl ,
    body/color        .tl_set:N   = \l__mirea_body_color_tl ,
  }

% ---- Заголовки: одинаковый набор ключей для каждого уровня -----------
%  chapter = раздел (1), section = подраздел (1.1),
%  subsection = пункт (1.1.1), subsubsection = подпункт (1.1.1.1)
\clist_const:Nn \c__mirea_levels_clist { chapter , section , subsection , subsubsection }

\cs_new_protected:Npn \__mirea_define_heading_keys:n #1
  {
    \keys_define:nn { mirea }
      {
        #1/font         .tl_set:c   = l__mirea_#1_font_tl ,
        #1/size         .dim_set:c  = l__mirea_#1_size_dim ,
        #1/line-spacing .fp_set:c   = l__mirea_#1_spacing_fp ,
        #1/bold         .bool_set:c = l__mirea_#1_bold_bool ,
        #1/italic       .bool_set:c = l__mirea_#1_italic_bool ,
        #1/upper        .bool_set:c = l__mirea_#1_upper_bool ,
        #1/align        .tl_set:c   = l__mirea_#1_align_tl ,
        #1/indent       .dim_set:c  = l__mirea_#1_indent_dim ,
        #1/before       .skip_set:c = l__mirea_#1_before_skip ,
        #1/after        .skip_set:c = l__mirea_#1_after_skip ,
        #1/newpage      .bool_set:c = l__mirea_#1_newpage_bool ,
        #1/prefix       .tl_set:c   = l__mirea_#1_prefix_tl ,
        #1/number-sep   .dim_set:c  = l__mirea_#1_numsep_dim ,
        #1/toc-indent   .dim_set:c  = l__mirea_#1_tocindent_dim ,
      }
  }
\clist_map_function:NN \c__mirea_levels_clist \__mirea_define_heading_keys:n

% ---- Оглавление ------------------------------------------------------
\keys_define:nn { mirea }
  {
    toc/title   .tl_set:N  = \l__mirea_toc_title_tl ,
    toc/depth   .int_set:N = \l__mirea_toc_depth_int ,
    toc/dot-sep .tl_set:N  = \l__mirea_toc_dotsep_tl ,
  }

% ---- Подписи рисунков, таблиц, листингов ----------------------------
\cs_new_protected:Npn \__mirea_define_caption_keys:n #1
  {
    \keys_define:nn { mirea }
      {
        #1/name         .tl_set:c   = l__mirea_#1_name_tl ,
        #1/caption-size .dim_set:c  = l__mirea_#1_capsize_dim ,
        #1/caption-line-spacing .fp_set:c = l__mirea_#1_capspacing_fp ,
        #1/caption-italic .bool_set:c = l__mirea_#1_capitalic_bool ,
        #1/caption-align  .tl_set:c = l__mirea_#1_capalign_tl ,
        #1/caption-skip   .dim_set:c = l__mirea_#1_capskip_dim ,
      }
  }
\clist_map_function:nN { figure , table , listing } \__mirea_define_caption_keys:n

\keys_define:nn { mirea }
  {
    caption/separator   .tl_set:N   = \l__mirea_caption_sep_tl ,
    float/skip          .skip_set:N = \l__mirea_float_skip ,
    table/size          .dim_set:N  = \l__mirea_table_size_dim ,
    table/line-spacing  .fp_set:N   = \l__mirea_table_spacing_fp ,
    listing/size        .dim_set:N  = \l__mirea_listing_size_dim ,
    listing/line-spacing .fp_set:N  = \l__mirea_listing_spacing_fp ,
    listing/background  .tl_set:N   = \l__mirea_listing_bg_tl ,
    listing/frame       .tl_set:N   = \l__mirea_listing_frame_tl ,
    listing/numbers     .tl_set:N   = \l__mirea_listing_numbers_tl ,
    equation/skip       .skip_set:N = \l__mirea_equation_skip ,
  }

% ---- Списки ----------------------------------------------------------
\keys_define:nn { mirea }
  {
    list/marker       .tl_set:N   = \l__mirea_list_marker_tl ,
    list/label-indent .dim_set:N  = \l__mirea_list_labelindent_dim ,
    list/text-indent  .dim_set:N  = \l__mirea_list_textindent_dim ,
    list/item-sep     .skip_set:N = \l__mirea_list_itemsep_skip ,
    list/after        .skip_set:N = \l__mirea_list_after_skip ,
  }

% ---- Источники и приложения -----------------------------------------
\keys_define:nn { mirea }
  {
    bib/title    .tl_set:N = \l__mirea_bib_title_tl ,
    bib/resource .code:n   = { \addbibresource {#1} } ,
    appendix/title     .tl_set:N   = \l__mirea_app_title_tl ,
    appendix/name      .tl_set:N   = \l__mirea_app_name_tl ,
    appendix/separator .tl_set:N   = \l__mirea_app_sep_tl ,
    appendix/grouped   .bool_set:N = \l__mirea_app_grouped_bool ,
  }

% ---- Метаданные работы: произвольные ключи -> \meta{ключ} -----------
\prop_new:N \g__mirea_meta_prop
\keys_define:nn { mirea / meta }
  { unknown .code:n = { \prop_gput:Nen \g__mirea_meta_prop { \l_keys_key_str } {#1} } }
\cs_generate_variant:Nn \prop_gput:Nnn { Ne }
\NewDocumentCommand \mireameta { +m } { \__mirea_keys_set:nn { mirea / meta } {#1} }
\NewExpandableDocumentCommand \meta { m } { \prop_item:Nn \g__mirea_meta_prop {#1} }

% =====================================================================
%  Умолчания (переопределяются в config/style.tex)
% =====================================================================
\keys_set:nn { mirea }
  {
    page/left = 30mm, page/right = 15mm, page/top = 20mm, page/bottom = 20mm,
    page/headheight = 14pt, page/headsep = 0pt, page/footskip = 10mm,
    page/header = {}, page/number-align = center, page/number-size = 14pt,
    font/main = Times~New~Roman, font/sans = Arial, font/mono = Courier~New,
    body/size = 14pt, body/line-spacing = 1.5, body/line-height = 1.15,
    body/indent = 1.25cm, body/parskip = 0pt, body/align = justify,
    body/color = black,
    toc/title = Содержание, toc/depth = 2, toc/dot-sep = 0.5em,
    caption/separator = {~–~}, float/skip = 12pt,
    table/size = 12pt, table/line-spacing = 1.0,
    listing/size = 10pt, listing/line-spacing = 1.0,
    listing/background = white, listing/frame = single, listing/numbers = left,
    equation/skip = 12pt,
    list/marker = –, list/label-indent = 1.25cm, list/text-indent = 2cm,
    list/item-sep = 0pt, list/after = 6pt,
    bib/title = Список~использованных~источников,
    appendix/title = Приложения, appendix/name = Приложение,
    appendix/separator = {~}, appendix/grouped = false,
  }
\clist_map_inline:Nn \c__mirea_levels_clist
  {
    \keys_set:nn { mirea }
      {
        #1/font = {}, #1/size = 14pt, #1/line-spacing = 1.5,
        #1/bold = true, #1/italic = false, #1/upper = false,
        #1/align = center, #1/indent = 0pt,
        #1/before = 24pt, #1/after = 12pt, #1/newpage = false,
        #1/prefix = {}, #1/number-sep = 0.5em, #1/toc-indent = 0pt,
      }
  }
\keys_set:nn { mirea }
  { chapter/upper = true, chapter/newpage = true, chapter/before = 0pt }
\clist_map_inline:nn { figure , table , listing }
  {
    \keys_set:nn { mirea }
      {
        #1/caption-size = 14pt, #1/caption-line-spacing = 1.0,
        #1/caption-italic = true, #1/caption-align = justify,
        #1/caption-skip = 6pt,
      }
  }
\keys_set:nn { mirea }
  {
    figure/name = Рисунок, table/name = Таблица, listing/name = Листинг,
    figure/caption-align = center,
  }

% =====================================================================
%  Применение настроек (в начале документа)
% =====================================================================

% ---- Шрифты и размеры ----------------------------------------------
\cs_new_protected:Npn \__mirea_apply_fonts:
  {
    \exp_args:NV \setmainfont \l__mirea_font_main_tl
    \exp_args:NV \setsansfont \l__mirea_font_sans_tl
    \exp_args:NV \setmonofont \l__mirea_font_mono_tl
    \clist_map_inline:Nn \c__mirea_levels_clist
      {
        \tl_if_empty:cF { l__mirea_##1_font_tl }
          { \exp_args:NcV \newfontfamily { mirea@##1@family } { l__mirea_##1_font_tl } }
      }
  }

\cs_new_protected:Npn \__mirea_scaled:n #1
  {
    \mirea_set_size:nn { \fp_to_dim:n { (#1) * \dim_to_fp:n { \l__mirea_body_size_dim } } }
      { \l__mirea_body_spacing_fp }
  }

\cs_new_protected:Npn \__mirea_apply_sizes:
  {
    \cs_set_protected:Npn \normalsize
      {
        \mirea_set_size:nn { \l__mirea_body_size_dim } { \l__mirea_body_spacing_fp }
        \skip_set_eq:NN \abovedisplayskip      \l__mirea_equation_skip
        \skip_set_eq:NN \belowdisplayskip      \l__mirea_equation_skip
        \skip_set_eq:NN \abovedisplayshortskip \l__mirea_equation_skip
        \skip_set_eq:NN \belowdisplayshortskip \l__mirea_equation_skip
      }
    \cs_set_protected:Npn \small        { \__mirea_scaled:n { 12 / 14 } }
    \cs_set_protected:Npn \footnotesize { \__mirea_scaled:n { 12 / 14 } }
    \cs_set_protected:Npn \scriptsize   { \__mirea_scaled:n { 10 / 14 } }
    \cs_set_protected:Npn \tiny         { \__mirea_scaled:n { 8 / 14 } }
    \cs_set_protected:Npn \large        { \__mirea_scaled:n { 16 / 14 } }
    \cs_set_protected:Npn \Large        { \__mirea_scaled:n { 18 / 14 } }
    \cs_set_protected:Npn \LARGE        { \__mirea_scaled:n { 20 / 14 } }
    \cs_set_protected:Npn \huge         { \__mirea_scaled:n { 24 / 14 } }
    \cs_set_protected:Npn \Huge         { \__mirea_scaled:n { 28 / 14 } }
    \normalsize
    \exp_args:NV \color \l__mirea_body_color_tl
  }

% ---- Страница ------------------------------------------------------
\cs_new_protected:Npn \__mirea_apply_page:
  {
    \geometry
      {
        a4paper ,
        left       = \dim_use:N \l__mirea_page_left_dim ,
        right      = \dim_use:N \l__mirea_page_right_dim ,
        top        = \dim_use:N \l__mirea_page_top_dim ,
        bottom     = \dim_use:N \l__mirea_page_bottom_dim ,
        headheight = \dim_use:N \l__mirea_page_headheight_dim ,
        headsep    = \dim_use:N \l__mirea_page_headsep_dim ,
        footskip   = \dim_use:N \l__mirea_page_footskip_dim ,
      }
    \cs_set_protected:Npn \__mirea_pagestyle_body:
      {
        \fancyhf { }
        \use:e { \exp_not:N \fancyhead [C] }
          { \tl_use:N \l__mirea_page_header_tl }
        \use:e { \exp_not:N \fancyfoot [ \l__mirea_page_number_pos_tl ] }
          { \mirea_set_size:nn { \l__mirea_page_number_size_dim } { 1.0 } \thepage }
        \cs_set:Npn \headrulewidth { 0pt }
        \cs_set:Npn \footrulewidth { 0pt }
      }
    \fancypagestyle { mirea } { \__mirea_pagestyle_body: }
    \fancypagestyle { plain } { \__mirea_pagestyle_body: }
    \pagestyle { mirea }
  }

% ---- Абзацы ----------------------------------------------------------
\cs_new_protected:Npn \__mirea_apply_paragraph:
  {
    \dim_set_eq:NN \parindent \l__mirea_body_indent_dim
    \skip_set_eq:NN \parskip \l__mirea_body_parskip_skip
    \exp_args:NV \__mirea_align:n \l__mirea_body_align_tl
    \int_set:Nn \clubpenalty { 10000 }
    \int_set:Nn \widowpenalty { 10000 }
    \raggedbottom
  }

% ---- Заголовки -------------------------------------------------------
%  Формат одного уровня: шрифт, размер/интервал, начертание, выравнивание.
\cs_new_protected:Npn \__mirea_heading_format:n #1
  {
    \tl_if_empty:cF { l__mirea_#1_font_tl } { \use:c { mirea@#1@family } }
    \mirea_set_size:nn { \dim_use:c { l__mirea_#1_size_dim } }
      { \fp_use:c { l__mirea_#1_spacing_fp } }
    \bool_if:cT { l__mirea_#1_bold_bool }   { \bfseries }
    \bool_if:cT { l__mirea_#1_italic_bool } { \itshape }
    \str_case_e:nn { \tl_use:c { l__mirea_#1_align_tl } }
      {
        { center } { \filcenter }
        { left }   { \filright }
        { right }  { \filleft }
      }
    \int_set:Nn \hyphenpenalty { 10000 }
    \int_set:Nn \exhyphenpenalty { 10000 }
  }

\cs_new_protected:Npn \__mirea_apply_heading:n #1
  {
    \exp_args:Nc \titleformat {#1} [block]
      { \__mirea_heading_format:n {#1} }
      { \hspace* { \dim_use:c { l__mirea_#1_indent_dim } }
        \tl_use:c { l__mirea_#1_prefix_tl } \use:c { the#1 } }
      { \dim_use:c { l__mirea_#1_numsep_dim } }
      { }
    \use:e { \exp_not:N \titleformat { name = \exp_not:c {#1} , numberless } } [block]
      { \__mirea_heading_format:n {#1} }
      { }
      { 0pt }
      { \hspace* { \dim_use:c { l__mirea_#1_indent_dim } } }
    \exp_args:Nc \titlespacing {#1} { 0pt }
      { \skip_use:c { l__mirea_#1_before_skip } }
      { \skip_use:c { l__mirea_#1_after_skip } }
  }

%  Обёртка над \chapter, \section, ...: новая страница, регистр
%  (одинаково в тексте и в оглавлении), закладки PDF без \MakeUppercase.
\tl_new:N \l__mirea_title_tl
\tl_new:N \l__mirea_toctitle_tl
\cs_new_protected:Npn \__mirea_case:Nnn #1#2#3
  {
    \bool_if:cTF { l__mirea_#2_upper_bool }
      { \tl_set:Nn #1 { \texorpdfstring { \MakeUppercase {#3} } {#3} } }
      { \tl_set:Nn #1 {#3} }
  }
\cs_new_protected:Npn \__mirea_wrap_heading:n #1
  {
    \exp_args:Ncc \NewCommandCopy { __mirea_orig_#1 } {#1}
    \exp_args:Nc \RenewDocumentCommand {#1} { s o m }
      {
        \bool_if:cT { l__mirea_#1_newpage_bool } { \clearpage }
        \__mirea_case:Nnn \l__mirea_title_tl {#1} {##3}
        \IfBooleanTF {##1}
          { \use:e { \exp_not:c { __mirea_orig_#1 } * { \exp_not:V \l__mirea_title_tl } } }
          {
            \__mirea_case:Nnn \l__mirea_toctitle_tl {#1} { \IfValueTF {##2} {##2} {##3} }
            \use:e
              {
                \exp_not:c { __mirea_orig_#1 }
                  [ \exp_not:V \l__mirea_toctitle_tl ] { \exp_not:V \l__mirea_title_tl }
              }
          }
      }
  }

% ---- Оглавление ------------------------------------------------------
\cs_new_protected:Npn \__mirea_toc_entry:n #1
  {
    \use:e
      {
        \exp_not:N \titlecontents {#1}
          [ \dim_use:c { l__mirea_#1_tocindent_dim } ]
          { \exp_not:N \normalsize }
          { \tl_use:c { l__mirea_#1_prefix_tl }
            \exp_not:N \thecontentslabel \exp_not:N \nobreakspace }
          { }
          { \exp_not:N \titlerule* [ \l__mirea_toc_dotsep_tl ] { . }
            \exp_not:N \contentspage }
      }
  }

% ---- Подписи ---------------------------------------------------------
\cs_new_protected:Npn \__mirea_apply_captions:
  {
    \DeclareCaptionLabelSeparator { mirea } { \l__mirea_caption_sep_tl }
    \clist_map_inline:nn { figure , table , listing }
      {
        \DeclareCaptionFont { mirea##1 }
          {
            \mirea_set_size:nn { \dim_use:c { l__mirea_##1_capsize_dim } }
              { \fp_use:c { l__mirea_##1_capspacing_fp } }
            \bool_if:cT { l__mirea_##1_capitalic_bool } { \itshape }
          }
      }
    \cs_set:Npn \__mirea_capjust:n ##1
      {
        \str_case_e:nn { \tl_use:c { l__mirea_##1_capalign_tl } }
          { {center}{centering} {left}{raggedright} {right}{raggedleft} {justify}{justified} }
      }
    \use:e
      {
        \exp_not:N \captionsetup [figure]
          {
            name = \l__mirea_figure_name_tl , labelsep = mirea , font = mireafigure ,
            justification = \__mirea_capjust:n {figure} , singlelinecheck = false ,
            indention = 0pt , position = below ,
            skip = \dim_use:N \l__mirea_figure_capskip_dim
          }
        \exp_not:N \captionsetup [table]
          {
            name = \l__mirea_table_name_tl , labelsep = mirea , font = mireatable ,
            justification = \__mirea_capjust:n {table} , singlelinecheck = false ,
            indention = 0pt , position = above ,
            skip = \dim_use:N \l__mirea_table_capskip_dim
          }
        \exp_not:N \captionsetup [lstlisting]
          {
            labelsep = mirea , font = mirealisting ,
            justification = \__mirea_capjust:n {listing} , singlelinecheck = false ,
            indention = 0pt , position = above ,
            skip = \dim_use:N \l__mirea_listing_capskip_dim
          }
      }
    \tl_gset_eq:NN \lstlistingname \l__mirea_listing_name_tl
    \skip_set_eq:NN \intextsep \l__mirea_float_skip
    \skip_set_eq:NN \textfloatsep \l__mirea_float_skip
    \skip_set_eq:NN \floatsep \l__mirea_float_skip
    % Текст таблиц
    \AtBeginEnvironment { table }
      { \mirea_set_size:nn { \l__mirea_table_size_dim } { \l__mirea_table_spacing_fp } }
    \AtBeginEnvironment { longtable }
      { \mirea_set_size:nn { \l__mirea_table_size_dim } { \l__mirea_table_spacing_fp } }
    \AtBeginEnvironment { xltabular }
      { \mirea_set_size:nn { \l__mirea_table_size_dim } { \l__mirea_table_spacing_fp } }
    % Рисунки: по центру, без абзацного отступа
    \AtBeginEnvironment { figure } { \centering }
  }

% ---- Листинги --------------------------------------------------------
\cs_new_protected:Npn \__mirea_apply_listings:
  {
    \use:e
      {
        \exp_not:N \lstset
          {
            basicstyle = \exp_not:N \__mirea_listing_font: ,
            numberstyle = \exp_not:N \__mirea_listing_font: ,
            backgroundcolor = \exp_not:N \color { \l__mirea_listing_bg_tl } ,
            frame = \l__mirea_listing_frame_tl ,
            numbers = \l__mirea_listing_numbers_tl ,
            captionpos = t , breaklines = true , breakatwhitespace = false ,
            columns = fullflexible , keepspaces = true , showstringspaces = false ,
            tabsize = 4 , extendedchars = true , upquote = true ,
            xleftmargin = 2em , framexleftmargin = 0pt , numbersep = 0.5em ,
            aboveskip = \skip_use:N \l__mirea_float_skip ,
            belowskip = \skip_use:N \l__mirea_float_skip ,
          }
      }
  }
\cs_new_protected:Npn \__mirea_listing_font:
  {
    \mirea_set_size:nn { \l__mirea_listing_size_dim } { \l__mirea_listing_spacing_fp }
    \ttfamily
  }

% ---- Списки ----------------------------------------------------------
\cs_new_protected:Npn \__mirea_apply_lists:
  {
    \use:e
      {
        \exp_not:N \setlist
          {
            topsep = 0pt , partopsep = 0pt , parsep = 0pt ,
            itemsep = \skip_use:N \l__mirea_list_itemsep_skip ,
            after = \exp_not:N \vspace { \skip_use:N \l__mirea_list_after_skip }
          }
        \exp_not:N \setlist [ itemize , 1 ]
          { label = \exp_not:V \l__mirea_list_marker_tl , \__mirea_list_geometry: }
        \exp_not:N \setlist [ enumerate , 1 ]
          { label = \exp_not:N \arabic* . , \__mirea_list_geometry: }
      }
  }
%  Маркер с отступом label-indent, текст первой строки с text-indent,
%  последующие строки — от левого поля.
\cs_new:Npn \__mirea_list_geometry:
  {
    leftmargin = 0pt ,
    itemindent = \dim_use:N \l__mirea_list_textindent_dim ,
    labelsep = 0pt ,
    labelwidth = \dim_eval:n { \l__mirea_list_textindent_dim - \l__mirea_list_labelindent_dim } ,
    labelindent = \dim_use:N \l__mirea_list_labelindent_dim ,
    align = left
  }

% ---- Сборка ----------------------------------------------------------
\AddToHook { begindocument / before }
  {
    \__mirea_apply_fonts:
    \__mirea_apply_page:
    % Новую страницу перед разделом ставит обёртка (ключ chapter/newpage)
    \titleclass { \chapter } { straight }
    \clist_map_function:NN \c__mirea_levels_clist \__mirea_apply_heading:n
    \clist_map_function:NN \c__mirea_levels_clist \__mirea_toc_entry:n
    \setcounter { secnumdepth } { 3 }
    \setcounter { tocdepth } { \l__mirea_toc_depth_int }
    \__mirea_apply_captions:
    \__mirea_apply_listings:
    \__mirea_apply_lists:
  }
\AddToHook { begindocument / end }
  {
    \clist_map_function:NN \c__mirea_levels_clist \__mirea_wrap_heading:n
    \__mirea_apply_sizes:
    \__mirea_apply_paragraph:
  }

% =====================================================================
%  Команды для текста
% =====================================================================

% Ненумерованный раздел, попадающий в оглавление (ВВЕДЕНИЕ, ЗАКЛЮЧЕНИЕ…)
\NewDocumentCommand \structchapter { m }
  {
    \bool_if:NT \l__mirea_chapter_newpage_bool { \clearpage }
    \phantomsection
    \chapter* {#1}
    \__mirea_case:Nnn \l__mirea_toctitle_tl { chapter } {#1}
    \use:e { \exp_not:N \addcontentsline { toc } { chapter } { \exp_not:V \l__mirea_toctitle_tl } }
  }
% Ненумерованный подраздел в оглавлении (подзаголовки введения и т. п.)
\NewDocumentCommand \structsection { m }
  {
    \section* {#1}
    \phantomsection
    \__mirea_case:Nnn \l__mirea_toctitle_tl { section } {#1}
    \use:e { \exp_not:N \addcontentsline { toc } { section } { \exp_not:V \l__mirea_toctitle_tl } }
  }

% Оглавление
\NewDocumentCommand \mireatoc { }
  {
    \chapter* { \l__mirea_toc_title_tl }
    \group_begin:
      \dim_zero:N \parindent
      \int_set:Nn \hyphenpenalty { 10000 }
      \@starttoc { toc }
    \group_end:
  }

% Список источников
% Ссылки вида [2, 5], а не [2; 5]
\DeclareDelimFormat { multicitedelim } { \addcomma \space }
\defbibheading { mirea } [ \l__mirea_bib_title_tl ] { \structchapter {#1} }
\NewDocumentCommand \mireabibliography { } { \printbibliography [ heading = mirea ] }
% Иностранные записи: «(дата обр. 31.10.2026)», как у русских (ГОСТ).
\ExplSyntaxOff
\DefineBibliographyStrings{english}{%
  urlseen = {дата\addabbrvspace обр\adddot},
}
\DefineBibliographyExtras{english}{%
  \renewrobustcmd*{\bibdatesep}{\adddot}%
  \protected\def\mkbibdateshort#1#2#3{%
    \iffieldundef{#3}{}%
      {\mkdayzeros{\thefield{#3}}\iffieldundef{#2}{}{\bibdatesep}}%
    \iffieldundef{#2}{}%
      {\mkmonthzeros{\thefield{#2}}\iffieldundef{#1}{}{\bibdatesep}}%
    \mkyearzeros{\thefield{#1}}}%
}
\ExplSyntaxOn

% Приложения: буквы без Ё, З, Й, О, Ч, Ь, Ы, Ъ
\cs_new:Npn \__mirea_app_letter:n #1
  {
    \int_case:nn {#1}
      {
        {1}{А} {2}{Б} {3}{В} {4}{Г} {5}{Д} {6}{Е} {7}{Ж} {8}{И} {9}{К}
        {10}{Л} {11}{М} {12}{Н} {13}{П} {14}{Р} {15}{С} {16}{Т} {17}{У}
        {18}{Ф} {19}{Х} {20}{Ц} {21}{Ш} {22}{Щ} {23}{Э} {24}{Ю} {25}{Я}
      }
  }
\bool_new:N \g__mirea_app_first_bool
\NewDocumentCommand \appendices { }
  {
    \clearpage
    \bool_if:NT \l__mirea_app_grouped_bool { \structchapter { \l__mirea_app_title_tl } }
    \setcounter { chapter } { 0 }
    \cs_gset:Npn \thechapter { \__mirea_app_letter:n { \value { chapter } } }
    \cs_gset:Npn \theHchapter { app. \arabic { chapter } }
    \bool_gset_true:N \g__mirea_app_first_bool
  }
%  \appendixitem{Название}
%   appendix/grouped = false: «ПРИЛОЖЕНИЕ А НАЗВАНИЕ» — стиль раздела,
%                             каждое с новой страницы (шаблон отчёта 3 сем.);
%   appendix/grouped = true : «ПРИЛОЖЕНИЯ», затем «Приложение А. Название» —
%                             стиль подраздела, А на той же странице
%                             (Правила оформления письменных работ).
\NewDocumentCommand \appendixitem { m }
  {
    \bool_if:NTF \l__mirea_app_grouped_bool
      {
        \bool_if:NF \g__mirea_app_first_bool { \clearpage }
        \refstepcounter { chapter }
        \structsection { \l__mirea_app_name_tl \l__mirea_app_sep_tl \thechapter . ~ #1 }
      }
      {
        \clearpage
        \refstepcounter { chapter }
        \structchapter { \l__mirea_app_name_tl \nobreakspace \thechapter \l__mirea_app_sep_tl #1 }
      }
    \bool_gset_false:N \g__mirea_app_first_bool
  }

% Вставка скана (титул, задание, график). Нет файла — страница-заглушка.
\NewDocumentCommand \mireainsertpdf { m m }
  {
    \file_if_exist:nTF {#1}
      { \includepdf [ pages = - , pagecommand = { \thispagestyle { empty } } ] {#1} }
      {
        \clearpage
        \thispagestyle { empty }
        \null \vfill
        \begin{center} [ ~ #2 ~ ] \end{center}
        \vfill
        \clearpage
      }
  }

% Заглушка вместо рисунка
\NewDocumentCommand \mireaplaceholder { O{0.8\textwidth} O{5cm} m }
  { \fbox { \parbox [c] [#2] [c] { #1 } { \centering #3 } } }

\ExplSyntaxOff

\graphicspath{{figures/}}
\endinput
