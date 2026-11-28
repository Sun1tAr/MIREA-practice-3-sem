# =====================================================================
#  Сборка отчёта: latexmk + XeLaTeX + biber.
#  Результат: report/build/main.pdf.
#  Схемы figures/*.mermaid перед сборкой переводятся в PNG (Mermaid CLI).
# =====================================================================

# 5 = xelatex (1 = pdflatex, 4 = lualatex). Класс mireareport.cls требует
# fontspec, поэтому pdflatex не подходит; lualatex в CI недоступен без
# texlive-luatex (luaotfload).
$pdf_mode = 5;
$dvi_mode = 0;
$postscript_mode = 0;

# Вспомогательные файлы и PDF – в build/, исходники не засоряются.
$out_dir = 'build';

$max_repeat = 5;

# ---------------------------------------------------------------------
#  Mermaid: figures/<имя>.mermaid -> figures/<имя>.png
#  Конвертация только при изменении схемы; без установленного CLI
#  сборка продолжается с подсказкой (PNG тогда должен лежать готовым).
# ---------------------------------------------------------------------
my $mmdc = $ENV{MMDC};
if (!defined $mmdc || $mmdc eq '') {
  my $exe = ($^O eq 'MSWin32') ? 'mmdc.cmd' : 'mmdc';
  $mmdc = "tools/mermaid/node_modules/.bin/$exe";
}

sub mermaid_warn {
  my $msg = join '', @_;
  utf8::encode($msg);
  warn $msg;
}

sub mermaid_convert {
  my @sources = sort glob('figures/*.mermaid');
  return if !@sources;

  my @stale;
  for my $src (@sources) {
    (my $png = $src) =~ s/\.mermaid\z/.png/;
    push @stale, [ $src, $png ]
      if !-e $png || (stat $src)[9] > (stat $png)[9];
  }
  return if !@stale;

  if (!-e $mmdc) {
    mermaid_warn "latexmk: Mermaid CLI не найден: $mmdc\n",
                 "  Установка: cd tools/mermaid && npm ci\n",
                 "  Свой путь: переменная окружения MMDC\n";
    return;
  }

  for my $pair (@stale) {
    my ($src, $png) = @$pair;
    print "Mermaid: $src -> $png\n";
    my @cmd = ($mmdc, '-i', $src, '-o', $png,
               '-c', 'tools/mermaid/mermaid.json',
               '-p', 'tools/mermaid/puppeteer.json');
    # В Windows разделитель пути – «\»: cmd не принимает «/» в имени команды.
    @cmd = map { my $a = $_; $a =~ s{/}{\\}g; $a } @cmd if $^O eq 'MSWin32';
    my $line = join ' ', map { /[\s"]/ ? qq{"$_"} : $_ } @cmd;
    system($line) == 0 or mermaid_warn "latexmk: не удалось собрать $src\n";
  }
}

# -c/-C/-ca – только очистка, схемы не пересобираются.
my $cleaning = grep { /^--?(c|C|ca|clean|clean-all)\z/ } @ARGV;
mermaid_convert() if !$cleaning;
