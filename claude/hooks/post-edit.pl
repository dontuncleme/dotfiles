# Scans for post-edit.sh. Stdin is "<new text>\x1f<old text>". Args: comment-line regex (may be empty), then 1/0 flags for the tells, debug and marker scans.
use strict;
use warnings;

my ($comment_re, $do_tells, $do_debug, $do_markers) = @ARGV;

local $/;
my ($new, $old) = split /\x1f/, scalar(<STDIN>) // '', 2;
$new //= '';
$old //= '';

if ($do_tells) {
    my $words = qr/\b(?:leverag(?:e|es|ed|ing)|utiliz(?:e|es|ed|ing)|robust|seamless(?:ly)?|comprehensive|crucial|vital|essential|pivotal|it\x27s worth noting|it\x27s important to note|at its core|delve into|moreover|furthermore|additionally|notably|in summary|I hope this helps)\b/i;
    # Plain symbols like a check mark only count as emoji when followed by the variation selector U+FE0F.
    my $emoji = qr/[\x{1F300}-\x{1FAFF}\x{2705}\x{274C}\x{274E}\x{2728}\x{2753}-\x{2755}\x{2757}\x{2B50}]|.\x{FE0F}/;
    my %found;
    $found{$&} = 1 while $new =~ /\x{2014}|$words|$emoji/g;
    print 'T:', join(',', sort keys %found), "\n";
}

if ($do_debug) {
    my %calls;
    for my $line (split /\n/, $new) {
        next if index($line, '[DEBUG-') >= 0;
        $calls{$1} = 1 while $line =~ /(console\.log\(|debugger;|binding\.pry|breakpoint\(\)|dbg!\()/g;
    }
    print 'D:', join(',', sort keys %calls), "\n";
}

if ($comment_re ne '') {
    my $count = sub { scalar grep { /$comment_re/ } split /\n/, $_[0] };
    print 'C:', $count->($new) - $count->($old), "\n";
}

if ($do_markers) {
    my $marker = qr{\.(?:skip|only)\(|\bx(?:it|describe|test)\(|\@pytest\.mark\.(?:skip|xfail)|\@unittest\.skip|\bXCTSkip|eslint-disable[a-z-]*|\@ts-(?:ignore|nocheck|expect-error)|#\s*noqa|#\s*type:\s*ignore|swiftlint:disable|shellcheck disable|rubocop:disable|#\[allow\(\w+\)\]|//\s*nolint};
    my %kept;
    $kept{$&}++ while $old =~ /$marker/g;
    my %added;
    while ($new =~ /$marker/g) {
        if ($kept{$&}) { $kept{$&}-- } else { $added{$&} = 1 }
    }
    print 'W:', join(',', sort keys %added), "\n";
}
