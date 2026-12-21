# Scans for post-edit.sh. Stdin is "<new text>\x1f<old text>". Args: the edited file, then 1/0 flags for the
# added comment and test lines, tells, debug and marker scans. The marker flag also turns on the empty-catch scan.
use strict;
use warnings;
use FindBin;
require "$FindBin::Bin/patterns.pl";

my ($file, $do_added, $do_tells, $do_debug, $do_markers) = @ARGV;

local $/;
my ($new, $old) = split /\x1f/, scalar(<STDIN>) // '', 2;
$new //= '';
$old //= '';

if ($do_tells) {
    my $words = qr/\b(?:leverag(?:e|es|ed|ing)|utiliz(?:e|es|ed|ing)|robust|seamless(?:ly)?|comprehensive|crucial|vital|essential|pivotal|delv(?:e|es|ed|ing)|tapestry|testament|underscor(?:e|es|ed|ing)|showcas(?:e|es|ed|ing)|foster(?:s|ed|ing)?|enhanc(?:e|es|ed|ing)|garner(?:s|ed|ing)?|boasts|vibrant|intricate|meticulous(?:ly)?|aligns? with|bolster(?:s|ed|ing)?|deep dive|interplay|enduring|emphasizing|evolving landscape|reflects broader|you\x27re absolutely right|great question|is there anything else|based on available information|not widely documented|while specific details are limited|should not be confused|as an AI language model|as of my last knowledge update|it\x27s worth noting|it\x27s important to note|at its core|moreover|furthermore|additionally|notably|in summary|in conclusion|I hope this helps)\b|\b(?:certainly|of course)!|[\x{2018}\x{2019}\x{201C}\x{201D}]/i;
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

sub print_added {
    my ($re, $tag) = @_;
    return unless $re;
    my $matching = sub { map { s/^\s+|\s+$//gr } grep { /$re/ } split /\n/, $_[0] };
    my %kept;
    $kept{$_}++ for $matching->($old);
    for ($matching->($new)) {
        if ($kept{$_}) { $kept{$_}-- } else { print "$tag:$_\n" }
    }
}

if ($do_added) {
    print_added(Patterns::comment_re($file), 'C');
    print_added(Patterns::test_re($file), 'N');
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

    my $empty_catch = $file =~ /\.py$/ ? qr/\bexcept\b[^:\n]*:\s*pass\b/
        : $file =~ /\.(?:[cm]?[jt]sx?|java|kt|swift|cs|dart|php|scala|cc|cpp|hpp)$/ ? qr/\bcatch\b\s*(?:\([^)]*\))?\s*\{\s*\}/
        : undef;
    if ($empty_catch) {
        my $count = sub { my $n = () = $_[0] =~ /$empty_catch/g; $n };
        print "E:1\n" if $count->($new) > $count->($old);
    }
}
