# Picks the lines added-lines.sh shows. Args: kind (comments or tests), mode (run or baseline), seen file, git root
# (empty outside a repo). Stdin holds the "<file>\t<text>" lines post-edit.sh queued.
# The git diff and untracked files add what Edit never saw, like a file written through Bash. Baseline, run at session
# start, marks what is already in the diff as seen, so the user's own uncommitted lines never show up.
use strict;
use warnings;
use Cwd qw(realpath);
use FindBin;
require "$FindBin::Bin/patterns.pl";

my ($kind, $mode, $seen_file, $root) = @ARGV;
my $pattern = $kind eq 'tests' ? \&Patterns::test_re : \&Patterns::comment_re;

# git prints resolved paths while Edit keeps the path it was given, like /var/folders for /private/var/folders.
# Resolving both lets the same line from either source count once.
my @candidates;
while (<STDIN>) {
    my ($file, $text) = /^([^\t]+)\t(.*)$/ or next;
    push @candidates, (realpath($file) // $file) . "\t$text";
}
push @candidates, git_lines($root) if $root ne '';

my %seen;
if (open my $fh, '<', $seen_file) {
    chomp(my @keys = <$fh>);
    @seen{@keys} = ();
}

my @new_keys;
for my $key (@candidates) {
    next if exists $seen{$key};
    $seen{$key} = 1;
    if ($mode eq 'baseline') {
        push @new_keys, $key;
        next;
    }
    my ($file, $text) = split /\t/, $key, 2;
    open my $fh, '<', $file or next;
    while (my $line = <$fh>) {
        next unless $line =~ s/^\s+|\s+$//gr eq $text;
        print "$file:$.: $text\n";
        push @new_keys, $key;
        last;
    }
}

if (@new_keys) {
    open my $out, '>>', $seen_file or die "cannot write $seen_file: $!";
    print $out "$_\n" for @new_keys;
}

sub git_lines {
    my ($root) = @_;
    my @found;
    my $add = sub {
        my ($path, $text) = @_;
        my $re = $pattern->($path) or return;
        push @found, "$root/$path\t" . ($text =~ s/^\s+|\s+$//gr) if $text =~ $re;
    };

    if (git($root, 'rev-parse', '--verify', '-q', 'HEAD') ne '') {
        my $path;
        for (split /\n/, git($root, '-c', 'core.quotePath=false', 'diff', 'HEAD', '-U0', '--no-color', '--no-ext-diff', '--src-prefix=a/', '--dst-prefix=b/')) {
            if (/^\+\+\+ /) { ($path) = /^\+\+\+ b\/(.*)$/; next }
            $add->($path, substr($_, 1)) if defined $path && /^\+/;
        }
    }

    for my $path (split /\0/, git($root, 'ls-files', '-o', '--exclude-standard', '-z')) {
        my $file = "$root/$path";
        next if !$pattern->($path) || -s $file > 1_000_000 || -B $file;
        open my $fh, '<', $file or next;
        while (my $line = <$fh>) {
            chomp $line;
            $add->($path, $line);
        }
    }

    return @found;
}

sub git {
    my ($root, @args) = @_;
    open my $fh, '-|', 'git', '-C', $root, @args or return '';
    local $/;
    my $output = <$fh> // '';
    close $fh;

    return $? == 0 ? $output : '';
}
