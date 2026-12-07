#!/usr/bin/env bash
# local_scripts/read-compressed.sh: Polyglot whitespace & comment compression
# Removes block/line comments, trims whitespace, and collapses blank lines to minimize token usage.
# Supports JS/TS, Python, Go, Rust, Java, C/C++, Shell, YAML, and more.
set -o pipefail

FILE_PATH="$1"

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  echo "Usage: $0 <path-to-file>" >&2
  exit 1
fi

if command -v perl >/dev/null 2>&1; then
  perl -e '
    my $file = shift;
    my $ext = $file =~ /\.([^.]+)$/ ? lc($1) : "";
    open my $fh, "<", $file or die "Cannot open $file: $!";
    local $/;
    my $content = <$fh>;
    close $fh;

    # Hash-style comment languages
    if ($ext =~ /^(py|sh|bash|zsh|yaml|yml|rb|toml|env|dockerfile)$/i || $file =~ /Dockerfile/) {
      my @raw = split /\n/, $content;
      my @out;
      for (my $i = 0; $i < @raw; $i++) {
        if ($i == 0 && $raw[$i] =~ /^#!/) {
          push @out, $raw[$i];
          next;
        }
        my $line = $raw[$i];
        $line =~ s/(^|\s+)#.*$/$1/;
        push @out, $line;
      }
      $content = join("\n", @out);
    } else {
      # C-style comments (// and /* */)
      $content =~ s{/\*.*?\*/}{}gs;
      $content =~ s{(^|[^:])//.*$}{$1}gm;
    }

    my @lines = split /\n/, $content;
    my $prev_blank = 0;
    for my $line (@lines) {
      $line =~ s/\t/  /g;
      $line =~ s/\s+$//;
      if ($line =~ /^\s*$/) {
        next if $prev_blank;
        $prev_blank = 1;
        print "\n";
      } else {
        $prev_blank = 0;
        print "$line\n";
      }
    }
  ' "$FILE_PATH"
elif command -v node >/dev/null 2>&1; then
  node -e '
    const fs = require("fs");
    let content = fs.readFileSync(process.argv[1], "utf8");
    content = content.replace(/\/\*[\s\S]*?\*\/|([^:]|^)\/\/.*$/gm, "$1");
    const lines = content.split("\n")
      .map(l => l.replace(/\t/g, "  ").trimEnd())
      .filter((line, i, arr) => !(line === "" && arr[i - 1] === ""));
    console.log(lines.join("\n"));
  ' "$FILE_PATH"
else
  # Minimal POSIX fallback
  grep -v '^[[:space:]]*//' "$FILE_PATH" | grep -v '^[[:space:]]*#' | cat -s
fi
