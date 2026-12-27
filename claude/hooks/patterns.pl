# Comment-line and test-line regexes by file name, shared by post-edit.pl and added-lines.pl.
# No match is an explicit undef: a bare return vanishes from an argument list and shifts the arguments after it.
package Patterns;
use strict;
use warnings;

sub comment_re {
    my ($file) = @_;
    return qr{^\s*(?://|/\*|\*(?:\s|/|$))} if $file =~ /\.(?:jsx?|tsx?|mjs|cjs|swift|go|rs|java|kt|c|h|cc|cpp|hpp|cs|scala|dart|php|css|scss)$/;
    return qr{^\s*#(?:[^!]|$)} if $file =~ /\.(?:sh|bash|zsh|py|rb|pl|ya?ml|toml)$/;
    return qr{^\s*--} if $file =~ /\.(?:sql|lua|hs)$/;
    return undef;
}

# Outside test files "it(" or "test(" can be any call, so only Rust, whose tests sit next to the code, is scanned everywhere.
sub test_re {
    my ($file) = @_;
    return qr{^\s*#\[(?:[a-z_]+::)?test\]} if $file =~ /\.rs$/;
    return qr{^\s*(?:(?:test|it)(?:\.[a-z]+)?\(|(?:async )?def test_|func (?:Test|test)\w*\(|\@Test\b)}
        if $file =~ m{\.(?:test|spec)\.|/__tests__/|/test_[^/]*\.py$|_test\.(?:py|go)$|Tests\.swift$|Test\.(?:kt|java)$};
    return undef;
}

1;
